{
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.programs.bash;
in {
  options.industrial-host.programs.bash.enable = lib.mkEnableOption "bash";

  config = lib.mkIf cfg.enable {
    programs.bash = {
      enable = true;
      shellAliases = {
        sudo = "sudo ";
        root = "su root";
        sr = "su -l";
        nfc = "nix flake check --all-systems --show-trace";
        nfu = "nix flake update";
        nd = "nix develop";
        nr = "nix run";
        nfs = "nix flake show --all-systems";
        # misc
        speedtest = "nix run nixpkgs#speedtest-cli";
        # common commands
        whoami-test = "http get https://whoami.localhost:30443/whoami --verify false -a whoami";
      };
    };
  };
}
