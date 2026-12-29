# Host-specific configuration for the desktop machine.
{ lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core.nix
    ../../modules/hardware.nix
    ../../modules/desktop.nix
    ../../modules/development.nix
    ../../modules/home-manager.nix
    ../../modules/packages.nix
    ../../modules/users.nix
  ];

  networking.hostName = "desktop";
  system.stateVersion = "26.05";

  # UEFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Steam's udev uaccess ACL blocks kanata from opening /dev/uinput.
  services.udev.extraRules = ''
    SUBSYSTEM=="misc", KERNEL=="uinput", RUN+="${pkgs.acl}/bin/setfacl -m g::rw /dev/%k"
  '';

  systemd.services.kanata-rk71.serviceConfig = {
    # Run ExecStartPre as host root to repair the existing node.
    PrivateUsers = lib.mkForce false;
    ExecStartPre = [
      "+${pkgs.acl}/bin/setfacl -m g::rw /dev/uinput"
    ];
  };

  services.kanata = {
    enable = true;
    keyboards.rk71.config = ''
      (defsrc
        ins
      )
      (deflayer base
        prtsc
      )
    '';
  };
}
