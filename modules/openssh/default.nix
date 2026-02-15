{
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.services.openssh;
in {
  options.industrial-host.services.openssh = {
    enable = lib.mkEnableOption "OpenSSH server";
  };

  config = lib.mkIf cfg.enable {
    # Enable the OpenSSH daemon.
    services.openssh = {
      enable = true;
      startWhenNeeded = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    # Block anything that is not HTTP(s) or SSH.
    networking.firewall.allowedTCPPorts = [22];
  };
}
