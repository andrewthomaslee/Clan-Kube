{
  config,
  lib,
  infra,
  osConfig,
  ...
}: let
  cfg = config.industrial-host.defaults.ssh;
in {
  options.industrial-host.defaults.ssh.enable = lib.mkEnableOption "SSH configuration";

  config = lib.mkIf cfg.enable {
    programs.ssh = let
      extraOptions = {
        "PreferredAuthentications" = "publickey";
        "StrictHostKeyChecking" = "no";
        "UserKnownHostsFile" = "/dev/null";
      };
      addKeysToAgent = "yes";
      # Map each private IPv4 host to an SSH matchBlock
      machines =
        lib.mapAttrs (name: ip: {
          hostname = ip;
          user = "root";
          port = 22;
          inherit extraOptions addKeysToAgent;
        })
        infra.networking.private.IPv4;
    in {
      enable = true;
      enableDefaultConfig = false;
      matchBlocks =
        {
          storagebox = {
            inherit (infra.storage.storagebox) hostname user port;
            inherit extraOptions addKeysToAgent;
            identityFile = osConfig.clan.core.vars.generators.industrial-host.files.ssh-key.path;
          };
        }
        // machines;
    };
  };
}
