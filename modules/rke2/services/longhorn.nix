{
  config,
  lib,
  infra,
  industrial-host-utils,
  pkgs,
  ...
}: let
  inherit (industrial-host-utils) ifManager;
  cfg = config.industrial-host.kubernetes.rke2.services.longhorn;
  hostName = config.networking.hostName;
  domain = infra.meta.domain;
in {
  options.industrial-host.kubernetes.rke2.services.longhorn.enable = lib.mkEnableOption "longhorn";

  config = lib.mkIf cfg.enable {
    # nixos config for longhorn
    services.openiscsi = {
      enable = true;
      name = "iqn.2016-04.com.open-iscsi:${hostName}";
    };
    environment.systemPackages = with pkgs; [
      cifs-utils
      nfs-utils
    ];
    systemd.tmpfiles.rules = [
      "L+ /usr/local/bin - - - - /run/current-system/sw/bin/"
    ];
    boot.initrd.kernelModules = ["dm_crypt"];

    # rke2
    services.rke2 = {
      nodeLabel = ["storage=longhorn"];
      autoDeployCharts = lib.optionalAttrs ifManager {
        longhorn = {
          name = "longhorn";
          version = "v1.11.0";
          repo = "https://charts.longhorn.io";
          hash = "sha256-fpBaiw3DJ0KRQ1Co5AYjT/WuZR1LjD+Zq6hKg2CKG/Y=";
          createNamespace = false;
          targetNamespace = "longhorn-system";
          values = {
            longhornManager.nodeSelector.storage = "longhorn";
            longhornDriver.nodeSelector.storage = "longhorn";
            longhornUI.nodeSelector.storage = "longhorn";
            persistence.defaultNodeSelector.storage = "longhorn";
            defaultSettings = {
              backupCompressionMethod = "gzip";
              systemManagedComponentsNodeSelector = "storage:longhorn";
            };
            extraObjects = [
              {
                apiVersion = "networking.k8s.io/v1";
                kind = "Ingress";
                metadata = {
                  name = "longhorn";
                  namespace = "longhorn-system";
                  annotations = {
                    "traefik.ingress.kubernetes.io/router.entrypoints" = "websecure";
                    "traefik.ingress.kubernetes.io/router.tls.options" = "kube-system-cloudflare-mtls@kubernetescrd";
                  };
                };
                spec = {
                  ingressClassName = "traefik";
                  tls = [
                    {
                      hosts = ["longhorn.${domain}"];
                    }
                  ];
                  rules = [
                    {
                      host = "longhorn.${domain}";
                      http = {
                        paths = [
                          {
                            path = "/";
                            pathType = "Prefix";
                            backend = {
                              service = {
                                name = "longhorn-frontend";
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
          extraDeploy = [
            {
              apiVersion = "v1";
              kind = "Namespace";
              metadata = {
                name = "longhorn-system";
                labels = {
                  "pod-security.kubernetes.io/enforce" = "privileged";
                  "pod-security.kubernetes.io/audit" = "privileged";
                  "pod-security.kubernetes.io/warn" = "privileged";
                };
              };
            }
          ];
        };
      };
    };
  };
}
