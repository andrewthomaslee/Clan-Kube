{
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.programs.docker;
in {
  options.industrial-host.programs.docker.enable = lib.mkEnableOption "docker";

  config = lib.mkIf cfg.enable {
    # lazydocker
    programs.lazydocker = {
      enable = true;
      settings = {
        commandTemplates = {
          dockerCompose = "docker compose";
        };
        customCommands.containers = [
          {
            name = "Bash";
            attach = true;
            command = "docker exec -it {{ .Container.ID }} bash";
            serviceNames = [];
          }
          {
            name = "Shell";
            attach = true;
            command = "docker exec -it {{ .Container.ID }} sh";
            serviceNames = [];
          }
        ];
      };
    };
  };
}
