# Hardware support shared by all hosts.
{ ... }:
{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Compressed swap in RAM. Without any swap, filling memory (e.g. many
  # Chromium test workers plus Docker) freezes the desktop instead of
  # letting the kernel reclaim or OOM-kill a process.
  zramSwap.enable = true;
}
