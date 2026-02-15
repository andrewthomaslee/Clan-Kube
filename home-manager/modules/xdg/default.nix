{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.industrial-host.defaults.xdg;
in {
  options.industrial-host.defaults.xdg = {
    enable = mkEnableOption "xdg defaults";
  };

  config = mkIf cfg.enable {
    xdg = {
      enable = true;
      configFile = {};
    };
  };
}
