# Animated folio-style background rendered by Quickshell on Niri's background layer.
{ pkgs, ... }:
{
  home.packages = [ pkgs.quickshell ];

  xdg.configFile."quickshell/bg".source = ./files/quickshell/bg;
  xdg.configFile."quickshell/hotkeys".source = ./files/quickshell/hotkeys;
}
