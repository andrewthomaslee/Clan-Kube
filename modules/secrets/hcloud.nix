{
  pkgs,
  lib,
  config,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) moveToManifests ifManager;
  cfg = config.industrial-host.secrets.hcloud;
in {
  options.industrial-host.secrets.hcloud.enable = lib.mkEnableOption "hcloud secrets";

  config = lib.mkIf cfg.enable {
    clan.core.vars.generators.hcloud = {
      share = true;
      prompts.token = {
        description = "Hetzner Cloud Token";
        display.group = "Hetzner Cloud";
        type = "line";
        persist = true;
      };
      files = {
        token = {};
        "hcloud-token.yaml" = {};
      };
      runtimeInputs = with pkgs; [kubectl];
      script = ''
        mkdir -p $out
        kubectl create secret generic hcloud \
          --namespace kube-system \
          --from-file=token=$prompts/token \
          --dry-run=client -o yaml > $out/hcloud-token.yaml
      '';
    };
    # move secret to rke2 manifests
    systemd = lib.optionalAttrs ifManager {
      services = moveToManifests "hcloud" config.clan.core.vars.generators.hcloud.files."hcloud-token.yaml".path;
    };
  };
}
