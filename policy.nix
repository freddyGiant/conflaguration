{
  lib,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    ;
in
{
  conflaguration.features.policy.nixos =
    { config, ... }:
    let
      cfg = config.conflaguration.policy;
    in
    {
      options.conflaguration.policy = {
        autologinOkay = mkOption {
          type = types.bool;
          default = false;
          internal = true;
          description = "Whether it's safe to enable autologin on this system.";
        };
      };

      config.assertions = [
        {
          assertion =
            (config.services.getty.autologinUser != null)
            -> (cfg.autologinOkay && config.boot.initrd.luke.devices != [ ]);
          message = "Do not use autologin on unencrypted systems!";
        }
      ];
    };

  conflaguration.features.policy.homeManager = {
  };
}
