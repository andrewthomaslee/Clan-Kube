{
  config,
  lib,
  ...
}: let
  cfg = config.industrial-host.kubernetes.rke2.worker;
in {
  options.industrial-host.kubernetes.rke2.worker.enable = lib.mkEnableOption "Control plane node";

  config = lib.mkIf cfg.enable {
    # rke2
    services.rke2 = {
      role = "agent";
      nodeLabel = ["role=worker"];
    };
  };
}
