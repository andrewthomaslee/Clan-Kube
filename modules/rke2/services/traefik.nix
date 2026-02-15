{
  config,
  lib,
  infra,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) ifManager writeYamlFile ifProd;
  cfg = config.industrial-host.kubernetes.rke2.services.traefik;
  domain = infra.meta.domain;
  cidr = infra.kubernetes.cluster-cidr;
  privateIPv4Range = infra.networking.private.range;
  trustedIPs = [privateIPv4Range cidr.IPv4 cidr.IPv6];
in {
  options.industrial-host.kubernetes.rke2.services.traefik.enable = lib.mkEnableOption "traefik";

  config = lib.mkIf cfg.enable {
    # rke2 auto deploy config map for rancher traefik ingress
    services.rke2 = lib.optionalAttrs ifManager {
      extraFlags = ["--ingress-controller=traefik"];
      manifests.traefik-config.source = writeYamlFile "traefik-config.yaml" {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-traefik";
          namespace = "kube-system";
        };
        spec = {
          valuesContent = lib.generators.toYAML {} {
            service.type = "NodePort";

            ports = {
              web = {
                port = 8000;
                containerPort = 8000;
                nodePort = 30080;
                hostPort = null;
                proxyProtocol = {inherit trustedIPs;};
                forwardedHeaders = {inherit trustedIPs;};
              };
              websecure = {
                port = 8443;
                containerPort = 8443;
                nodePort = 30443;
                hostPort = null;
                proxyProtocol = {inherit trustedIPs;};
                forwardedHeaders = {inherit trustedIPs;};
              };
            };
            api = {
              dashboard = true;
              insecure = false;
            };
            ingressRoute = {
              dashboard = {
                enabled = true;
                entryPoints = ["websecure"];
                matchRule = "Host(`kube.${domain}`)";
                tls = {
                  secretName = "${domain}-tls";
                  options = {
                    name = "cloudflare-mtls";
                    namespace = "kube-system";
                  };
                };
              };
            };
            ingressClass.enabled = true;
            providers = {
              kubernetesIngress.enabled = true;
              kubernetesGateway.enabled = false;
            };
            logs = {
              general.level =
                if ifProd
                then "INFO"
                else "DEBUG";
              access.enabled = true;
            };
            metrics.prometheus.enabled = true;

            # --- cloudflare mtls option --- #
            tlsOptions.cloudflare-mtls.clientAuth = {
              clientAuthType = "RequireAndVerifyClientCert";
              secretNames = ["cloudflare-ca"];
            };

            # --- default tls cert --- #
            tlsStore.default.defaultCertificate.secretName = "${domain}-tls";

            extraObjects = [
              # --- whoami example deployment for testing --- #
              {
                apiVersion = "v1";
                kind = "Namespace";
                metadata.name = "whoami";
              }
              {
                apiVersion = "apps/v1";
                kind = "DaemonSet";
                metadata = {
                  name = "whoami";
                  namespace = "whoami";
                };
                spec = {
                  selector.matchLabels.app = "whoami";
                  template = {
                    metadata.labels.app = "whoami";
                    spec = {
                      securityContext = {
                        runAsNonRoot = true;
                        runAsUser = 1000;
                        runAsGroup = 1000;
                        fsGroup = 1000;
                        seccompProfile.type = "RuntimeDefault";
                      };
                      containers = [
                        {
                          name = "whoami";
                          image = "traefik/whoami";
                          args = [
                            "--port"
                            "8080"
                          ];
                          ports = [
                            {containerPort = 8080;}
                          ];
                          securityContext = {
                            allowPrivilegeEscalation = false;
                            capabilities = {
                              drop = ["ALL"];
                            };
                          };
                        }
                      ];
                    };
                  };
                };
              }
              {
                apiVersion = "v1";
                kind = "Service";
                metadata = {
                  name = "whoami";
                  namespace = "whoami";
                };
                spec = {
                  ipFamilyPolicy = "PreferDualStack";
                  ipFamilies = [
                    "IPv4"
                    "IPv6"
                  ];
                  selector.app = "whoami";
                  ports = [
                    {
                      port = 80;
                      targetPort = 8080;
                    }
                  ];
                };
              }
              {
                apiVersion = "networking.k8s.io/v1";
                kind = "Ingress";
                metadata = {
                  name = "whoami";
                  namespace = "whoami";
                  annotations = {
                    "traefik.ingress.kubernetes.io/router.entrypoints" = "websecure";
                    "traefik.ingress.kubernetes.io/router.tls.options" = "kube-system-cloudflare-mtls@kubernetescrd";
                  };
                };
                spec = {
                  ingressClassName = "traefik";
                  tls = [
                    {
                      hosts = ["whoami.${domain}"];
                    }
                  ];
                  rules = [
                    {
                      host = "whoami-kube.${domain}";
                      http = {
                        paths = [
                          {
                            path = "/whoami";
                            pathType = "Prefix";
                            backend = {
                              service = {
                                name = "whoami";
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
  };
}
