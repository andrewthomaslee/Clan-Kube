{
  config,
  lib,
  infra,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) writeYamlFile ifManager;
  cfg = config.industrial-host.kubernetes.rke2.services.cilium;
  cidr = infra.kubernetes.cluster-cidr;
  proxyIPv4 = infra.networking.private.IPv4.proxy;
in {
  options.industrial-host.kubernetes.rke2.services.cilium = {
    enable = lib.mkEnableOption "cilium";
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = {
      checkReversePath = "loose";
      allowedTCPPorts = [
        4240 # Cilium CNI health checks
      ];
      allowedUDPPorts = [
        8472 # Cilium CNI with VXLAN
        51871 # Cilium CNI with WireGuard
      ];
    };
    # rke2
    services.rke2 = lib.optionalAttrs ifManager {
      extraFlags = ["--disable-kube-proxy"];
      cni = "cilium";
      manifests.cilium-config.source = writeYamlFile "cilium-config.yaml" {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-cilium";
          namespace = "kube-system";
        };
        spec = {
          valuesContent = lib.generators.toYAML {} {
            kubeProxyReplacement = true;
            k8sServiceHost = proxyIPv4;
            k8sServicePort = "6443";

            hubble = {
              enabled = true;
              relay.enabled = true;
              ui.enabled = true;
            };

            ipv4.enabled = true;
            ipv6.enabled = true;

            ipam = {
              mode = "kubernetes";
              operator = {
                clusterPoolIPv4PodCIDRList = [cidr.IPv4];
                clusterPoolIPv6PodCIDRList = [cidr.IPv6];
              };
            };

            operator.replicas = 1;
          };
        };
      };
    };
  };
}
