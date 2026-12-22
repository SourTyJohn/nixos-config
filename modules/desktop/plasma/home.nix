{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  wallpaper = ../../../misc/wallpaper.jpg;
  windowGap = 4;
  cornerRadius = 6;
  shellPath = "plasma/shells/org.kde.plasma.desktop";
in
{
  imports = [
    inputs.plasma-manager.homeModules.plasma-manager
    inputs.pager.homeManagerModules.default
  ];

  programs.plasmaPager.enable = true;

  # Plasma normally removes floating margins when a window touches the panel.
  # Keep the top panel floating without changing how it reserves screen space.
  xdg.dataFile.${shellPath}.source = pkgs.runCommand "floating-plasma-shell" { } ''
    cp -r ${pkgs.kdePackages.plasma-desktop}/share/${shellPath} "$out"
    chmod u+w "$out/contents/views"
    substituteInPlace "$out/contents/views/Panel.qml" \
      --replace-fail 'property bool floating: panel.floating' \
        'property bool floating: panel.floating
        readonly property bool floatingTopPanel: floating && containment?.plasmoid?.location === PlasmaCore.Types.TopEdge' \
      --replace-fail 'fixedTopFloatingPadding: floating &&' \
        'fixedTopFloatingPadding: floatingTopPanel ? ${toString windowGap} : floating &&' \
      --replace-fail 'if (panel.visibilityMode != Panel.NormalPanel && floating)' \
        'if (floatingTopPanel || (panel.visibilityMode != Panel.NormalPanel && floating))'
  '';

  # Use KDE's Qt pinentry with the GPG agent.
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-qt;
  };

  programs.plasma = {
    enable = true;

    fonts = {
      fixedWidth = {
        family = "JetBrainsMono Nerd Font Mono";
        pointSize = 11;
      };
      general = {
        family = "Roboto";
        pointSize = 11;
      };
      menu = {
        family = "Roboto";
        pointSize = 11;
      };
      small = {
        family = "Roboto";
        pointSize = 8;
      };
      toolbar = {
        family = "Roboto";
        pointSize = 11;
      };
      windowTitle = {
        family = "Roboto";
        pointSize = 11;
      };
    };

    hotkeys.commands = {
      launch-terminal-kitty = {
        name = "Launch Kitty Terminal";
        key = "Meta+T";
        command = "kitty";
      };
      launch-konsole = {
        name = "Launch Konsole";
        key = "Meta+Alt+T";
        command = "konsole";
      };
      screenshot-region = {
        name = "Capture a rectangular region of the screen";
        key = "Meta+S";
        command = "spectacle --region --nonotify";
      };
      show-all-applications = {
        name = "Show all applications in Albert";
        key = "Meta+A";
        command = ''albert show "apps "'';
      };

      # /-------------------------/ LAUNCH PROGRAMS \--------------------------\
      launch-steam = {
        name = "Launch Steam";
        key = "Meta+O";
        command = "steam -vgui";
      };
      open-root-vscode = {
        name = "Open Root VsCode";
        key = "Meta+P";
        command = ''sudo code --user-data-dir="~/.vscode-root" --no-sandbox'';
      };
      # \-------------------------\ ---------------- /-------------------------/
    };

    krunner.activateWhenTypingOnDesktop = false;

    kscreenlocker = {
      appearance.showMediaControls = false;
      appearance.wallpaper = "${wallpaper}";
      autoLock = false;
      timeout = 0;
    };

    kwin = {
      effects = {
        blur.enable = false;
        cube.enable = false;
        desktopSwitching.animation = "slide";
        dimAdminMode.enable = false;

        # Darken screen when inactive
        dimInactive.enable = true;

        fallApart.enable = false;
        fps.enable = false;
        minimization.animation = "off";
        shakeCursor.enable = false;
        slideBack.enable = false;
        snapHelper.enable = false;
        translucency.enable = false;
        windowOpenClose.animation = "off";
        wobblyWindows.enable = false;
      };

      nightLight = {
        enable = true;
        location.latitude = "52.23";
        location.longitude = "21.01";
        mode = "location";
        temperature.night = 4000;
      };

      virtualDesktops = {
        number = 5;
        rows = 1;
      };
    };

    overrideConfig = true;

    panels = [
      {
        alignment = "center";
        floating = true;
        height = 30;
        hiding = "none";
        lengthMode = "fill";
        location = "top";
        offset = 0;
        opacity = "adaptive";

        widgets = [
          { name = "org.kde.plasma.marginsseparator"; }

          {
            name = "org.kde.plasma.digitalclock";
            config = {
              Appearance = {
                autoFontAndSize = false;
                customDateFormat = "ddd   d.MM.yy";
                dateDisplayFormat = "BesideTime";
                dateFormat = "custom";
                fontSize = 11;
                fontStyleName = "Regular";
                fontWeight = 400;
                use24hFormat = 2;
              };
            };
          }

          { name = "org.kde.plasma.panelspacer"; }
  
          {
            name = "sourtyjohn.pager";
            config.Appearance = {
              inherit cornerRadius;
              borderWidth = 1;
              display = "icons";
              spacing = 8;
              dimEmptyDesktops = true;
              dynamicWidth = true;
            };
          }
          
          { name = "org.kde.plasma.panelspacer"; }

          {
            systemTray = {
              icons.scaleToFit = true;
              items = {
                showAll = false;
                shown = [
                  "org.kde.plasma.keyboardlayout"
                  "org.kde.plasma.networkmanagement"
                  "org.kde.plasma.volume"
                  "org.kde.plasma.battery"
                ];
                hidden = [
                  "org.kde.plasma.brightness"
                  "org.kde.plasma.clipboard"
                  "org.kde.plasma.devicenotifier"
                  "org.kde.plasma.mediacontroller"
                  "plasmashell_microphone"
                  "xdg-desktop-portal-kde"
                  "zoom"
                ];
                configs = {
                  "org.kde.plasma.notifications".config = {
                    Shortcuts = {
                      global = "Meta+N";
                    };
                  };
                };
              };
            };
          }

          { name = "org.kde.plasma.marginsseparator"; }
        ];
      }
    ];

    powerdevil = {
      AC = {
        autoSuspend.action = "nothing";
        dimDisplay.enable = false;
        powerButtonAction = "shutDown";
        turnOffDisplay.idleTimeout = "never";
      };
      battery = {
        autoSuspend.action = "nothing";
        dimDisplay.enable = false;
        powerButtonAction = "shutDown";
        turnOffDisplay.idleTimeout = 300;  # 5 minutes
      };
    };

    session = {
      general.askForConfirmationOnLogout = false;
      sessionRestore.restoreOpenApplicationsOnLogin = "startWithEmptySession";
    };

    shortcuts = {
      ksmserver = {
        "Lock Session" = [
          "Screensaver"
          "Meta+L"
        ];
      };

      "KDE Keyboard Layout Switcher" = {
        "Switch to Next Keyboard Layout" = "Alt+Shift";
      };

      kwin = {
        "KrohnkiteMonocleLayout" = [ ];
        "Switch to Desktop 1" = "Meta+1";
        "Switch to Desktop 2" = "Meta+2";
        "Switch to Desktop 3" = "Meta+3";
        "Switch to Desktop 4" = "Meta+4";
        "Switch to Desktop 5" = "Meta+5";
        "Window Close" = "Meta+Q";
        "Window Fullscreen" = "Meta+M";
        "Window Move Center" = "Ctrl+Alt+C";
      };

      "services/org.kde.dolphin.desktop"."_launch" = "Meta+Shift+F";
    };

    spectacle = {
      shortcuts = {
        captureEntireDesktop = "";
        captureRectangularRegion = "PrtSc";
        launch = "";
        recordRegion = "";
        recordScreen = "";
        recordWindow = "";
      };
    };

    workspace = {
      enableMiddleClickPaste = true;
      clickItemTo = "select";
      colorScheme = "CatppuccinMacchiatoLavender";
      cursor.theme = "Yaru";
      splashScreen.engine = "none";
      splashScreen.theme = "none";
      tooltipDelay = 1;
      wallpaper = "${wallpaper}";
    };

    configFile = {
      baloofilerc."Basic Settings"."Indexing-Enabled" = false;
      gwenviewrc.ThumbnailView.AutoplayVideos = true;
      kdeglobals = {
        General = {
          BrowserApplication = "brave-browser.desktop";
        };
        Icons = {
          Theme = "Tela-circle-dark";
        };
        KDE = {
          AnimationDurationFactor = 0;
        };
      };
      klaunchrc.FeedbackStyle.BusyCursor = false;
      klipperrc.General.MaxClipItems = 1000;
      kwinrc = {
        Effect-overview.BorderActivate = 9;
        Plugins = {
          krohnkiteEnabled = true;
          screenedgeEnabled = false;
        };
        "Round-Corners" = {
          ActiveOutlineAlpha = 255;
          ActiveOutlineUseCustom = false;
          ActiveOutlineUsePalette = true;
          DisableOutlineTile = false;
          DisableRoundTile = false;
          InactiveCornerRadius = cornerRadius;
          InactiveOutlineAlpha = 0;
          InactiveSecondOutlineThickness = 0;
          OutlineThickness = 1;
          SecondOutlineThickness = 0;
          Size = cornerRadius;
        };
        "Script-krohnkite" = {
          floatingClass = "brave-nngceckbapebfimnlniiiahkandclblb-Default,org.kde.kcalc,org.freedesktop.impl.portal.desktop.kde";
          screenGapBetween = windowGap;
          screenGapBottom = windowGap;
          screenGapLeft = windowGap;
          screenGapRight = windowGap;
          # Plasma reserves the panel height but not its floating offset.
          screenGapTop = 2 * windowGap;
        };
        Windows = {
          DelayFocusInterval = 0;
          FocusPolicy = "FocusFollowsMouse";
        };
      };
      plasmanotifyrc = {
        DoNotDisturb = {
          WhenFullscreen = false;
          WhenScreenSharing = false;
          WhenScreensMirrored = false;
        };
        Notifications = {
          PopupPosition = "TopRight";
          PopupTimeout = 7000;
        };
      };
      plasmarc.OSD.Enabled = false;
      spectaclerc = {
        Annotations = {
          annotationToolType = 8;
          rectangleStrokeColor = "255,0,0";
        };
        General = {
          launchAction = "DoNotTakeScreenshot";
          showCaptureInstructions = false;
          useReleaseToCapture = true;
        };
        ImageSave.imageCompressionQuality = 100;
      };
    };
    dataFile = {
      "dolphin/view_properties/global/.directory"."Dolphin"."ViewMode" = 1;
      "dolphin/view_properties/global/.directory"."Settings"."HiddenFilesShown" = true;
    };

    startup.startupScript = {
      albert = {
        text = "albert";
        priority = 8;
        runAlways = true;
      };
    };
  };
}
