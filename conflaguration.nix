{
  lib,
  config,
  inputs,
  options,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    ;

  cfg = config.conflaguration;
  opt = options.conflaguration;
in
{
  imports = [ ./policy.nix ];

  options.conflaguration =
    let
      mkFeatureOption =
        class: label:
        mkOption {
          type = types.deferredModule;
          default = { };
          apply =
            m:
            { ... }:
            {
              _class = class;
              _file = "${label} for ${class}";
              imports = [ m ];
            };
        };
    in
    {
      # TODO: should find another home
      username = mkOption {
        default = "vrad";
        type = types.strMatching "^[a-z_]([a-z0-9_-]{0,31}|[a-z0-9_-]{0,30}\$)$";
      };

      features = mkOption {
        default = { };
        type = types.lazyAttrsOf (
          types.submodule (
            { name, ... }: {
              options = {
                nixos = mkFeatureOption "nixos" "conflaguration feature ${name}";
                homeManager = mkFeatureOption "homeManager" "conflaguration feature ${name}";
              };
            }
          )
        );
      };

      hosts = mkOption {
        default = { };
        type = types.attrsOf (
          types.submodule (
            { name, ... }: {
              options = {
                system = mkOption { type = types.enum lib.systems.flakeExposed; };

                myUser = mkOption {
                  type = opt.username.type;
                  default = cfg.username;
                };

                features = mkOption {
                  type = types.listOf (types.enum (lib.attrNames cfg.features));
                  default = [ ];
                };

                class = mkOption {
                  type = types.enum [
                    "nixos"
                  ];
                };

                nixos = mkFeatureOption "nixos" "conflaguration host ${name} base module";
                homeManager = mkFeatureOption "homeManager" "conflaguration host ${name} base module";
              };
            }
          )
        );
      };
    };

  config.flake =
    let
      featuresOfClass = class: map (f: cfg.features.${f}.${class});
      hostsOfClass = class: lib.filterAttrs (_: h: h.class == class) cfg.hosts;
      policy = config.conflaguration.features.policy;
    in
    {
      nixosConfigurations =
        hostsOfClass "nixos"
        |> lib.mapAttrs (
          hostname: host:
          inputs.nixpkgs.lib.nixosSystem {
            modules = [
              policy.nixos
              host.nixos
              {
                imports = featuresOfClass "nixos" host.features;
                networking.hostName = hostname;
                nixpkgs.hostPlatform = host.system;
                users.users.${host.myUser}.isNormalUser = true;

                i18n.defaultLocale = "C.UTF-8";

                nixpkgs.config.allowUnfree = true;
                nix.settings.experimental-features = [
                  "nix-command"
                  "pipe-operators"
                  "flakes"
                ];
                # unfortunate? but we don't change it too often
                system.stateVersion = "25.05";
              }

              inputs.home-manager.nixosModules.home-manager
              {
                home-manager.users.${host.myUser} = {
                  imports = [
                    policy.homeManager
                    host.homeManager
                    { imports = featuresOfClass "homeManager" host.features; }
                  ];

                  home.stateVersion = "26.11";
                };

                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
              }
            ];
          }
        );
    };

  config.perSystem = { pkgs, ... }: {
    apps.addFeature = {
      type = "app";
      meta.description = "Add a feature file to ./features/ and flake.nix";
      program = pkgs.writeShellApplication {
        name = "addFeature";
        runtimeEnv.featureBoilerplate = pkgs.writeText "featureBoilerplate" /* nix */ ''
          {
            lib,
            ...
          }:
          let
            inherit (lib)
              ;
          in
          {
            conflaguration.features.''${"featureName"}.nixos = { ... }: {
            };

            conflaguration.features.''${"featureName"}.homeManager = { ... }: {
            };
          }
        '';
        text = /* sh */ ''
          if [[ ! (-d ./.git && -f ./flake.nix) ]]; then
            echo "You\'re in $PWD! Aborting."
            exit 1
          fi
          if [[ "$1" = "" ]]; then
            echo 'usage: nix run addFeature <feature_name>'
            exit
          fi
          if [[ ! "$1" =~ ^[a-zA-Z]+$ ]]; then
            echo 'Features names should only contain letters!'
            exit 1
          fi

          name=$1
          file="./features/$name.nix"

          sed "s/featureName/$name/" $featureBoilerplate > "$file"
          ex ./flake.nix > /dev/null <<EOF
          /imports = [$
          /];$
          normal O$file
          write
          EOF
        '';
      };
    };
  };
}
