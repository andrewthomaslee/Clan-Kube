{
  config,
  lib,
  infra,
  ...
}: {
  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # Default to deploying to tailscale hostname
  clan.core.networking.targetHost = lib.mkDefault "root@${config.networking.hostName}-${infra.env}";
  clan.core.deployment.requireExplicitUpdate = lib.mkDefault true;

  nix.settings.trusted-substituters = [
    "https://cache.clan.lol"
    "https://nix-community.cachix.org"
  ];
  nix.settings.trusted-public-keys = [
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "cache.clan.lol-1:3KztgSAB5R1M+Dz7vzkBGzXdodizbgLXGXKXlcQLA28="
  ];

  time.timeZone = "America/Chicago";
}
