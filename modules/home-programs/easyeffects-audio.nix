# AUDIO DRIVER

{ pkgs, ... }:
{
  services.easyeffects = {
    enable = true;
    # Optional: auto-load a saved preset name on startup
    preset = "default";
  };
}