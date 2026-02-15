{
  config,
  lib,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) ifManager;
  cfg = config.industrial-host.kubernetes.rke2.services.hcloud-csi;
in {
  options.industrial-host.kubernetes.rke2.services.hcloud-csi.enable = lib.mkEnableOption "hcloud-csi";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2.autoDeployCharts = lib.optionalAttrs ifManager {
      hcloud-csi = {
        name = "hcloud-csi";
        repo = "https://charts.hetzner.cloud";
        version = "2.19.0";
        hash = "sha256-IVMtzNG11dpt7+OJKhLM5UIlC3mNE3Nv05yRH6vzi6s=";
        targetNamespace = "kube-system";
        values = {
          metrics.enabled = true;
          storageClasses = [
            {
              name = "hcloud-volumes";
              defaultStorageClass = false;
              reclaimPolicy = "Delete";
              annotations."resize.autoresize.io/enabled" = "true";
            }
          ];
        };
      };
    };
  };
}
