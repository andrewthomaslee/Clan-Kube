{
  config,
  lib,
  industrial-host-utils,
  infra,
  ...
}: let
  inherit (industrial-host-utils) ifManager;
  cfg = config.industrial-host.kubernetes.rke2.services.argo-cd;
  domain = infra.meta.domain;
in {
  options.industrial-host.kubernetes.rke2.services.argo-cd.enable = lib.mkEnableOption "argo-cd";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2.autoDeployCharts = lib.optionalAttrs ifManager {
      argo-cd = {
        name = "argo-cd";
        repo = "https://argoproj.github.io/argo-helm";
        version = "9.4.2";
        hash = "sha256-B4/iQMgfnhj57s0XN6AaDgcPmdYP7fL/Wj0MrdihuiM=";
        targetNamespace = "kube-system";
        values = {
          namespaceOverride = "kube-system";
          global.domain = "argocd.${domain}";
          configs = {
            secret.argocdServerAdminPassword = "${lib.removePrefix "admin:" config.clan.core.vars.generators.middleware.files.hash.value}";
            params."server.insecure" = "true";
          };
          extraObjects = [
            {
              apiVersion = "networking.k8s.io/v1";
              kind = "Ingress";
              metadata = {
                name = "argocd";
                namespace = "kube-system";
                annotations = {
                  "traefik.ingress.kubernetes.io/router.entrypoints" = "websecure";
                  "traefik.ingress.kubernetes.io/router.tls.options" = "kube-system-cloudflare-mtls@kubernetescrd";
                };
              };
              spec = {
                ingressClassName = "traefik";
                tls = [
                  {
                    hosts = ["argocd.${domain}"];
                  }
                ];
                rules = [
                  {
                    host = "argocd.${domain}";
                    http = {
                      paths = [
                        {
                          path = "/";
                          pathType = "Prefix";
                          backend = {
                            service = {
                              name = "argo-cd-argocd-server";
                              port = {
                                number = 80;
                              };
                            };
                          };
                        }
                      ];
                    };
                  }
                ];
              };
            }
          ];
        };
      };
    };
  };
}
