{
  self,
  infra,
}: let
  web = infra.networking.public;
  private = infra.networking.private;
in {
  inherit (infra) meta;

  # dynamically add machines from infra.json and automatically assigns the "manager" or "worker" tag based on the hostname
  machines =
    builtins.mapAttrs (name: _: {
      tags =
        if builtins.substring 0 3 name == "mng"
        then ["manager"]
        else if builtins.substring 0 3 name == "wrk"
        then ["worker"]
        else if name == "proxy"
        then ["proxy"]
        else if builtins.substring 0 3 name == "doc"
        then ["docker"]
        else throw "cannot determine machine type from ${name}";
    })
    web.IPv6;

  instances = {
    # dynamically add machines by mapping over the IPv6 addresses defined in infra.json
    internet = {
      module.name = "internet";
      roles.default.machines =
        builtins.mapAttrs (name: ip: {
          settings.host = ip;
        })
        web.IPv6;
    };

    # End-2-end encrypted P2P IPv6 overlay network
    # https://docs.clan.lol/main/services/official/mycelium/
    mycelium = {
      roles.peer.tags.all = {};
      roles.peer.settings.addHostedPublicNodes = false;
      roles.peer.extraModules = [
        {
          # dynamically add peers from infra.json Private IPs
          services.mycelium.peers =
            builtins.map
            (ip: "tcp://${ip}:9651")
            (builtins.attrValues private.IPv4);
          networking.firewall = {
            allowedTCPPorts = [9651];
            trustedInterfaces = ["mycelium"];
          };
        }
      ];
    };

    # root user definition
    user-root = {
      module.name = "users";
      roles.default.tags.all = {};
      roles.default.settings = {
        user = "root";
        share = true;
      };
      roles.default.extraModules = [./users/root.nix];
    };

    # netsa user definition
    user-netsa = {
      module.name = "users";
      roles.default.tags.all = {};
      roles.default.settings = {
        user = "netsa";
        share = true;
      };
      roles.default.extraModules = [./users/netsa.nix];
    };

    # machine-type clan service, worker and manager are automatically assigned the "manager" and "worker" tags
    machine-type = {
      module.input = "self";
      module.name = "@industrial-host/machine-type";
      roles.manager.tags.manager = {};
      roles.worker.tags.worker = {};
      roles.proxy.tags.proxy = {};
      roles.docker.tags.docker = {};
    };

    # imports all modules from ./modules/<module-name> on all machines
    importer = {
      module.name = "importer";
      roles.default.tags.all = {};
      # Import all modules from ./modules/<module-name> on all machines
      roles.default.extraModules = map (m: ./modules + "/${m}") (builtins.attrNames self.nixosModules);
    };
  };
}
