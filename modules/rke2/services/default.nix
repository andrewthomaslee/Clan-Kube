{...}: {
  imports = [
    ./traefik.nix
    ./harbor.nix
    ./longhorn.nix
    ./cilium.nix
    ./cert-manager.nix
    ./hcloud-csi.nix
    ./local-path-provisioner.nix
    ./argo-cd.nix
  ];
}
