{
  flake.modules.homeManager.niri =
    {
      lib,
      pkgs,
      ...
    }:
    let
      # v5 replaced `noctalia-shell ipc call <target> <verb>` with a flat
      # `noctalia msg <command>` vocabulary, so both the binary and every verb
      # below changed name.
      noctalia =
        cmd:
        [
          "noctalia"
          "msg"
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
      wayland.windowManager.niri.settings.binds = {
        # Noctalia binds
        "Mod+Space".spawn = noctalia "panel-toggle launcher";
        "Mod+U".spawn = noctalia "panel-toggle control-center";
        "Mod+Ctrl+V".spawn = noctalia "panel-toggle clipboard";
        "Mod+Shift+E".spawn = noctalia "panel-toggle session";
        "XF86AudioRaiseVolume".spawn = noctalia "volume-up";
        "XF86AudioLowerVolume".spawn = noctalia "volume-down";
        "XF86AudioMute".spawn = noctalia "volume-mute";
        "XF86AudioPlay".spawn = noctalia "media toggle";
        "XF86AudioNext".spawn = noctalia "media next";
        "XF86AudioPrev".spawn = noctalia "media previous";
        "XF86MonBrightnessUp".spawn = noctalia "brightness-up";
        "XF86MonBrightnessDown".spawn = noctalia "brightness-down";

        # The rest
        "Mod+Shift+Less".show-hotkey-overlay = { };
        "Mod+W" = {
          _props.hotkey-overlay-title = "Open Web Browser";
          spawn = [ "librewolf" ];
        };
        "Mod+Shift+S" = {
          _props.hotkey-overlay-title = "Open Steam under gamescope";
          spawn = [
            "gamescope"
            "-W"
            "3440"
            "-H"
            "1440"
            "-w"
            "3440"
            "-h"
            "1440"
            "-f"
            "--"
            "steam"
          ];
        };
        "Mod+O" = {
          _props.repeat = false;
          toggle-overview = { };
        };
        "Mod+C" = {
          _props.repeat = false;
          close-window = { };
        };
        "Mod+Return" = {
          _props.hotkey-overlay-title = "Open a terminal: kitty";
          spawn = [ "kitty" ];
        };
        "Menu".spawn = [ "kitty" ];
        "Mod+Ctrl+Return" = {
          _props.hotkey-overlay-title = "Restore tmux sessions from ${tmuxRestoreHost} (one kitty window each)";
          spawn = [ (lib.getExe tmuxRestore) ];
        };
        "Mod+E" = {
          _props.hotkey-overlay-title = "Open Thunar";
          spawn = [ "thunar" ];
        };
        "Mod+Shift+K" = {
          _props.hotkey-overlay-title = "Free the webcam (USB reset — kick current user)";
          spawn = [ "free-camera" ];
        };
        "Mod+Left".focus-column-left = { };
        "Mod+Down".focus-window-or-workspace-down = { };
        "Mod+Up".focus-window-or-workspace-up = { };
        "Mod+Right".focus-column-right = { };
        "Mod+H".focus-column-left = { };
        "Mod+L".focus-column-right = { };
        "Mod+J".focus-window-or-workspace-down = { };
        "Mod+K".focus-window-or-workspace-up = { };
        "Mod+Ctrl+Left".move-column-left = { };
        "Mod+Ctrl+Down".move-window-down = { };
        "Mod+Ctrl+Up".move-window-up = { };
        "Mod+Ctrl+Right".move-column-right = { };
        "Mod+Ctrl+H".move-column-left = { };
        "Mod+Ctrl+L".move-column-right = { };
        "Mod+Ctrl+J".move-window-down-or-to-workspace-down = { };
        "Mod+Ctrl+K".move-window-up-or-to-workspace-up = { };
        "Mod+Home".focus-column-first = { };
        "Mod+End".focus-column-last = { };
        "Mod+Ctrl+Home".move-column-to-first = { };
        "Mod+Ctrl+End".move-column-to-last = { };
        "Mod+Page_Down".focus-workspace-down = { };
        "Mod+Page_Up".focus-workspace-up = { };
        "Mod+Ctrl+Page_Down".move-column-to-workspace-down = { };
        "Mod+Ctrl+Page_Up".move-column-to-workspace-up = { };
        "Mod+Ctrl+U".move-column-to-workspace-down = { };
        "Mod+Ctrl+I".move-column-to-workspace-up = { };
        "Mod+Shift+Page_Down".move-workspace-down = { };
        "Mod+Shift+Page_Up".move-workspace-up = { };
        "Mod+Shift+U".move-workspace-down = { };
        "Mod+Shift+I".move-workspace-up = { };
        "Mod+WheelScrollDown" = {
          _props.cooldown-ms = 150;
          focus-workspace-down = { };
        };
        "Mod+WheelScrollUp" = {
          _props.cooldown-ms = 150;
          focus-workspace-up = { };
        };
        "Mod+Ctrl+WheelScrollDown" = {
          _props.cooldown-ms = 150;
          move-column-to-workspace-down = { };
        };
        "Mod+Ctrl+WheelScrollUp" = {
          _props.cooldown-ms = 150;
          move-column-to-workspace-up = { };
        };
        "Mod+WheelScrollRight".focus-column-right = { };
        "Mod+WheelScrollLeft".focus-column-left = { };
        "Mod+Ctrl+WheelScrollRight".move-column-right = { };
        "Mod+Ctrl+WheelScrollLeft".move-column-left = { };
        "Mod+Shift+WheelScrollDown".focus-column-right = { };
        "Mod+Shift+WheelScrollUp".focus-column-left = { };
        "Mod+Ctrl+Shift+WheelScrollDown".move-column-right = { };
        "Mod+Ctrl+Shift+WheelScrollUp".move-column-left = { };
        "Mod+1".focus-workspace = 1;
        "Mod+2".focus-workspace = 2;
        "Mod+3".focus-workspace = 3;
        "Mod+4".focus-workspace = 4;
        "Mod+5".focus-workspace = 5;
        "Mod+6".focus-workspace = 6;
        "Mod+7".focus-workspace = 7;
        "Mod+8".focus-workspace = 8;
        "Mod+9".focus-workspace = 9;
        "Mod+Ctrl+1".move-window-to-workspace = 1;
        "Mod+Ctrl+2".move-window-to-workspace = 2;
        "Mod+Ctrl+3".move-window-to-workspace = 3;
        "Mod+Ctrl+4".move-window-to-workspace = 4;
        "Mod+Ctrl+5".move-window-to-workspace = 5;
        "Mod+Ctrl+6".move-window-to-workspace = 6;
        "Mod+Ctrl+7".move-window-to-workspace = 7;
        "Mod+Ctrl+8".move-window-to-workspace = 8;
        "Mod+Ctrl+9".move-window-to-workspace = 9;
        "Mod+Comma" = lib.mkForce { consume-or-expel-window-left = { }; };
        "Mod+Period".consume-or-expel-window-right = { };
        "Mod+R".switch-preset-column-width = { };
        "Mod+Shift+R".switch-preset-window-height = { };
        "Mod+Ctrl+R".reset-window-height = { };
        "Mod+F".maximize-column = { };
        "Mod+Shift+F".fullscreen-window = { };
        "Mod+Ctrl+F".expand-column-to-available-width = { };
        "Mod+Shift+C".center-column = { };
        "Mod+Ctrl+C".center-visible-columns = { };
        # Resize on layout-stable keys (arrows emit the same keysym on se & us,
        # unlike +/- which sit on different physical keys per layout).
        "Mod+Shift+Left".set-column-width = "-10%";
        "Mod+Shift+Right".set-column-width = "+10%";
        "Mod+Shift+Down".set-window-height = "-10%";
        "Mod+Shift+Up".set-window-height = "+10%";
        "Mod+Alt+F".toggle-window-floating = { };
        "Mod+Shift+V".switch-focus-between-floating-and-tiling = { };
        "Mod+Shift+W".toggle-column-tabbed-display = { };
        "Print".screenshot = { };
        "Ctrl+Print".screenshot-screen = { };
        "Alt+Print".screenshot-window = { };
        "Mod+Escape" = {
          _props.allow-inhibiting = false;
          toggle-keyboard-shortcuts-inhibit = { };
        };
        "Ctrl+Alt+Delete".quit = { };
        "Mod+Shift+P".power-off-monitors = { };
        "Mod+T" = {
          _props.hotkey-overlay-title = "Toggle Settings";
          spawn = [
            "dms"
            "ipc"
            "settings"
            "toggle"
          ];
        };
      };
    };
}
