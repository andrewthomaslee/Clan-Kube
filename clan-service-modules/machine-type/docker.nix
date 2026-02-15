{flake-self, ...}: {
  home-manager.users = {
    netsa = flake-self.homeConfigurations.docker;
    root = flake-self.homeConfigurations.docker;
  };

  industrial-host = {
    defaults.nix.enable = true;
    networking = {
      ethernet.enable = true;
      tailscale.enable = true;
    };
    services = {
      openssh.enable = true;
      motd.enable = true;
    };
    docker = {
      enable = true;
      services = {
        tsdproxy.enable = true;
        dockhand.enable = true;
        traefik.enable = true;
      };
    };
    secrets.traefik.enable = true;
  };
}
