{ pkgs, ... }:

let
  version = "0.7.2";
  app = pkgs.appimageTools.wrapType2 {
    pname = "waywallen";
    inherit version;
    # Pixiv sign-in loads WebKitGTK dynamically inside the AppImage environment.
    extraPkgs = pkgs: [ pkgs.webkitgtk_6_0 ];
    src = pkgs.fetchurl {
      url = "https://github.com/waywallen/waywallen/releases/download/v${version}/waywallen-${version}-x86_64.AppImage";
      hash = "sha256-V2mE8IHeybmQEQxvV3q0prDig17UBYzHzSX0dPjDczg=";
    };
  };

  display = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "waywallen-kde";
    version = "0.4.10";
    src = pkgs.fetchurl {
      url = "https://github.com/waywallen/waywallen-display/releases/download/v${version}/waywallen-kde-${version}-x86_64.zip";
      hash = "sha256-3pUQ+z1mnIXKOR39VU8M+tPqU/X/MtN0hb64JyE50N8=";
    };
    nativeBuildInputs = [ pkgs.unzip pkgs.autoPatchelfHook ];
    buildInputs = [ pkgs.kdePackages.qtdeclarative pkgs.stdenv.cc.cc.lib ];
    dontWrapQtApps = true;
    installPhase = ''
      dest=$out/share/plasma/wallpapers/org.waywallen.kde
      mkdir -p "$dest"
      cp -r metadata.json contents "$dest/"
    '';
  };

  engine = pkgs.runCommand "open-wallpaper-engine-0.4.3" {
    src = pkgs.fetchurl {
      url = "https://github.com/waywallen/open-wallpaper-engine/releases/download/v0.4.3/open-wallpaper-engine-0.4.3-linux-x86_64.zip";
      hash = "sha256-/26FzKWazReAtOG/7M2UXiX36kSI+FGPtiAcic0aTsk=";
    };
  } ''
    plugin=$out/plugins/org.waywallen.open-wallpaper-engine
    mkdir -p "$plugin"
    ${pkgs.unzip}/bin/unzip -q "$src" -d "$plugin"
    test -f "$plugin/plugin.toml"
    test -x "$plugin/bin/owe-scene"
    test -x "$plugin/bin/weweb/owe-web"
  '';

  defaults = (pkgs.formats.toml {}).generate "waywallen.toml" {
    global.renderer.enable_audio = false;
    global.auto_replay = {
      on_battery = "pause";
      fullscreen = "pause";
      gamemode = "pause";
      session_locked = "pause";
    };
    plugin.waywallen-video.fps = "30";
    plugin.waywallen-gltf.fps = "30";
    plugin.wescene-renderer.fps = "30";
  };

  launcher = pkgs.writeShellApplication {
    name = "waywallen";
    text = ''
      # Waywallen saves display assignments and preferences in this same file.
      dir="''${XDG_CONFIG_HOME:-$HOME/.config}/waywallen"
      mkdir -p "$dir"
      if [[ ! -e "$dir/config.toml" ]]; then
        install -m 600 ${defaults} "$dir/config.toml"
      fi
      # Plasma registers displays only when its wallpaper plugin is active.
      if [[ ''${1:-} == --no-ui ]]; then
        ${pkgs.kdePackages.qttools}/bin/qdbus org.kde.plasmashell /PlasmaShell \
          org.kde.PlasmaShell.evaluateScript '
            for (const desktop of desktops()) {
              if (desktop.screen >= 0 && desktop.wallpaperPlugin !== "org.waywallen.kde") {
                desktop.wallpaperPlugin = "org.waywallen.kde";
              }
            }
          ' || echo "Could not activate the Waywallen Plasma wallpaper" >&2
      fi
      export DRI_PRIME=pci-0000_05_00_0
      exec ${app}/bin/waywallen --plugin ${engine} "$@"
    '';
  };
in
{
  environment.etc."xdg/autostart/org.waywallen.waywallen.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Waywallen
    Exec=${launcher}/bin/waywallen --no-ui
    OnlyShowIn=KDE;
  '';

  environment.systemPackages = [
    launcher
    display
    (pkgs.makeDesktopItem {
      name = "waywallen";
      desktopName = "Waywallen";
      exec = "waywallen";
      categories = [ "Settings" "DesktopSettings" ];
    })
  ];
}
