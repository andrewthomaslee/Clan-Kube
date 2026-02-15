{
  config,
  lib,
  infra,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) getRole;
  cfg = config.industrial-host.services.haproxy;
  privateIPv4s = infra.networking.private.IPv4;
  hostName = config.networking.hostName;
  privateIPv4 = privateIPv4s.${hostName};
in {
  options.industrial-host.services.haproxy.enable = lib.mkEnableOption "haproxy";

  config = lib.mkIf cfg.enable {
    # --- HostOS Settings --- #
    networking.firewall.allowedTCPPorts = [80 443]; # open to public
    # --- HAProxy Service --- #
    systemd.services.haproxy.serviceConfig.LimitNOFILE = 2005000; # increase file limit to allow for more connections
    services.haproxy = let
      # loadbalance kube-api traffic
      kubeTargets = lib.filterAttrs (name: _: getRole name == "mng") privateIPv4s;
      apiBackends =
        lib.mapAttrsToList
        (name: ip: "server ${name} ${ip}:6443 check inter 5s rise 3 fall 2")
        kubeTargets;
      supervisorBackends =
        lib.mapAttrsToList
        (name: ip: "server ${name} ${ip}:9345 check inter 5s rise 3 fall 2")
        kubeTargets;

      # loadbalance web traffic
      webTargets = lib.filterAttrs (name: _: getRole name == "mng" || getRole name == "wrk") privateIPv4s;
      httpBackends =
        lib.mapAttrsToList
        (name: ip: "server ${name} ${ip}:30080 check inter 30s rise 3 fall 1 send-proxy-v2")
        webTargets;
      httpsBackends =
        lib.mapAttrsToList
        (name: ip: "server ${name} ${ip}:30443 check inter 30s rise 3 fall 1 send-proxy-v2")
        webTargets;
    in {
      enable = true;
      config = ''
        global
            log /dev/log local0 debug
            maxconn 1000000
            stats timeout 30s

        defaults
            log global
            timeout client 30s
            timeout connect 30s
            timeout server 30s

        frontend stats
            mode http
            bind *:8040
            stats enable
            stats refresh 30s
            stats uri /
            stats show-modules

        frontend haproxy-http
            mode tcp
            option tcp-check
            bind :::80
            default_backend traefik-http

        backend traefik-http
            mode tcp
            balance leastconn
            ${lib.concatStringsSep "\n    " httpBackends}

        frontend haproxy-https
            mode tcp
            option tcp-check
            bind :::443
            default_backend traefik-https

        backend traefik-https
            mode tcp
            balance leastconn
            ${lib.concatStringsSep "\n    " httpsBackends}

        frontend haproxy-supervisor
            mode tcp
            option tcp-check
            bind ${privateIPv4}:9345
            default_backend kube-supervisor

        backend kube-supervisor
            mode tcp
            balance roundrobin
            ${lib.concatStringsSep "\n    " supervisorBackends}

        frontend haproxy-api
            mode tcp
            option tcp-check
            bind ${privateIPv4}:6443
            default_backend kube-api

        backend kube-api
            mode tcp
            balance roundrobin
            ${lib.concatStringsSep "\n    " apiBackends}
      '';
    };
  };
}
