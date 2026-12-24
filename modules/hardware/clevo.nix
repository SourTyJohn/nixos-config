{ config, pkgs, lib, ... }:

let
  inherit (config.boot.kernelPackages) kernel kernelModuleMakeFlags;
  version = "0.2.3";
  src = pkgs.fetchurl {
    name = "ccenter023.tar.gz";
    url = "https://github.com/sawongam/clevo-control-center-linux/releases/download/v${version}/ccenter-${version}-linux-x64.tar.gz";
    hash = "sha256-gEfqAR834l/ufoYPS8spe1ff5/T7e/NS4++JFrF8yWo=";
  };

  drivers = pkgs.stdenv.mkDerivation {
    pname = "clevo-drivers";
    inherit version src;
    keyboard = pkgs.fetchurl {
      name = "clevokbd.tar.gz";
      url = "https://codeload.github.com/wessel-novacustom/clevo-keyboard/tar.gz/a74104c014593d4a9f6aa56054917595ae3064d6";
      hash = "sha256-X6NYfHocWjldh/EhpbDsKKK//JjqMBd2l9tiXOujyQo=";
    };
    nativeBuildInputs = kernel.moduleBuildDependencies;
    postUnpack = ''
      mkdir "$sourceRoot/keyboard"
      tar xf "$keyboard" -C "$sourceRoot/keyboard" --strip-components=1
      echo 'obj-m := kernel/ keyboard/' > "$sourceRoot/Kbuild"
      echo 'obj-m := src/tuxedo_keyboard.o src/clevo_acpi.o src/clevo_wmi.o' > "$sourceRoot/keyboard/Kbuild"
    '';
    makeFlags = kernelModuleMakeFlags ++ [
      "-C" "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
      "M=$(PWD)"
      "INSTALL_MOD_PATH=${placeholder "out"}"
    ];
    buildFlags = [ "modules" ];
    # Kbuild signs each module and installs the certificates NixOS aggregates.
    installTargets = [ "modules_install" ];
  };

  ccenter = pkgs.stdenv.mkDerivation {
    pname = "ccenter";
    inherit version src;
    nativeBuildInputs = with pkgs; [ autoPatchelfHook makeWrapper ];
    buildInputs = with pkgs; [ python3 stdenv.cc.cc.lib zlib fontconfig ];
    # Optional .NET tracing provider, not used by Control Center.
    autoPatchelfIgnoreMissingDeps = [ "liblttng-ust.so.0" ];
    dontStrip = true;
    installPhase = ''
      mkdir -p "$out/bin" "$out/libexec"
      cp -a dist "$out/libexec/ccenter"
      # The release tarball prepends its top-level directory to relative links.
      for link in "$out"/libexec/ccenter/*/*; do
        if [[ -L "$link" ]]; then
          ln -sfn "../lib/''${link##*/}" "$link"
        fi
      done
      install -m755 cli/ccenterctl daemon/ccenterd "$out/bin/"
      install -Dm644 packaging/ccenter.desktop "$out/share/applications/ccenter.desktop"
      install -Dm644 packaging/ccenter.png "$out/share/icons/hicolor/256x256/apps/ccenter.png"
      makeWrapper "$out/libexec/ccenter/ControlCenter30/ControlCenter30" "$out/bin/ccenter" \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (with pkgs; [
          icu openssl libX11 libXext libXrender libXrandr libXi libXcursor libICE libSM
        ])}
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      "$out/bin/ccenterctl" --help >/dev/null
      "$out/bin/ccenterd" --help >/dev/null
    '';
  };
in
{
  boot.extraModulePackages = [ drivers ];
  boot.kernelModules = [ "ccenter_dchu" "clevo_acpi" "clevo_wmi" "tuxedo_keyboard" ];
  environment.systemPackages = [ ccenter ];

  systemd.services.ccenterd = {
    description = "Clevo Control Center";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      ExecStart = "${ccenter}/bin/ccenterd";
      RuntimeDirectory = "ccenter";
      StateDirectory = "ccenter";
      Restart = "on-failure";
      RestartPreventExitStatus = 78;
      RestartSec = 2;
      ProtectHome = true;
      ProtectSystem = "strict";
      NoNewPrivileges = true;
      PrivateNetwork = true;
      RestrictAddressFamilies = "AF_UNIX";
    };
  };
}
