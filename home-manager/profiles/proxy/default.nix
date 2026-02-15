{...}: {
  imports = [../common.nix];

  config = {
    industrial-host = {
      defaults = {
        shell.enable = true;
        xdg.enable = true;
        git.enable = true;
        ssh.enable = true;
      };

      programs = {
        bash.enable = true;
        starship.enable = true;
        nix.enable = true;
      };
    };
  };
}
