{
  config,
  lib,
  industrial-host-utils,
  ...
}: let
  cfg = config.industrial-host.kubernetes.rke2.services.cert-manager;
  inherit (industrial-host-utils) ifManager;
in {
  options.industrial-host.kubernetes.rke2.services.cert-manager.enable = lib.mkEnableOption "cert-manager";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2.autoDeployCharts = lib.optionalAttrs ifManager {
      cert-manager = {
        name = "cert-manager";
        repo = "oci://quay.io/jetstack/charts/cert-manager";
        version = "v1.19.2";
        hash = "sha256-h+La+pRr0FxWvol7L+LhcfK7+tlsnUhAnUsRiNJAr28=";
        targetNamespace = "kube-system";
        values = {
          namespace = "kube-system";
          global.nodeSelector.role = "manager";
          crds.enabled = true;
          config.enableGatewayAPI = false;
          enableCertificateOwnerRef = true;
        };
      };
    };
  };
}
