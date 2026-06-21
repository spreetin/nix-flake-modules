{
  flake.modules = {
    homeManager.niri =
      {
        inputs,
        pkgs,
        lib,
        config,
        ...
      }:
      let
        netwatch-bar = pkgs.writeShellApplication {
          name = "netwatch-bar";
          runtimeInputs = with pkgs; [
            coreutils
            inotify-tools
          ];
          text = builtins.readFile ./netwatch-bar.sh;
        };
      in
      {
        imports = [
          inputs.noctalia.homeModules.default
        ];

        home.packages = with pkgs; [
          kdePackages.qttools
          kdePackages.kdeconnect-kde
        ];

        programs = {
          noctalia-shell = {
            enable = true;
            #systemd.enable = true;
            plugins = {
              sources = [
                {
                  enabled = true;
                  name = "Official Noctalia Plugins";
                  url = "https://github.com/noctalia-dev/noctalia-plugins";
                }
              ];
              states = {
                network-manager-vpn = {
                  enabled = true;
                  sourceUrl = "https://github.com/noctalia-dev/noctalia-plugins";
                };
                privacy-indicator = {
                  enabled = true;
                  sourceUrl = "https://github.com/noctalia-dev/noctalia-plugins";
                };
                tailscale = {
                  enabled = true;
                  sourceUrl = "https://github.com/noctalia-dev/noctalia-plugins";
                };
              };
            };
            pluginSettings = {
              tailscale = {
                showIpAddress = false;
                showPeerCount = true;
                terminalCommand = "kitty";
                defaultPeerAction = "ssh";
              };
            };
            settings = {
              settingsVersion = 42;
              bar = {
                backgroundOpacity = lib.mkForce "0.75";
                useSeparateOpacity = true;
                capsuleOpacity = "1.0";
                outerCorners = false;
                widgets = {
                  left = [
                    {
                      id = "Launcher";
                    }
                    {
                      id = "SystemMonitor";
                      compactMode = false;
                    }
                    {
                      id = "ActiveWindow";
                      maxWidth = 500;
                    }
                    {
                      id = "plugin:privacy-indicator";
                    }
                  ];
                  center = [
                    {
                      id = "KeyboardLayout";
                      displayMode = "forceOpen";
                      showIcon = true;
                    }
                    {
                      id = "Workspace";
                    }
                    {
                      id = "Clock";
                      formatHorizontal = "yyyy-MM-dd HH:mm";
                    }
                    {
                      id = "MediaMini";
                      maxWidth = 350;
                    }
                    {
                      id = "CustomButton";
                      textCommand = lib.getExe netwatch-bar;
                      textStream = true;
                      parseJson = true;
                      hideMode = "expandWithOutput";
                      # Text-only: showIcon=false avoids the "question-mark" fallback
                      # glyph CustomButton renders for expandWithOutput + empty icon.
                      showIcon = false;
                      showExecTooltip = false;
                      showTextTooltip = true;
                      maxTextLength = {
                        horizontal = 14;
                        vertical = 14;
                      };
                    }
                  ];
                  right = [
                    {
                      id = "Tray";
                    }
                    {
                      id = "NotificationHistory";
                    }
                    {
                      id = "Network";
                    }
                    {
                      id = "plugin:tailscale";
                    }
                    {
                      id = "plugin:network-manager-vpn";
                    }
                    {
                      id = "Battery";
                    }
                    {
                      id = "Volume";
                    }
                    {
                      id = "Brightness";
                    }
                    {
                      id = "ControlCenter";
                    }
                  ];
                };
              };
              general = {
                enableShadows = false;
              };
              ui = {
                fontDefault = "Fira Sans";
                #fontFixed = "Fira Mono";
                fontDefaultScale = "1.1";
                fontFixedScale = "1.1";
              };
              location = {
                name = "Örebro";
                showWeekNumberInCalendar = true;
                firstDayOfWeek = 1;
              };
              wallpaper = {
                enabled = true;
                overviewEnabled = false;
                directory = "/home/david/dotfiles/assets/wallpaper/";
                fillColor = "#1e1e2e";
                solidColor = "#1e1e2e";
              };
              appLauncher = {
                enableClipboardHistory = true;
                terminalCommand = "kitty -e";
              };
              controlCenter = {
                shortcuts = {
                  left = [
                    {
                      id = "Network";
                    }
                    {
                      id = "Bluetooth";
                    }
                    {
                      id = "WallpaperSelector";
                    }
                    {
                      id = "NoctaliaPerformance";
                    }
                  ];
                  right = [
                    {
                      id = "Notifications";
                    }
                    {
                      id = "PowerProfile";
                    }
                    {
                      id = "KeepAwake";
                    }
                    {
                      id = "NightLight";
                    }
                  ];
                };
              };
              dock = {
                enabled = false;
                animationSpeed = "1.5";
              };
              notifications = {
                lowUrgencyDuration = 2;
                normalUrgencyDuration = 5;
                criticalUrgencyDuration = 15;
                backgroundOpacity = "0.8";
              };
              osd = {
                backgroundOpacity = "0.8";
              };
              colorSchemes = {
                useWallpaperColors = false;
                predefinedScheme = "Catppuccin";
                darkMode = true;
              };
            };
          };
        };
      };
  };
}
