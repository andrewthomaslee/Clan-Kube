{flake-self, ...}: {
  home-manager.users = {
    netsa = flake-self.homeConfigurations.worker;
    root = flake-self.homeConfigurations.worker;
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
    kubernetes.rke2 = {
      enable = true;
      worker.enable = true;
      services = {
        cilium.enable = true;
        longhorn.enable = true;
      };
    };
  };
}
