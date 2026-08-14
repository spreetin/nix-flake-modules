{ inputs, ... }:
{
  flake.modules = {
    nixos.niri =
      { pkgs, ... }:
      {
        imports = [ inputs.niri.nixosModules.niri ];

        programs.niri = {
          enable = true;
          package = pkgs.niri;
        };

        # Brightness control: noctalia's backend shells out to brightnessctl.
        # Its udev rule chgrp's /sys/class/backlight/*/brightness to the video
        # group and adds g+w, so users in `video` can set brightness without root.
        services.udev.packages = [ pkgs.brightnessctl ];
        environment.systemPackages = [ pkgs.brightnessctl ];

        nixpkgs.overlays = [ inputs.niri.overlays.niri ];
        niri-flake.cache.enable = true;
      };
    homeManager.niri =
      {
        pkgs,
        lib,
        ...
      }:
      {
        #imports = [ inputs.niri.homeModules.niri ];

        home = {
          packages = [
            pkgs.fuzzel
            inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.xwayland-satellite-stable
          ];
        };

        programs = {
          niri = {
            settings = {
              spawn-at-startup = [
                {
                  command = [ "noctalia-shell" ];
                }
              ];
              xwayland-satellite = {
                enable = true;
                path = lib.getExe inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.xwayland-satellite-stable;
              };
              prefer-no-csd = true;
              screenshot-path = "~/Pictures/Screenshots/Screenshot %Y-%m-%d %H-%M-%S.png";
              input = {
                focus-follows-mouse = {
                  enable = true;
                  max-scroll-amount = "0%";
                };
                keyboard = {
                  numlock = true;
                  repeat-delay = 200;
                  repeat-rate = 40;
                  xkb = {
                    layout = "se,us";
                    options = "grp:alt_altgr_toggle,caps:escape";
                  };
                };
                touchpad = {
                  dwt = true;
                  natural-scroll = true;
                  scroll-method = "two-finger";
                  tap = true;
                };
              };
              cursor = {
                hide-after-inactive-ms = 1000;
                hide-when-typing = true;
              };
              layout = {
                border = {
                  enable = false;
                };
                gaps = 3;
                focus-ring = {
                  enable = true;
                  width = 3;
                  active = {
                    color = "#89b4fb";
                  };
                };
                preset-column-widths = [
                  { fixed = 955; }
                  { proportion = 1. / 3.; }
                  { proportion = 1. / 2.; }
                  { proportion = 2. / 3.; }
                ];
                preset-window-heights = [
                  { proportion = 1. / 2.; }
                  { proportion = 1.; }
                ];
                default-column-width = {
                  proportion = 1. / 2.;
                };
              };
              hotkey-overlay = {
                skip-at-startup = true;
              };
              window-rules = [
                {
                  geometry-corner-radius = {
                    top-left = 4.;
                    top-right = 4.;
                    bottom-left = 4.;
                    bottom-right = 4.;
                  };
                  clip-to-geometry = true;
                }
                {
                  # Terminal (width equals size needed to max line width i neovim)
                  matches = [ { app-id = "kitty"; } ];
                  default-column-width = {
                    fixed = 955;
                  };
                }
                {
                  # MediathekView dialog
                  matches = [ { title = "Film speichern"; } ];
                  open-floating = true;
                }
                {
                  matches = [
                    {
                      app-id = "kitty";
                      title = "INSERT$";
                    }
                  ];
                  focus-ring.active.color = "#a6e3a2";
                }
                {
                  matches = [
                    {
                      app-id = "kitty";
                      title = "VISUAL$";
                    }
                    {
                      app-id = "kitty";
                      title = "V-LINE$";
                    }
                    {
                      app-id = "kitty";
                      title = "V-BLOCK$";
                    }
                  ];
                  focus-ring.active.color = "#cba6f8";
                }
                {
                  matches = [
                    {
                      app-id = "kitty";
                      title = "COMMAND$";
                    }
                  ];
                  focus-ring.active.color = "#fab388";
                }
                {
                  matches = [
                    {
                      app-id = "kitty";
                      title = "REPLACE$";
                    }
                  ];
                  focus-ring.active.color = "#f38ba9";
                }
              ];
            };
          };
        };
      };
  };
}
