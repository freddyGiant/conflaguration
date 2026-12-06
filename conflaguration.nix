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
    mkOptionType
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

      # from https://github.com/NixOS/nixpkgs/blob/901c54c08bdc20e00c2b3c73716b97497b1b3c74/nixos/modules/misc/nixpkgs.nix#L12-L55

      # configType = lib.mkOptionType {
      #   name = "nixpkgs-config";
      #   description = "nixpkgs config";
      #   check =
      #     x:
      #     let
      #       traceXIfNot = c: if c x then true else lib.traceSeqN 1 x false;
      #     in
      #     traceXIfNot isConfig;
      #   merge = args: lib.foldr (def: mergeConfig def.value) { };
      # };

      overlayType = mkOptionType {
        name = "nixpkgs-overlay";
        description = "nixpkgs overlay";
        check = lib.isFunction;
        merge = lib.mergeOneOption;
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
                overlays = mkOption {
                  type = types.listOf overlayType;
                  default = [ ];
                  description = "nixpkgs overlays applied by this feature";
                };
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

      nixpkgsConfig = mkOption {
        type = types.lazyAttrsOf types.raw;
        default = {
          allowUnfree = true;
        };
        description = "Values to be passed to `import inputs.nixpkgs`, etc.";
      };

      # for convenience, mainly
      lib = mkOption {
        type = types.lazyAttrsOf types.raw;
        default = { };
        description = "Helpers, constants, and hopefully no state.";
      };
    };

  # construct outputs
  config.flake =
    let
      featuresOfClass = class: map (f: cfg.features.${f}.${class});
      hostsOfClass = class: lib.filterAttrs (_: h: h.class == class) cfg.hosts;
      overlaysOf = map (f: cfg.features.${f}.overlays);
      policy = cfg.features.policy;
      # unfortunate? but we don't change it too often
      nixosStateVersion = "25.05";
      homeManagerStateVersion = "26.11";
      mkBasePkgs =
        system: features:
        import inputs.nixpkgs {
          inherit system;
          config = cfg.nixpkgsConfig;
          inherit overlaysOf features;
        };
    in
    {
      nixosConfigurations =
        hostsOfClass "nixos"
        |> lib.mapAttrs (
          hostname: host:
          inputs.nixpkgs.lib.nixosSystem {
            modules = [
              host.nixos
              {
                imports = featuresOfClass "nixos" host.features;
                # NOTE: for homeManagerConfiguration, simply pass this as pkgs =
                nixpkgs.pkgs = mkBasePkgs host.system host.features;

                networking.hostName = hostname;
                nixpkgs.hostPlatform = host.system;
                users.users.${host.myUser}.isNormalUser = true;

                i18n.defaultLocale = "C.UTF-8";

                nix.settings.experimental-features = [
                  "nix-command"
                  "pipe-operators"
                  "flakes"
                ];

                system.stateVersion = nixosStateVersion;
              }

              inputs.home-manager.nixosModules.home-manager
              {
                home-manager.users.${host.myUser} = {
                  imports = [
                    host.homeManager
                    { imports = featuresOfClass "homeManager" host.features; }
                    policy.homeManager
                  ];

                  home.stateVersion = homeManagerStateVersion;
                };

                # important
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
              }

              policy.nixos
            ];
          }
        );
    };

  config.conflaguration.lib.fromInput =
    input: final:
    import input {
      inherit (final.stdenv.hostPlatform) system;
      inherit (final) config;
    };

  # for development
  config.perSystem = { pkgs, ... }: {
    formatter = pkgs.nixfmt-tree;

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
            conflaguration.features = {
              ''${"featureName"}.nixos = { ... }: {
              };

              ''${"featureName"}.homeManager = { ... }: {
              };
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
