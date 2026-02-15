{
  config,
  lib,
  infra,
  pkgs,
  ...
}: let
  inherit (infra) env;
  cfg = config.industrial-host.kubernetes.rke2;
  hostName = config.networking.hostName;
  net = infra.networking;
  privateIPv4 = net.private.IPv4.${hostName};
  privateIPv6 = lib.trim config.clan.core.vars.generators.mycelium.files.ip.value;
  proxyIPv4 = net.private.IPv4.proxy;
in {
  imports = [
    ./services
    ./worker.nix
    ./manager.nix
  ];

  options.industrial-host.kubernetes.rke2.enable = lib.mkEnableOption "rke2";

  config = lib.mkIf cfg.enable {
    clan.core.vars.generators.rke2 = lib.optionalAttrs (hostName != "mng-0") {
      share = true;
      prompts.token.persist = true;
      files.token = {};
    };

    # private-registry
    environment.etc."rancher/rke2/registries.yaml" = {
      text = ''
        mirrors:
          "*":
      '';
    };

    # rke2
    services.rke2 = {
      enable = true;
      package = pkgs.rke2_1_35;
      cisHardening = true;
      tokenFile =
        if hostName == "mng-0"
        then null
        else config.clan.core.vars.generators.rke2.files.token.path;
      serverAddr =
        if hostName == "mng-0"
        then ""
        else "https://${proxyIPv4}:9345";
      nodeIP = "${privateIPv4},${privateIPv6}";
      extraFlags = [
        "--node-name=${hostName}-${env}"
        "--node-external-ip=${privateIPv4},${privateIPv6}"
      ];
    };

    boot.kernel.sysctl = {
      # enable ip forwarding
      "net.ipv6.conf.all.forwarding" = 1;
      "net.ipv4.conf.all.forwarding" = 1;
    };

    networking = let
      interfaces = ["flannel+" "cali+" "tunl+" "vxlan.calico" "vxlan-v6.calico" "wireguard.cali" "wg-v6.calico" "cilium" "cilium*" "cni*" "lxc+" "lxc*"];
    in {
      networkmanager.unmanaged = interfaces;
      firewall = {
        trustedInterfaces = interfaces;
        allowPing = true; # Covers Port 8/0 ICMP
        allowedTCPPorts = [
          6443 # Kubernetes API
          9345 # RKE2 supervisor API
          2379 # etcd client port
          2380 # etcd peer port
          2381 # etcd metrics port
          10250 # kubelet metrics
        ];
        # node port range
        allowedTCPPortRanges = [
          {
            from = 30000;
            to = 32767;
          }
        ];
      };
    };
  };
}
