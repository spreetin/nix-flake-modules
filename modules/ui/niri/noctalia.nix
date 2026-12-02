{ inputs, ... }:
{
  flake.modules = {
    homeManager.niri =
      { pkgs, ... }:
      {
        imports = [
          inputs.noctalia.homeModules.default
        ];

        home.packages = with pkgs; [
          kdePackages.qttools
          kdePackages.kdeconnect-kde
        ];

        # Noctalia v5. The v4 config this replaces lived under
        # `programs.noctalia-shell` and was a JSON settings tree with
        # `settingsVersion = 42`; v5 renamed the module to `programs.noctalia`
        # and switched to a TOML schema, so nearly every key moved. Settings the
        # old config set that v5 has no equivalent for are called out inline
        # rather than silently dropped.
        programs.noctalia = {
          enable = true;

          # Plugin manifests declare `dependencies` as metadata only -- nothing
          # installs them -- and the tailscale plugin shells out to all three.
          # extraPackages wraps the package's PATH without rebuilding it, and
          # covers the systemd/desktop-launcher cases too.
          extraPackages = with pkgs; [
            tailscale
            jq
            xdg-utils
          ];

          settings = {
            accessibility = {
              # v4 ui.fontDefaultScale. ui.fontFixedScale has no v5 equivalent;
              # there is one font scale now, plus a per-bar font_scale.
              font_scale = 1.1;
            };

            shell = {
              font_family = "Fira Sans"; # v4 ui.fontDefault
              clipboard_enabled = true; # v4 appLauncher.enableClipboardHistory

              # v4 general.enableShadows = false. v5 has no global switch: the
              # shadow is a shared [shell.shadow] definition that each surface
              # opts into, so it has to be turned off per surface (see
              # bar.main.shadow and dock.shadow below).
              panel.shadow = false;
            };

            # v4 colorSchemes: useWallpaperColors = false -> source = "builtin",
            # predefinedScheme -> builtin, darkMode -> mode.
            theme = {
              mode = "dark";
              source = "builtin";
              builtin = "Catppuccin";
            };

            wallpaper = {
              enabled = true;
              directory = "/home/david/dotfiles/assets/wallpaper/";
              # v4 set fillColor and solidColor to the same value; v5 has one
              # fill_color. v4's overviewEnabled has no v5 equivalent.
              fill_color = "#1e1e2e";
            };

            # v4 location.name. firstDayOfWeek has no v5 equivalent.
            location.address = "Örebro";

            notification = {
              # v4's lowUrgencyDuration / normalUrgencyDuration /
              # criticalUrgencyDuration are gone: v5 honours each
              # notification's own timeout and exposes no per-urgency override.
              background_opacity = 0.8;
            };

            osd.background_opacity = 0.8;

            dock.enabled = false; # v4 dock.animationSpeed -> [shell.animation].speed

            control_center = {
              calendar.show_week_numbers = true; # v4 location.showWeekNumberInCalendar

              # v4 had four left + four right shortcuts; v5 has a single list
              # and shows at most six. NoctaliaPerformance and PowerProfile both
              # map onto power_profile, which brings it to seven, so NightLight
              # is the one left out -- it is still a bar widget and an IPC
              # command (`noctalia msg nightlight-toggle`) if it is wanted back.
              shortcuts = [
                { type = "wifi"; } # v4 Network
                { type = "bluetooth"; }
                { type = "wallpaper"; } # v4 WallpaperSelector
                { type = "power_profile"; } # v4 NoctaliaPerformance + PowerProfile
                { type = "notification"; } # v4 Notifications (DND)
                { type = "caffeine"; } # v4 KeepAwake
              ];
            };

            bar.main = {
              background_opacity = 0.75;
              # v4 useSeparateOpacity + capsuleOpacity: widgets drawn as
              # full-opacity capsules over a translucent bar.
              capsule = true;
              capsule_opacity = 1.0;
              shadow = false; # v4 general.enableShadows
              # v4's bar.outerCorners = false has no direct v5 key; the bar's
              # rounding is one `radius` (default 12). Set radius = 0 here for
              # square ends if the rounded corners read wrong.

              # v4 bar.widgets.left/center/right. Entries are widget names: a
              # name that matches a built-in type configures that type directly,
              # anything else needs a [widget.<name>] table naming its `type`.
              start = [
                "launcher"
                "cpu"
                "memory"
                "active_window"
                "privacy"
              ];
              center = [
                "keyboard_layout"
                "workspaces"
                "clock"
                "media"
                "netwatch"
              ];
              end = [
                "tray"
                "notifications"
                "network"
                "tailscale"
                "battery"
                "volume"
                "brightness"
                "control-center"
              ];
            };

            widget = {
              # v4's single SystemMonitor widget is now one widget per stat, so
              # the pair it used to render expands into two instances.
              cpu = {
                type = "sysmon";
                stat = "cpu_usage";
              };
              memory = {
                type = "sysmon";
                stat = "ram_pct";
              };

              active_window.max_length = 500; # v4 maxWidth

              # v4 displayMode = "forceOpen" + showIcon = true: label always
              # shown rather than revealed on hover, which is `peek = false`.
              keyboard_layout = {
                show_label = true;
                show_glyph = true;
                peek = false;
              };

              # v4 formatHorizontal = "yyyy-MM-dd HH:mm" in Qt's format;
              # v5 formats with strftime.
              clock.format = "{:%Y-%m-%d %H:%M}";

              media.max_length = 350; # v4 maxWidth

              # Replaces the v4 network-manager-vpn plugin, now built in.
              # "both" keeps a distinct VPN glyph beside the network one, which
              # is what the separate plugin widget used to provide.
              network = {
                vpn_status = "both";
                show_vpn_label = false;
              };

              # Replaces the v4 plugin:tailscale widget. showPeerCount became
              # the widget-level show_counts; showIpAddress, terminalCommand and
              # defaultPeerAction have no equivalents -- peer actions live in the
              # plugin's panel, and it has its own ssh_user/admin_url settings.
              tailscale = {
                type = "davemhammer/tailscale:status";
                show_counts = true;
              };

              # Replaces the v4 CustomButton that streamed netwatch-bar.sh.
              # show_glyph = false matches the old showIcon = false: the widget
              # is text-only, and hides itself entirely while the network is up.
              netwatch = {
                type = "spreetin/netwatch:status";
                show_glyph = false;
              };
            };

            plugins = {
              enabled = [
                "davemhammer/tailscale"
                "spreetin/netwatch"
              ];

              # Declaring any source replaces the defaults, so the two built-in
              # git sources have to be listed to keep them (and the plugin store
              # that browses them). They are fetched and updated by Noctalia at
              # runtime, so tailscale's version is not pinned by flake.lock --
              # pinning it would mean vendoring community-plugins, which is
              # ~120 MB of repo for one plugin.
              auto_update = "all";
              source = [
                {
                  name = "official";
                  kind = "git";
                  location = "https://github.com/noctalia-dev/official-plugins";
                  enabled = true;
                }
                {
                  name = "community";
                  kind = "git";
                  location = "https://github.com/noctalia-dev/community-plugins";
                  enabled = true;
                }
                {
                  # Ours, so it is Nix-managed instead: a `path` source is read
                  # read-only and never updated, and is scanned for
                  # subdirectories holding a plugin.toml -- hence the extra
                  # netwatch/ level inside.
                  name = "local";
                  kind = "path";
                  location = "${./netwatch-plugin}";
                  enabled = true;
                }
              ];
            };
          };
        };
      };
  };
}
