{
  conflaguration.features.foot.homeManager =
    { config, ... }:
    {
      programs.foot = {
        enable = true;
        settings.main = {
          term = "xterm-256color";
          dpi-aware = "yes";
        };
        settings.mouse.hide-when-typing = "yes";

        server.enable = true;
        server.systemdTarget = "graphical-session.target";
      };

      wayland.windowManager.niri.settings.binds."Mod+T".spawn = [ "footclient" ];
    };
}
