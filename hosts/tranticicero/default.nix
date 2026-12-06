{
  config,
  lib,
  ...
}:
{
  systems = [ "x86_64-linux" ];

  conflaguration.hosts.tranticicero = {
    class = "nixos";
    system = "x86_64-linux";

    features = [
      "diskEncryption"
      "foot"
      "niri"
      "steam"
      "vrad"
      "xboxController"
    ];

    nixos = {
      imports = [ ./hardware-configuration.nix ];

      services.logind.settings.Login.HandlePowerKey = "ignore";

      boot = {
        loader.systemd-boot.enable = true;
        loader.efi.canTouchEfiVariables = true;

        # where did these come from? don't remember
        initrd.availableKernelModules = [
          "ahci"
          "ehci_pci"
          "sdhci_pci"
          "rtsx_pci_sdmmc"
          "sd_mod"
          "usb_storage"
        ];
      };

      services.getty.autologinUser = config.conflaguration.username;

      hardware.graphics.enable = true;

      # NOTE: reconsider when using systemd-networkd on servers?
      networking.useDHCP = lib.mkDefault true;

      hardware.enableAllFirmware = true;
    };
  };
}
