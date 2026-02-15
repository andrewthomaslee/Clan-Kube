{
  pkgs,
  config,
  infra,
  ...
}: rec {
  # Generates an envfile for clan.core.vars.generators from a list of env vars
  mkEnvGenerator = envs: rec {
    files.envfile = {};
    runtimeInputs = [pkgs.coreutils];
    prompts = pkgs.lib.genAttrs envs (name: {
      persist = false;
    });

    # Invalidate on env change
    validation.script = script;

    script = ''
      mkdir -p $out
      cat <<EOT >> $out/envfile
      ${builtins.concatStringsSep "\n" (map (e: "${e}='$(cat $prompts/${e})'") envs)}
      EOT
    '';
  };

  # Generates a password and hash for clan.core.vars.generators
  mkPasswordHashGenerator = name: {
    share = true;
    files = {
      password.deploy = false;
      hash.secret = false;
    };
    runtimeInputs = with pkgs; [apacheHttpd openssl];
    script = ''
      mkdir -p $out/
      echo "$(openssl rand -hex 64)" > $out/password
      htpasswd -cBb $out/hash ${name} "$(cat $out/password)"
    '';
  };

  # move a file to the rke2 server manifests directory
  moveToManifests = name: path: {
    "sops2manifests-${name}" = {
      description = "move secrets to /var/lib/rancher/rke2/server/manifests/";
      wantedBy = ["multi-user.target"];
      after = ["rke2-server.service"];
      serviceConfig = {
        Type = "oneshot";
        User = "root";
        ExecStart = "${pkgs.rsync}/bin/rsync -a ${path} /var/lib/rancher/rke2/server/manifests/";
      };
    };
  };

  # writes a yaml file to nix store, name must end in .yaml
  writeYamlFile = name: config:
    with pkgs;
      stdenv.mkDerivation {
        name = name;
        buildInputs = [json2yaml]; # Use a tool for conversion
        src = writeText "${name}.json" (builtins.toJSON config); # Start with JSON string
        buildCommand = ''
          json2yaml "$src" > "$out"
        '';
      };

  # gets the first 3 characters of the hostname
  getRole = hostName: builtins.substring 0 3 hostName;

  # bool for different roles
  ifManager = getRole config.networking.hostName == "mng";
  ifWorker = getRole config.networking.hostName == "wrk";
  ifDocker = getRole config.networking.hostName == "doc";

  # bool for different environments
  ifProd = infra.env == "prod";
  ifDev = infra.env == "dev";
}
