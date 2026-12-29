# System-wide packages, grouped by purpose.
{ inputs, pkgs, ... }:
let
  ditto = inputs.ditto.packages.${pkgs.stdenv.hostPlatform.system}.default;
  claude-code = inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
in
{
  environment.systemPackages = with pkgs; [
    # Core CLI tools
    git
    vim
    neovim
    helix
    wget
    curl
    unzip
    ripgrep
    fd
    fzf
    btop
    fastfetch
    tmux
    tmuxinator
    mosh
    mtr
    stow
    nom
    yazi
    atac
    lazygit
    lazydocker
    cloc
    gnumake
    gcc
    tree-sitter
    appimage-run
    playwright
    prettier
    air

    # Desktop
    firefox
    google-chrome
    vivaldi
    ghostty
    fuzzel
    swaylock
    swaybg
    bibata-cursors
    hyprpicker
    voxtype-vulkan
    vulkan-tools

    # Languages
    nodejs
    pnpm
    go
    zig

    # Python
    (python3.withPackages (
      ps: with ps; [
        pip
        requests
        numpy
      ]
    ))

    # XWayland
    xwayland-satellite

    # For Google Drive
    rclone

    git-crypt
    gnupg
    pinentry-curses

    fnm

    # AI
    claude-code

    # Video
    vlc
    wl-screenrec
    libnotify
    wl-clipboard
    slurp

    # Rust
    cargo
    pkg-config

    # texo runtime (LaTeX compile, PDF preview, sandboxing)
    tectonic
    poppler-utils
    bubblewrap
  ];

  # Let cargo builds (e.g. `cargo install texo`) find libdbus via pkg-config.
  environment.sessionVariables.PKG_CONFIG_PATH = "${pkgs.dbus.dev}/lib/pkgconfig";

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
    pinentryPackage = pkgs.pinentry-gnome3;
    settings = {
      default-cache-ttl-ssh = 28800;
      max-cache-ttl-ssh = 28800;
    };
  };

  # ditto reads /dev/input/event*, so it needs a capability wrapper.
  security.wrappers.ditto = {
    owner = "root";
    group = "root";
    capabilities = "cap_dac_read_search=ep";
    source = "${ditto}/bin/ditto";
  };

  # xwayland-satellite 0.8.2 has a regression that makes Steam's popup menus
  # close immediately. Pin 0.8.3 until the nixpkgs pin is updated.
  nixpkgs.overlays = [
    (_final: prev: {
      xwayland-satellite =
        inputs.nixpkgs-xwayland.legacyPackages.${prev.stdenv.hostPlatform.system}.xwayland-satellite;
    })
  ];

  # Steam
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };

  # Sober (Roblox) is only distributed via Flathub.
  services.flatpak.enable = true;

  # Install Flathub and Sober at boot.
  systemd.services.flatpak-sober = {
    description = "Install Sober (Roblox) Flatpak";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    script = ''
      flatpak remote-add --system --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
      if ! flatpak info --system org.vinegarhq.Sober >/dev/null 2>&1; then
        flatpak install --system --noninteractive -y flathub org.vinegarhq.Sober
      fi
    '';
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };

  # Firefox
  programs.firefox = {
    enable = true;
    preferences = {
      "browser.link.open_newwindow.restriction" = 0;
    };
  };
}
