{
  pkgs,
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.docker;
in {
  imports = [./services];

  options.industrial-host.docker.enable = lib.mkEnableOption "Docker Containers";

  config = lib.mkIf cfg.enable {
    virtualisation = {
      oci-containers.backend = "docker";
      docker = {
        enable = true;
        logDriver = "json-file";
        daemon.settings = {
          fixed-cidr-v6 = "fd00::/80";
          ipv6 = true;
          live-restore = true;
        };
        autoPrune.enable = true;
      };
    };

    environment.systemPackages = with pkgs; [
      docker-vackup
    ];
  };
}
