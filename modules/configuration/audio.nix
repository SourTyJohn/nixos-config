{ pkgs, ... }:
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

  systemd.services.alsa-mic-gain = {
    description = "Set clean ALSA microphone boost and capture gain";
    after = [ "sound.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeShellScript "set-alsa-mic" ''
        ${pkgs.alsa-utils}/bin/amixer -c 0 sset 'Mic Boost' 0% 2>/dev/null || true
        ${pkgs.alsa-utils}/bin/amixer -c 0 sset 'Internal Mic Boost' 0% 2>/dev/null || true
        ${pkgs.alsa-utils}/bin/amixer -c 0 sset 'Capture' 60% 2>/dev/null || true
      '';
    };
  };

}
