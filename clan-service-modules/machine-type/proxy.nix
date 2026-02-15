{flake-self, ...}: {
  home-manager.users = {
    netsa = flake-self.homeConfigurations.proxy;
    root = flake-self.homeConfigurations.proxy;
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
      haproxy.enable = true;
    };
  };
}
