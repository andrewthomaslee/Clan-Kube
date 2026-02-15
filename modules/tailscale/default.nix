{
  config,
  pkgs,
  lib,
  infra,
  ...
}: let
  inherit (infra) env;
  cfg = config.industrial-host.networking.tailscale;
  hostName = config.networking.hostName;
in {
  options.industrial-host.networking.tailscale.enable = lib.mkEnableOption "tailscale";

  config = lib.mkIf cfg.enable {
    clan.core.vars.generators.tailscale = {
      share = true;
      prompts.auth_key.persist = true;
      files.auth_key = {};
    };

    services.tailscale = {
      enable = true;
      package = pkgs.tailscale;
      openFirewall = true;
      authKeyFile = config.clan.core.vars.generators.tailscale.files.auth_key.path;
      authKeyParameters = {
        ephemeral = false;
        preauthorized = true;
      };
      useRoutingFeatures = "server";
      extraUpFlags = [
        "--advertise-exit-node"
        "--advertise-tags=tag:industrial-host-${env}"
        "--hostname=${hostName}-${env}"
        "--advertise-routes=${infra.networking.private.range}"
      ];
    };
    networking = {
      networkmanager.unmanaged = ["tailscale0"];
      firewall = {
        trustedInterfaces = ["tailscale0"];
        checkReversePath = "loose";
      };
    };
    services.networkd-dispatcher = {
      enable = true;
      rules."50-tailscale" = {
        onState = ["routable"];
        script = ''
          #!${pkgs.runtimeShell}
          NETDEV=$(${pkgs.iproute2}/bin/ip -o route get 8.8.8.8 | cut -f 5 -d " ")
          ${pkgs.ethtool}/bin/ethtool -K "$NETDEV" rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };

    systemd.services.tailscaled-autoconnect = {
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
        StartLimitIntervalSec = 0;
      };
      unitConfig = {
        StartLimitIntervalSec = 0; # Unlimited retries
      };
    };
  };
}
