inputs: flake-self: industrial-host-utils: let
  # Pass flake inputs to overlay so we can use the sources pinned in flake.lock
  # instead of having to keep sha256 hashes in each package for src
  inherit inputs;
in
  self: super: {
    # rolling release from nixpkgs-unstable
    rke2_1_35 = inputs.nixpkgs-unstable.legacyPackages.${super.stdenv.hostPlatform.system}.rke2_1_35;
    # fix for kubefetch
    kubefetch = inputs.kubefetch.packages.${super.stdenv.hostPlatform.system}.default;
  }
