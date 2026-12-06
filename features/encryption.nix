{
  lib,
  ...
}:
let
  inherit (lib)
    mkDefault
    ;
in
{
  conflaguration.features.encryption.nixos = {
    boot.initrd = {
      kernelModules = [ "cryptd" ];
      luks.devices."cryptroot".device = mkDefault "/dev/disk/by-label/NIXOS_LUKS";
    };

    services = {
      lvm.enable = true;
      udisks2.enable = true; # TODO: what depends on this again?
    };

    conflaguration.policy.autologinOkay = true;
  };

  conflaguration.features.encryption.homeManager = { };
}
