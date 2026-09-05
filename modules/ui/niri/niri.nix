{
  flake.modules = {
    nixos.niri =
      { pkgs, ... }:
      {
        programs.niri.enable = true;

        # Brightness control: noctalia's backend shells out to brightnessctl.
        # Its udev rule chgrp's /sys/class/backlight/*/brightness to the video
        # group and adds g+w, so users in `video` can set brightness without root.
        services.udev.packages = [ pkgs.brightnessctl ];
        environment.systemPackages = [ pkgs.brightnessctl ];
      };
    homeManager.niri =
      {
        pkgs,
        lib,
        ...
      }:
      {
        home.packages = [ pkgs.fuzzel ];

        wayland.windowManager.niri = {
          enable = true;
          # Session units and portals come from the NixOS module.
          systemd.enable = false;
          portalPackage = null;

          settings = {
            prefer-no-csd = { };
            screenshot-path = "~/Pictures/Screenshots/Screenshot %Y-%m-%d %H-%M-%S.png";
            spawn-at-startup = [ "noctalia-shell" ];
            xwayland-satellite.path = lib.getExe pkgs.xwayland-satellite;
            hotkey-overlay.skip-at-startup = { };
            input = {
              focus-follows-mouse._props.max-scroll-amount = "0%";
              keyboard = {
                numlock = { };
                repeat-delay = 200;
                repeat-rate = 40;
                xkb = {
                  layout = "se,us";
                  options = "grp:alt_altgr_toggle,caps:escape";
                };
              };
              touchpad = {
                dwt = { };
                natural-scroll = { };
                scroll-method = "two-finger";
                tap = { };
              };
            };
            cursor = {
              hide-after-inactive-ms = 1000;
              hide-when-typing = { };
            };
            layout = {
              border.off = { };
              gaps = 3;
              focus-ring = {
                width = 3;
                active-color = "#89b4fb";
              };
              preset-column-widths._children = [
                { fixed = 955; }
                { proportion = 1. / 3.; }
                { proportion = 1. / 2.; }
                { proportion = 2. / 3.; }
              ];
              preset-window-heights._children = [
                { proportion = 1. / 2.; }
                { proportion = 1.; }
              ];
              default-column-width.proportion = 1. / 2.;
            };
            _children = [
              {
                window-rule = {
                  geometry-corner-radius = 4.;
                  clip-to-geometry = true;
                };
              }
              {
                # Terminal (width equals size needed to max line width i neovim)
                window-rule = {
                  match._props.app-id = "kitty";
                  default-column-width.fixed = 955;
                };
              }
              {
                # MediathekView dialog
                window-rule = {
                  match._props.title = "Film speichern";
                  open-floating = true;
                };
              }
              {
                window-rule = {
                  match._props = {
                    app-id = "kitty";
                    title = "INSERT$";
                  };
                  focus-ring.active-color = "#a6e3a2";
                };
              }
              {
                window-rule._children = [
                  {
                    match._props = {
                      app-id = "kitty";
                      title = "VISUAL$";
                    };
                  }
                  {
                    match._props = {
                      app-id = "kitty";
                      title = "V-LINE$";
                    };
                  }
                  {
                    match._props = {
                      app-id = "kitty";
                      title = "V-BLOCK$";
                    };
                  }
                  { focus-ring.active-color = "#cba6f8"; }
                ];
              }
              {
                window-rule = {
                  match._props = {
                    app-id = "kitty";
                    title = "COMMAND$";
                  };
                  focus-ring.active-color = "#fab388";
                };
              }
              {
                window-rule = {
                  match._props = {
                    app-id = "kitty";
                    title = "REPLACE$";
                  };
                  focus-ring.active-color = "#f38ba9";
                };
              }
            ];
          };
        };
      };
  };
}
