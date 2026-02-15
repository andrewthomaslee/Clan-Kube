{
  config,
  pkgs,
  infra,
  ...
}: {
  users = {
    defaultUserShell = pkgs.bash;
    users.netsa = {
      isNormalUser = true;
      home = "/home/netsa";
      description = "andrewthomaslee";
      extraGroups = [
        "docker"
        "wheel"
        "networkmanager"
        "audio"
        "libvirtd"
        "tty"
        "dialout"
        "video"
        "storage-users"
      ];
      shell = pkgs.bash;
      openssh.authorizedKeys.keys = [infra.ssh_public_key config.clan.core.vars.generators.industrial-host.files."ssh-key.pub".value];
    };
  };
  nix.settings.allowed-users = ["netsa"];
}
