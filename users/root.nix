{
  infra,
  config,
  pkgs,
  ...
}: {
  users.users.root.openssh.authorizedKeys.keys = [infra.ssh_public_key config.clan.core.vars.generators.industrial-host.files."ssh-key.pub".value];

  # Allow to run nix
  nix.settings.allowed-users = ["root"];

  clan.core.vars.generators.industrial-host = {
    share = true;
    files = {
      "ssh-key" = {};
      "ssh-key.pub".secret = false;
    };
    runtimeInputs = [pkgs.openssh];
    script = ''
      mkdir -p $out/
      ssh-keygen -t ed25519 -f $out/ssh-key -N "" -q -C "netsam@industrial-host"
    '';
  };
}
