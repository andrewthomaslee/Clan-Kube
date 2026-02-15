{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.industrial-host.defaults.shell;
in {
  imports = [
    ./starship.nix
    ./bash.nix
  ];

  options.industrial-host.defaults.shell.enable = lib.mkEnableOption "shell defaults";

  config = lib.mkIf cfg.enable {
    programs = {
      ripgrep.enable = true;
      fzf.enable = true;
      yazi.enable = true;
      tmux = {
        enable = true;
        plugins = with pkgs.tmuxPlugins; [tmux-fzf];
      };
    };
  };
}
