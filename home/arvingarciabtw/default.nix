# User-level configuration for arvingarciabtw.
{ ... }:
{
  imports = [
    ./dotfiles.nix
    ./niri.nix
    ./noctalia.nix
    ./quickshell.nix
  ];

  home = {
    username = "arvingarciabtw";
    homeDirectory = "/home/arvingarciabtw";
    stateVersion = "26.05"; # Match system.stateVersion.
  };
}
