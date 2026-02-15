{
  pkgs,
  infra,
  config,
  lib,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) writeYamlFile ifProd;
  cfg = config.industrial-host.docker.services.traefik;
  domain = infra.meta.domain;
  proxyIPv4 = infra.networking.private.IPv4.proxy;
  cloudflare-ca = config.clan.core.vars.generators.traefik.files."cloudflare-ca.pem".path;
  keyFile = config.clan.core.vars.generators.traefik.files."${domain}.key".path;
  certFile = config.clan.core.vars.generators.traefik.files."${domain}.crt".path;
in {
  options.industrial-host.docker.services.traefik.enable = lib.mkEnableOption "traefik";

  config = lib.mkIf cfg.enable {
    systemd.services.traefik.preStart = lib.mkAfter ''
      ${pkgs.docker}/bin/docker network inspect proxy >/dev/null 2>&1 || ${pkgs.docker}/bin/docker network create proxy
    '';

    virtualisation.oci-containers.containers.traefik = let
      # traefik dynamic config
      dynamic-config = writeYamlFile "dynamic.yaml" {
        http = {
          middlewares.basic-auth.basicAuth.users = [
            "${lib.trim config.clan.core.vars.generators.middleware.files.hash.value}"
          ];
          routers.haproxy = {
            rule = "Host(`haproxy.${domain}`)";
            service = "haproxy";
            entryPoints = ["websecure"];
            tls.options = "cloudflare-mtls";
          };
          services.haproxy.loadBalancer.servers = [
            {
              url = "http://${proxyIPv4}:8040/";
            }
          ];
        };

        tls = {
          certificates = [
            {
              inherit certFile keyFile;
            }
          ];
          options.cloudflare-mtls = {
            minVersion = "VersionTLS12";
            clientAuth = {
              clientAuthType = "RequireAndVerifyClientCert";
              caFiles = [
                cloudflare-ca
              ];
            };
          };
        };
      };
      # traefik static config
      static-config = writeYamlFile "traefik.yaml" {
        api = {
          dashboard = true;
          insecure = false;
        };

        ping.entryPoint = "traefik";

        entryPoints = {
          traefik.address = ":8080";
          web.address = ":80";
          websecure = {
            address = ":443";
            http.tls = {};
          };
        };

        certificatesResolvers.letsencrypt.acme = {
          email = infra.email;
          storage = "/data/acme.json";
          httpChallenge.entryPoint = "web";
        };

        providers = {
          docker = {
            exposedByDefault = false;
            network = "proxy";
          };
          file = {
            filename = dynamic-config;
            watch = false;
          };
        };

        log.level =
          if ifProd
          then "INFO"
          else "DEBUG";
        accessLog = {};
        metrics.prometheus = {};
      };
    in {
      serviceName = "traefik";
      image = "traefik:v3.6.8";
      extraOptions = [
        "--health-cmd=traefik healthcheck --ping"
        "--health-interval=30s"
        "--health-timeout=5s"
        "--health-retries=3"
        "--health-start-period=5s"
      ];
      volumes = [
        "/var/run/docker.sock:/var/run/docker.sock"
        "traefik_data:/data/"
        "${static-config}:/etc/traefik/traefik.yaml:ro"
        "${dynamic-config}:${dynamic-config}:ro"
        "${cloudflare-ca}:${cloudflare-ca}:ro"
        "${certFile}:${certFile}:ro"
        "${keyFile}:${keyFile}:ro"
      ];
      ports = [
        "80:80"
        "443:443"
        "8080:8080"
      ];
      networks = ["proxy"];
      labels = {
        "traefik.enable" = "true";
        "traefik.http.routers.dashboard.rule" = "Host(`docker.${domain}`)";
        "traefik.http.routers.dashboard.entrypoints" = "websecure";
        "traefik.http.routers.dashboard.service" = "api@internal";
        "traefik.http.routers.dashboard.tls" = "true";
        "traefik.http.routers.dashboard.tls.options" = "cloudflare-mtls@file";
      };
    };
  };
}
