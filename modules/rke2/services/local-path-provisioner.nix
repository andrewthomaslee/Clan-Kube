{
  config,
  lib,
  industrial-host-utils,
  ...
}: let
  inherit (industrial-host-utils) ifManager;
  cfg = config.industrial-host.kubernetes.rke2.services.local-path-provisioner;
in {
  options.industrial-host.kubernetes.rke2.services.local-path-provisioner.enable = lib.mkEnableOption "local-path-provisioner";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2.autoDeployCharts = lib.optionalAttrs ifManager {
      local-path-provisioner = {
        name = "local-path-provisioner";
        repo = "https://charts.containeroo.ch";
        version = "0.0.35";
        hash = "sha256-E96d1qGLFhHDz9Tsg8iXNHZZnqdZ0Z/nRfUn7UdMPUU=";
        targetNamespace = "kube-system";
        values.namespaceOverride = "kube-system";
      };
    };
  };
}
