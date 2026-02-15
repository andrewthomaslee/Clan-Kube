{flake-self, ...}: {
  home-manager.users = {
    netsa = flake-self.homeConfigurations.manager;
    root = flake-self.homeConfigurations.manager;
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
      manager.enable = true;
      services = {
        cilium.enable = true;
        traefik.enable = true;
        cert-manager.enable = true;
        longhorn.enable = true;
        hcloud-csi.enable = true;
        local-path-provisioner.enable = true;
        argo-cd.enable = true;
      };
    };
    secrets = {
      traefik.enable = true;
      hcloud.enable = true;
    };
  };
}
