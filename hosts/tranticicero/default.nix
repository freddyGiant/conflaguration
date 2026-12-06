{
  config,
  lib,
  ...
}:
let
  cfg = config.conflaguration;
in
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

      services.getty.autologinUser = config.conflaguration.username;
      services.logind.settings.Login.HandlePowerKey = "ignore";

      virtualisation.vmVariant = {
        services.keyd.enable = lib.mkForce false;
        users.users.${cfg.username}.initialPassword = "test";

        virtualisation.sharedDirectories.sync = {
          # this is nixos territory
          source = "/home/${cfg.username}/sync";
          target = "/home/${cfg.username}/sync";
        };

        virtualisation.memorySize = 4096;
        virtualisation.cores = 4;
        virtualisation.qemu.options = [
          "-device virtio-vga-gl"
          "-display sdl,gl=on"
        ];

        hardware.graphics.enable = true;
        networking.firewall.allowedTCPPorts = [ 22 ];

        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;

        # TODO
        # virtualisation.forwardPorts = [
        #   { from = "host"; host.port = 2222; guest.port = 22; }
        #   { from = "host"; host.port = 8080; guest.port = 80; }
        #   { from = "host"; host.port = 5433; guest.port = 5432; }
        # ];
      };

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

      # NOTE: reconsider when using systemd-networkd on servers?
      networking.useDHCP = lib.mkDefault true;

      hardware.graphics.enable = true;
      hardware.enableAllFirmware = true;
    };
  };
}
