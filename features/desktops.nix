# https://github.com/sodiboo/niri-flake/blob/main/docs.md
# https://github.com/sodiboo/niri-flake?tab=readme-ov-file
#
# NOTE: niri hardly benefits from UWSM at all.
# In systemd mode (e.g. launched with `niri-session`), it already wraps any
# launch commands as proper systemd units.
# Otherwise, if you want proper daemons and control, write a systemd service.
#
# TODO:
# - clip to geometry for ff
# - xdg-desktop-portal-gnome: required for screencasting support.
#   - gnome style settings?
# - mako
# - xwayland args for steam
# - dolphin?
# - gamescope??
# - window swallowing
{
  config,
  lib,
  ...
}:
let
  inherit (lib)
    getExe'
    ;
  cfg = config.conflaguration;
in
{
  # TODO: come up with a better name for this feature
  conflaguration.features.niri = {
    nixos =
      {
        config,
        ...
      }:
      {
        programs.niri.enable = true;

        services.greetd = {
          enable = true;
          settings.default_session = {
            command = getExe' config.programs.niri.package "niri-session";
            user = cfg.username;
          };
        };

        # systemd.user.services.niri.enableDefaultPath = false;

        hardware.graphics = {
          enable = true;
          enable32Bit = true;
        };
      };

    homeManager =
      {
        config,
        pkgs,
        ...
      }:
      {
        wayland.windowManager.niri = {
          enable = true;

          checkConfig = true;

          settings.prefer-no-csd = { };
          settings.binds = {
            "Mod+Shift+Slash".show-hotkey-overlay = { };
            "Ctrl+Alt+Delete".quit = { };
            # TODO: you know what
            # TODO: screenshot -> clipboard?
            Print.screenshot = { };
          };

          # TODO: move me to directories?
          settings.screenshot-path = "${config.xdg.userDirs.pictures}/screenshots/%Y-%m-%d_%H-%M-%S.png";
        };

        services.mako.enable = true;
        home.packages = [ pkgs.libnotify ];

        # i don't think home-manager declares enough portals(?)
        # https://github.com/nix-community/home-manager/blob/f06f91ad43ac40f9919a32d671feff3777260870/modules/services/window-managers/niri.nix
        # https://wiki.archlinux.org/title/XDG_Desktop_Portal#List_of_backends_and_interfaces
        xdg.portal = {
          enable = true;

          xdgOpenUsePortal = true;
          config.common.default = "*";
          extraPortals = with pkgs; [
            # screencasting, and i guess everything else. sigh.
            xdg-desktop-portal-gnome
            # minimal
            xdg-desktop-portal-gtk
            # satisfies apps wanting secrets portal (even though i don't use it)
            oo7-portal
          ];
        };

        services.polkit-gnome.enable = true;

        # is this necessary?
        systemd.user.sessionVariables.NIXOS_OZONE_WL = "1";
      };
  };
}
