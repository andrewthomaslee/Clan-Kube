{
  config,
  pkgs,
  infra,
  lib,
  ...
}: let
  inherit (infra) env;
  cfg = config.industrial-host.kubernetes.rke2.manager;
  proxyIPv4 = infra.networking.private.IPv4.proxy;
  kube = infra.kubernetes;
in {
  options.industrial-host.kubernetes.rke2.manager.enable = lib.mkEnableOption "Control plane node";

  config = lib.mkIf cfg.enable {
    # kubeconfig
    environment.variables = {
      KUBECONFIG = "/etc/rancher/rke2/rke2.yaml";
      EDITOR = "${pkgs.neovim}/bin/nvim";
    };

    # rke2
    services.rke2 = {
      role = "server";
      nodeLabel = ["role=manager"];
      disable = ["rke2-ingress-nginx"];
      extraFlags = [
        "--secrets-encryption-provider=aescbc"
        "--etcd-snapshot-compress"
        "--etcd-snapshot-retention=14"
        "--etcd-snapshot-schedule-cron=\"0 23 * * *\""
        "--tls-san=${proxyIPv4}"
        "--tls-san=kube-api-${env}"
        "--cluster-cidr=${kube.cluster-cidr.IPv4},${kube.cluster-cidr.IPv6}"
        "--service-cidr=${kube.service-cidr.IPv4},${kube.service-cidr.IPv6}"
      ];
    };

    # tailscale kube api load balancer
    services.tailscale.serve = {
      enable = true;
      services."kube-api-${env}" = {
        endpoints."tcp:6443" = "tcp://localhost:6443";
        advertised = true;
      };
    };
  };
}
