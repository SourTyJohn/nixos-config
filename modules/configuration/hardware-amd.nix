{ config, lib, pkgs, ... }:

{
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    # Blackwell (RTX 5050) requires the open kernel modules.
    open = true;
    nvidiaSettings = true;

    prime = {
      offload = {
        enable = lib.mkDefault true;
        enableOffloadCmd = lib.mkDefault true;
      };
      sync.enable = lib.mkDefault false;

      # Placeholders: update from `lspci -D -d ::03xx` on the laptop.
      amdgpuBusId = "PCI:0@0:0:0";
      nvidiaBusId = "PCI:1@0:0:0";
    };
  };
}
