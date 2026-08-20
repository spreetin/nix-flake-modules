{
  flake.modules.homeManager.niri =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    let
      noctalia =
        cmd:
        [
          "noctalia-shell"
          "ipc"
          "call"
        ]
        ++ (pkgs.lib.splitString " " cmd);

      # Restore a remote working state after a network drop: query the remote
      # tmux sessions over a single background ssh, then open one kitty window
      # per session, each ssh'd in and attached to that session.
      tmuxRestoreHost = "10.2.1.71";
      tmuxRestore = pkgs.writeShellApplication {
        name = "niri-tmux-restore";
        runtimeInputs = with pkgs; [
          openssh
          kitty
          libnotify
        ];
        text = ''
          host="${tmuxRestoreHost}"

          # Background, non-interactive ssh to read the session list.
          # `tmux ls` is list-sessions; -F prints just the session name per line.
          # The remote command MUST be passed as a single quoted string: if ssh
          # re-joins separate args, the remote shell (zsh, non-interactive) reads
          # the leading '#' of '#{session_name}' as a comment and drops it, so
          # `tmux ls -F` fails and we'd report a bogus "no sessions".
          sessions=$(ssh -o ConnectTimeout=5 "$host" "tmux ls -F '#{session_name}'" 2>/dev/null) || true

          if [ -z "$sessions" ]; then
            notify-send "tmux restore" "No tmux sessions on $host (or host unreachable)" || true
            exit 0
          fi

          # One kitty window per session. `ssh -t` forces a TTY so `tmux a`
          # can take over the terminal.
          while IFS= read -r session; do
            [ -n "$session" ] || continue
            kitty ssh -t "$host" tmux a -t "$session" &
          done <<< "$sessions"
        '';
      };
    in
    {
      programs.niri.settings.binds = with config.lib.niri.actions; {
        # Noctalia binds
        "Mod+Space".action = spawn (noctalia "launcher toggle");
        "Mod+U".action = spawn (noctalia "controlCenter toggle");
        "Mod+Ctrl+V".action = spawn (noctalia "launcher clipboard");
        "Mod+Shift+E".action = spawn (noctalia "sessionMenu toggle");
        "XF86AudioRaiseVolume".action = spawn (noctalia "volume increase");
        "XF86AudioLowerVolume".action = spawn (noctalia "volume decrease");
        "XF86AudioMute".action = spawn (noctalia "volume muteOutput");
        "XF86AudioPlay".action = spawn (noctalia "media playPause");
        "XF86AudioNext".action = spawn (noctalia "media next");
        "XF86AudioPrev".action = spawn (noctalia "media prev");
        "XF86MonBrightnessUp".action = spawn (noctalia "brightness increase");
        "XF86MonBrightnessDown".action = spawn (noctalia "brightness decrease");

        # The rest
        "Mod+Shift+Less".action = show-hotkey-overlay;
        "Mod+W" = {
          action = spawn "librewolf";
          hotkey-overlay = {
            title = "Open Web Browser";
          };
        };
        "Mod+Shift+S" = {
          action = spawn "gamescope" "-W" "3440" "-H" "1440" "-w" "3440" "-h" "1440" "-f" "--" "steam";
          hotkey-overlay = {
            title = "Open Steam under gamescope";
          };
        };
        "Mod+O" = {
          action = toggle-overview;
          repeat = false;
        };
        "Mod+C" = {
          action = close-window;
          repeat = false;
        };
        "Mod+Return" = {
          action = spawn "kitty";
          hotkey-overlay = {
            title = "Open a terminal: kitty";
          };
        };
        "Menu" = {
          action = spawn "kitty";
        };
        "Mod+Ctrl+Return" = {
          action = spawn (lib.getExe tmuxRestore);
          hotkey-overlay = {
            title = "Restore tmux sessions from ${tmuxRestoreHost} (one kitty window each)";
          };
        };
        "Mod+E" = {
          action = spawn "thunar";
          hotkey-overlay = {
            title = "Open Thunar";
          };
        };
        "Mod+Shift+K" = {
          action = spawn "free-camera";
          hotkey-overlay = {
            title = "Free the webcam (USB reset — kick current user)";
          };
        };
        #"Mod+M".action = spawn-sh "killall .waybar-wrapped || waybar";
        "Mod+Left".action = focus-column-left;
        "Mod+Down".action = focus-window-or-workspace-down;
        "Mod+Up".action = focus-window-or-workspace-up;
        "Mod+Right".action = focus-column-right;
        "Mod+H".action = focus-column-left;
        "Mod+L".action = focus-column-right;
        "Mod+J".action = focus-window-or-workspace-down;
        "Mod+K".action = focus-window-or-workspace-up;
        "Mod+Ctrl+Left".action = move-column-left;
        "Mod+Ctrl+Down".action = move-window-down;
        "Mod+Ctrl+Up".action = move-window-up;
        "Mod+Ctrl+Right".action = move-column-right;
        "Mod+Ctrl+H".action = move-column-left;
        "Mod+Ctrl+L".action = move-column-right;
        "Mod+Ctrl+J".action = move-window-down-or-to-workspace-down;
        "Mod+Ctrl+K".action = move-window-up-or-to-workspace-up;
        "Mod+Home".action = focus-column-first;
        "Mod+End".action = focus-column-last;
        "Mod+Ctrl+Home".action = move-column-to-first;
        "Mod+Ctrl+End".action = move-column-to-last;
        "Mod+Page_Down".action = focus-workspace-down;
        "Mod+Page_Up".action = focus-workspace-up;
        #"Mod+U".action = focus-workspace-down;
        #"Mod+I".action = focus-workspace-up;
        "Mod+Ctrl+Page_Down".action = move-column-to-workspace-down;
        "Mod+Ctrl+Page_Up".action = move-column-to-workspace-up;
        "Mod+Ctrl+U".action = move-column-to-workspace-down;
        "Mod+Ctrl+I".action = move-column-to-workspace-up;
        "Mod+Shift+Page_Down".action = move-workspace-down;
        "Mod+Shift+Page_Up".action = move-workspace-up;
        "Mod+Shift+U".action = move-workspace-down;
        "Mod+Shift+I".action = move-workspace-up;
        "Mod+WheelScrollDown" = {
          action = focus-workspace-down;
          cooldown-ms = 150;
        };
        "Mod+WheelScrollUp" = {
          action = focus-workspace-up;
          cooldown-ms = 150;
        };
        "Mod+Ctrl+WheelScrollDown" = {
          action = move-column-to-workspace-down;
          cooldown-ms = 150;
        };
        "Mod+Ctrl+WheelScrollUp" = {
          action = move-column-to-workspace-up;
          cooldown-ms = 150;
        };
        "Mod+WheelScrollRight".action = focus-column-right;
        "Mod+WheelScrollLeft".action = focus-column-left;
        "Mod+Ctrl+WheelScrollRight".action = move-column-right;
        "Mod+Ctrl+WheelScrollLeft".action = move-column-left;
        "Mod+Shift+WheelScrollDown".action = focus-column-right;
        "Mod+Shift+WheelScrollUp".action = focus-column-left;
        "Mod+Ctrl+Shift+WheelScrollDown".action = move-column-right;
        "Mod+Ctrl+Shift+WheelScrollUp".action = move-column-left;
        "Mod+1".action = focus-workspace 1;
        "Mod+2".action = focus-workspace 2;
        "Mod+3".action = focus-workspace 3;
        "Mod+4".action = focus-workspace 4;
        "Mod+5".action = focus-workspace 5;
        "Mod+6".action = focus-workspace 6;
        "Mod+7".action = focus-workspace 7;
        "Mod+8".action = focus-workspace 8;
        "Mod+9".action = focus-workspace 9;
        "Mod+Ctrl+1".action.move-window-to-workspace = 1;
        "Mod+Ctrl+2".action.move-window-to-workspace = 2;
        "Mod+Ctrl+3".action.move-window-to-workspace = 3;
        "Mod+Ctrl+4".action.move-window-to-workspace = 4;
        "Mod+Ctrl+5".action.move-window-to-workspace = 5;
        "Mod+Ctrl+6".action.move-window-to-workspace = 6;
        "Mod+Ctrl+7".action.move-window-to-workspace = 7;
        "Mod+Ctrl+8".action.move-window-to-workspace = 8;
        "Mod+Ctrl+9".action.move-window-to-workspace = 9;
        "Mod+Comma" = lib.mkForce { action = consume-or-expel-window-left; };
        "Mod+Period".action = consume-or-expel-window-right;
        "Mod+R".action = switch-preset-column-width;
        "Mod+Shift+R".action = switch-preset-window-height;
        "Mod+Ctrl+R".action = reset-window-height;
        "Mod+F".action = maximize-column;
        "Mod+Shift+F".action = fullscreen-window;
        "Mod+Ctrl+F".action = expand-column-to-available-width;
        "Mod+Shift+C".action = center-column;
        "Mod+Ctrl+C".action = center-visible-columns;
        # Resize on layout-stable keys (arrows emit the same keysym on se & us,
        # unlike +/- which sit on different physical keys per layout).
        "Mod+Shift+Left".action = set-column-width "-10%";
        "Mod+Shift+Right".action = set-column-width "+10%";
        "Mod+Shift+Down".action = set-window-height "-10%";
        "Mod+Shift+Up".action = set-window-height "+10%";
        "Mod+Alt+F".action = toggle-window-floating;
        "Mod+Shift+V".action = switch-focus-between-floating-and-tiling;
        "Mod+Shift+W".action = toggle-column-tabbed-display;
        "Print".action.screenshot = [ ];
        "Ctrl+Print".action.screenshot-screen = [ ];
        "Alt+Print".action.screenshot-window = [ ];
        "Mod+Escape" = {
          action = toggle-keyboard-shortcuts-inhibit;
          allow-inhibiting = false;
        };
        #"Mod+Shift+E".action = quit;
        "Ctrl+Alt+Delete".action = quit;
        "Mod+Shift+P".action = power-off-monitors;
        "Mod+T" = {
          action = spawn "dms" "ipc" "settings" "toggle";
          hotkey-overlay.title = "Toggle Settings";
        };
      };
    };
}
