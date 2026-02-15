{
  description = "rke2 + dockhand ( inspired by github.com/pinpox/nixos )";

  inputs = {
    # Clan.lol
    clan-core.url = "https://git.clan.lol/clan/clan-core/archive/main.tar.gz";

    # Rolling Release of Nixpkgs from Clan.lol
    nixpkgs.follows = "clan-core/nixpkgs";

    # Rolling Release of Nixpkgs from NixOS
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # --- Flakes --- #
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    kubefetch = {
      url = "github:andrewthomaslee/kubefetch";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-utils.inputs.systems.follows = "clan-core/systems";
    };
  };
  outputs = {self, ...} @ inputs:
    with inputs; let
      # System types to support.
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      # Helper function to generate an attrset '{ x86_64-linux = f "x86_64-linux"; ... }'.
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      # Nixpkgs instantiated for supported system types.
      nixpkgsFor = forAllSystems (
        system:
          import nixpkgs {
            inherit system;
            overlays = [self.overlays.default];
          }
      );

      infra = builtins.fromJSON (builtins.readFile ./infra.json);
      clan = clan-core.lib.clan {
        # this needs to point at the repository root
        inherit self;

        # Make inputs and the flake itself accessible as module parameters.
        # Technically, adding the inputs is redundant as they can be also
        # accessed with flake-self.inputs.X, but adding them individually
        # allows to only pass what is needed to each module.
        specialArgs =
          {
            flake-self = self;
            inherit infra;
          }
          // inputs;

        # Register custom clan service modules
        modules."@industrial-host/machine-type" = ./clan-service-modules/machine-type;

        inventory = import ./inventory.nix {inherit self infra;};
      };

      inherit (infra) env;
      box = infra.storage.storagebox;
    in {
      devShells = forAllSystems (
        system:
          with nixpkgsFor.${system}; {
            default = pkgs.mkShell {
              buildInputs = [pkgs.bash];
              packages = [
                clan-core.packages.${system}.clan-cli # Command-line interface for Clan.lol
                hcloud # Command-line interface for Hetzner Cloud
                lazyhetzner # TUI for managing Hetzner Cloud resources
                rke2_1_35 # Rancher Kubernetes Engine (RKE2)
                kubectl # Kubernetes CLI
                kubernetes-helm # Package manager for kubernetes
                argocd # GitOps for Kubernetes
                kubeseal # Kubernetes controller and tool for one-way encrypted Secrets
                k9s # Kubernetes CLI To Manage Your Clusters In Style
                kubefetch # Neofetch-like tool to show info about your Kubernetes Cluster
                tailscale # Tailscale VPN client
                rsync
                jq
              ];
              shellHook = ''
                export REPO_ROOT=$(git rev-parse --show-toplevel)
                export CLAN_DIR=$REPO_ROOT
                export ENV=${env}
                export KUBECONFIG=$REPO_ROOT/.secrets/${env}/industrial-host.yaml
                export SOPS_AGE_KEY_FILE=$REPO_ROOT/.secrets/${env}/industrial-host.txt
                export STORAGEBOX_HOST="${box.hostname}"
                export STORAGEBOX_USER="${box.user}"
                export STORAGEBOX_PORT="${builtins.toString box.port}"


                if [ -f $REPO_ROOT/.secrets/${env}/.env ]; then
                  set -a
                  source $REPO_ROOT/.secrets/${env}/.env
                  set +a
                fi
              '';
            };
          }
      );

      # Expose overlay to flake outputs, to allow using it from other flakes.
      # Flake inputs are passed to the overlay so that the packages defined in
      # it can use the sources pinned in flake.lock
      overlays.default = final: prev: (import ./overlays inputs self industrial-host-utils) final prev;

      # Use alejandra for 'nix fmt'
      formatter = forAllSystems (system: nixpkgsFor.${system}.alejandra);

      # Output all modules in ./modules/<module-name> to flake. Modules should be in
      # individual subdirectories and contain a default.nix file.
      # Each subdirectory in ./modules/<module-name> is a nixos module
      nixosModules = builtins.listToAttrs (
        map (name: {
          inherit name;
          value = import (./modules + "/${name}");
        }) (builtins.attrNames (builtins.readDir ./modules))
      );

      # Each subdirectory in ./machines/<machine-name> is a host config. Clan
      # auto-imports all machines from ./machines
      inherit (clan.config) clanInternals nixosConfigurations;
      clan = clan.config;

      # Each subdirectory in ./home-manager/profiles/<profile-name> is a
      # home-manager profile
      homeConfigurations = builtins.listToAttrs (
        map
        (name: {
          inherit name;
          value = {...}: {
            imports =
              [
                (./home-manager/profiles + "/${name}")
              ]
              ++ (builtins.attrValues self.homeManagerModules);
          };
        })
        (
          builtins.attrNames (
            nixpkgs.lib.filterAttrs (n: v: v == "directory") (builtins.readDir ./home-manager/profiles)
          )
        )
      );

      # Each subdirectory in ./home-manager/modules/<module-name> is a
      # home-manager module
      homeManagerModules = builtins.listToAttrs (
        map (name: {
          inherit name;
          value = import (./home-manager/modules + "/${name}");
        }) (builtins.attrNames (builtins.readDir ./home-manager/modules))
      );

      # Create apps for use by `nix run .#<app-name>`
      apps = forAllSystems (
        system:
          with nixpkgsFor.${system}; {
            tmp-pod = {
              type = "app";
              meta.description = "Run a temporary pod on a node | Usage: tmp-pod [-n <namespace>] [-i <image>] [-h <host/node>]";
              program =
                (writeShellApplication {
                  name = "tmp-pod";
                  runtimeInputs = [rke2_1_35];
                  text = builtins.readFile ./scripts/tmp-pod.sh;
                })
                + "/bin/tmp-pod";
            };
            get-config = {
              type = "app";
              meta.description = "Fetch kubeconfig from rke2.yaml";
              program =
                (writeShellApplication {
                  name = "get-config";
                  runtimeInputs = [rsync];
                  text = builtins.readFile ./scripts/get-config.sh;
                })
                + "/bin/get-config";
            };
            get-token = {
              type = "app";
              meta.description = "Fetch join token";
              program =
                (writeShellApplication {
                  name = "get-token";
                  runtimeInputs = [rsync];
                  text = builtins.readFile ./scripts/get-token.sh;
                })
                + "/bin/get-token";
            };
            sops-add-user = {
              type = "app";
              meta.description = "add user to secrets backend";
              program =
                (writeShellApplication {
                  name = "sops-add-user";
                  runtimeInputs = [clan-core.packages.${system}.clan-cli];
                  text = ''
                    echo "adding user $USER to the secrets backend . . ."
                    clan secrets users add $USER --age-key ${infra.sops.age_public_key}
                    echo "✅ user $USER added to secrets backend. ⚠️ Make sure to push this to the repository ⬆️"
                  '';
                })
                + "/bin/sops-add-user";
            };
            setup-env = {
              type = "app";
              meta.description = "fetch secrets from storagebox";
              program =
                (writeShellApplication {
                  name = "setup-env";
                  runtimeInputs = [rsync jq tailscale];
                  text = builtins.readFile ./scripts/setup-env.sh;
                })
                + "/bin/setup-env";
            };
            send-env = {
              type = "app";
              meta.description = "send secrets to storagebox";
              program =
                (writeShellApplication {
                  name = "send-env";
                  runtimeInputs = [rsync];
                  text = builtins.readFile ./scripts/send-env.sh;
                })
                + "/bin/send-env";
            };
          }
      );
    };
}
