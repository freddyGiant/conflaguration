{
  conflaguration.features.myDesktop.homeManager =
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

      programs.niri.settings.binds."Mod+T".spawn = [ "footclient" ];
    };
}
