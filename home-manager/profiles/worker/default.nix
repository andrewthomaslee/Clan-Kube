{...}: {
  imports = [../common.nix];

  config = {
    industrial-host = {
      defaults = {
        shell.enable = true;
        xdg.enable = true;
      };

      programs = {
        bash.enable = true;
        starship.enable = true;
      };
    };
  };
}
