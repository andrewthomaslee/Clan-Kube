{
  _class = "clan.service";
  manifest.name = "machine-type";
  manifest.readme = "Machine classification/profiles";

  roles.manager.perInstance.nixosModule = ./manager.nix;
  roles.manager.description = "manager machine";
  roles.worker.perInstance.nixosModule = ./worker.nix;
  roles.worker.description = "worker machine";
  roles.proxy.perInstance.nixosModule = ./proxy.nix;
  roles.proxy.description = "proxy machine";
  roles.docker.perInstance.nixosModule = ./docker.nix;
  roles.docker.description = "docker machine";

  # Common configuration for all macine types
  perMachine.nixosModule = {
    pkgs,
    lib,
    config,
    flake-self,
    home-manager,
    ...
  }: {
    # Home manager
    imports = [
      home-manager.nixosModules.home-manager
    ];
    home-manager = {
      useUserPackages = true;
      backupFileExtension = "hm-backup";
      extraSpecialArgs = {
        inherit flake-self;
        system-config = config;
      };
    };

    # pkgs overlay from flake
    nixpkgs.overlays = [
      flake-self.overlays.default
    ];

    # acme
    security.acme.acceptTerms = true;

    # Clan
    clan.core.settings.state-version.enable = true;

    # Hardware
    hardware.enableRedistributableFirmware = true;

    # Networking
    networking.networkmanager.enable = true;

    # journald limits
    services.journald.extraConfig = lib.mkDefault "SystemMaxUse=5G";

    # System Environment
    environment = {
      enableAllTerminfo = true;
      localBinInPath = true;
      systemPackages = with pkgs; [
        git
        neovim
        vim
        busybox
      ];
    };
  };
}
