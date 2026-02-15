{
  config,
  lib,
  infra,
  industrial-host-utils,
  ...
}: let
  domain = infra.meta.domain;
  cfg = config.industrial-host.kubernetes.rke2.services.harbor;
  inherit (industrial-host-utils) mkPasswordHashGenerator;
in {
  options.industrial-host.kubernetes.rke2.services.harbor.enable = lib.mkEnableOption "harbor";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2.autoDeployCharts.harbor = {
      name = "harbor";
      repo = "https://helm.goharbor.io";
      version = "";
      hash = "";
      targetNamespace = "kube-system";
      values = {
        namespace = "kube-system";
      };
    };
  };
}
