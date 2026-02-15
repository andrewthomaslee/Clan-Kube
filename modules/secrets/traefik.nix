{
  config,
  pkgs,
  infra,
  lib,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) mkPasswordHashGenerator moveToManifests ifManager;
  cfg = config.industrial-host.secrets.traefik;
  domain = infra.meta.domain;

  # cloudflare client auth ca
  cloudflare-ca = pkgs.fetchurl {
    url = "https://developers.cloudflare.com/ssl/static/authenticated_origin_pull_ca.pem";
    sha256 = "0hxqszqfzsbmgksfm6k0gp0hsx9k1gqx24gakxqv0391wl6fsky1";
  };
  cloudflare-ca-kube = pkgs.stdenv.mkDerivation {
    name = "cloudflare-ca.yaml";
    src = cloudflare-ca;
    dontUnpack = true;
    nativeBuildInputs = [pkgs.kubectl];
    installPhase = ''
      mkdir -p $out
      kubectl create secret generic cloudflare-ca \
        --namespace kube-system \
        --from-file=ca.crt=$src \
        --dry-run=client -o yaml > $out/cloudflare-ca.yaml
    '';
  };
in {
  options.industrial-host.secrets.traefik.enable = lib.mkEnableOption "Enable Traefik secrets";

  config = lib.mkIf cfg.enable {
    clan.core.vars.generators = {
      # middleware password and hash
      middleware = mkPasswordHashGenerator "admin";
      # wildcard tls cert from cloudflare
      traefik = {
        share = true;
        prompts = {
          "${domain}.crt" = {
            description = "TLS Certificate for ${domain}";
            display.group = "TLS";
            type = "multiline";
            persist = true;
          };
          "${domain}.key" = {
            description = "TLS Key for ${domain}";
            display.group = "TLS";
            type = "multiline";
            persist = true;
          };
        };
        files = {
          "${domain}.key" = {};
          "${domain}.crt" = {};
          "cloudflare-ca.pem".mode = "0444";
          "${domain}-tls.yaml" = {};
          "cloudflare-ca.yaml".mode = "0444";
        };

        runtimeInputs = with pkgs; [kubectl];
        script = ''
          mkdir -p $out

          cp ${cloudflare-ca} $out/cloudflare-ca.pem
          cp ${cloudflare-ca-kube}/cloudflare-ca.yaml $out/cloudflare-ca.yaml

          kubectl create secret tls ${domain}-tls \
            --cert="$prompts/${domain}.crt" \
            --key="$prompts/${domain}.key" \
            --namespace=kube-system \
            --output=yaml --dry-run=client > $out/${domain}-tls.yaml
        '';
      };
    };

    # move tls secret to rke2 manifests
    systemd = lib.optionalAttrs ifManager {
      services =
        (moveToManifests "${domain}-tls" config.clan.core.vars.generators.traefik.files."${domain}-tls.yaml".path)
        // (moveToManifests "cloudflare-ca" config.clan.core.vars.generators.traefik.files."cloudflare-ca.yaml".path);
    };
  };
}
