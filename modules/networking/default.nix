{
  lib,
  config,
  infra,
  ...
}: let
  cfg = config.industrial-host.networking.ethernet;
  hostName = config.networking.hostName;
  web = infra.networking.public;
  publicInterface = web.interface;
  private = infra.networking.private;
  privateInterface = private.interface;
in {
  options.industrial-host.networking.ethernet.enable = lib.mkEnableOption "networking ethernet";

  config = lib.mkIf cfg.enable {
    networking = {
      defaultGateway6 = {
        address = "fe80::1";
        interface = publicInterface;
      };
      interfaces = {
        ${publicInterface} = {
          useDHCP = true;
          ipv6.addresses = [
            {
              address = web.IPv6.${hostName};
              prefixLength = 64;
            }
          ];
        };
        ${privateInterface} = {
          useDHCP = true;
        };
      };
      firewall = {
        enable = true;
        allowPing = true;
        trustedInterfaces = [privateInterface];
      };
    };
  };
}
