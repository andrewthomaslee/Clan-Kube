{
  config,
  pkgs,
  lib,
  flake-self,
  nixpkgs,
  infra,
  ...
}:
with lib; let
  cfg = config.industrial-host.defaults.nix;
in {
  options.industrial-host.defaults.nix.enable = mkEnableOption "Nix defaults";

  config = mkIf cfg.enable {
    _module.args.industrial-host-utils = import ../../utils {inherit pkgs config infra;};

    # Generates a .prom file that can be scraped with prometheus to monitor the
    # current nixpkgs version
    environment.etc."nix/flake_inputs.prom" = {
      mode = "0555";
      text = ''
        # HELP flake_registry_last_modified Last modification date of flake input in unixtime
        # TYPE flake_input_last_modified gauge
        ${concatStringsSep "\n" (
          map (
            i: ''flake_input_last_modified{input="${i}",${
                concatStringsSep "," (
                  mapAttrsToList (n: v: ''${n}="${v}"'') (
                    filterAttrs (n: v: (builtins.typeOf v) == "string") flake-self.inputs."${i}"
                  )
                )
              }} ${toString flake-self.inputs."${i}".lastModified or 0}''
          ) (attrNames flake-self.inputs)
        )}
      '';
    };

    # Set the $NIX_PATH entry for nixpkgs. This is necessary in
    # this setup with flakes, otherwise commands like `nix-shell
    # -p pkgs.htop` will keep using an old version of nixpkgs.
    # With this entry in $NIX_PATH it is possible (and
    # recommended) to remove the `nixos` channel for both users
    # and root e.g. `nix-channel --remove nixos`. `nix-channel
    # --list` should be empty for all users afterwards
    nix.nixPath = ["nixpkgs=flake:nixpkgs"];
    nixpkgs.overlays = [flake-self.overlays.default];

    # Let 'nixos-version --json' know the Git revision of this flake.
    system.configurationRevision = nixpkgs.lib.mkIf (flake-self ? rev) flake-self.rev;
    nix.registry.nixpkgs.flake = nixpkgs;
    nix.registry.industrial-host.flake = flake-self;

    # Allow unfree licenced packages
    nixpkgs.config.allowUnfree = true;

    clan.core.vars.generators."nix" = {
      prompts.nix-access-tokens.persist = true;
      share = true;
    };

    # Enable flakes
    nix = {
      # Enable flakes
      package = pkgs.nixVersions.stable;

      extraOptions = ''
        fallback = true
        connect-timeout = 100
        stalled-download-timeout = 100
        !include ${config.clan.core.vars.generators."nix".files."nix-access-tokens".path}
      '';

      settings = {
        auto-allocate-uids = true;

        system-features = ["uid-range"];

        experimental-features = [
          "nix-command"
          "flakes"
          "auto-allocate-uids"
          "cgroups"
        ];

        trusted-users = ["@wheel"];

        trusted-public-keys = [
          "nix-cache:4FILs79Adxn/798F8qk2PC1U8HaTlaPqptwNJrXNA1g="
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
          "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
        ];

        substituters = [
          "https://cache.nixos.org"
          "https://nix-community.cachix.org"
          "https://cache.lounge.rocks/nix-cache"
        ];

        trusted-substituters = [
          "https://cache.nixos.org"
          "https://cache.lounge.rocks"
          "https://cache.flox.dev"
          "https://devenv.cachix.org"
        ];

        # Save space by hardlinking store files
        auto-optimise-store = true;
        download-buffer-size = 524288000; # 500MB

        # Users allowed to run nix
        allowed-users = ["root"];
      };

      # Clean up old generations after 90 days
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 90d";
      };
    };
  };
}
