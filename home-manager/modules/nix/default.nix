{
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.programs.nix;
in {
  options.industrial-host.programs.nix.enable = lib.mkEnableOption "programs";

  config = lib.mkIf cfg.enable {
    programs = {
      direnv = {
        enable = true;
        enableBashIntegration = true;
        nix-direnv.enable = true;
      };
    };
  };
}
