{ ... }:
{
  security.rtkit.enable = true;
  
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Required so EasyEffects can persist settings and active presets
  programs.dconf.enable = true;
}
