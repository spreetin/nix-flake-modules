{ inputs, ... }:
{
  # Home-manager module for herdr (https://herdr.dev).
  #
  # Installs the herdr CLI/TUI from its own flake and runs a small user service
  # that labels each agent in the sidebar with its worktree / branch / repo name
  # instead of the bare CWD. herdr has no built-in worktree/branch naming, but it
  # exposes everything we need over its socket API: `herdr agent list` reports
  # each pane's `foreground_cwd` (which reflects Claude-internal worktrees under
  # .claude/worktrees/, so two agents sharing a launch directory stay distinct),
  # and `herdr pane report-metadata --display-agent` sets the visible label
  # (display-only, so it never interferes with herdr's own state/session tracking
  # or a manual `herdr agent rename`).
  flake.modules.homeManager.herdr =
    { pkgs, ... }:
    let
      herdr = inputs.herdr.packages.x86_64-linux.herdr;

      autolabel = pkgs.writeShellApplication {
        name = "herdr-autolabel";
        runtimeInputs = [
          herdr
          pkgs.git
          pkgs.jq
          pkgs.coreutils
        ];
        text = ''
          # Source tag this watcher owns for its report-metadata writes.
          source_tag="user:branch-label"
          interval="''${HERDR_AUTOLABEL_INTERVAL:-3}"

          # Derive a sidebar label from an agent's working directory.
          label_for() {
            dir="$1"
            case "$dir" in
              # Claude-internal worktree: take the worktree name, e.g.
              # /repo/.claude/worktrees/fix-mfa[/sub/dir] -> fix-mfa
              */.claude/worktrees/*)
                rest="''${dir#*/.claude/worktrees/}"
                printf '%s\n' "''${rest%%/*}"
                return
                ;;
            esac
            # Otherwise prefer a non-default branch name...
            branch="$(git -C "$dir" branch --show-current 2>/dev/null || true)"
            if [ -n "$branch" ] && [ "$branch" != "main" ] && [ "$branch" != "master" ]; then
              printf '%s\n' "$branch"
              return
            fi
            # ...else fall back to the repository (or plain) directory name.
            top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || true)"
            if [ -n "$top" ]; then
              basename "$top"
            else
              basename "$dir"
            fi
          }

          # One labelling pass. Run under `|| true` so errexit is suspended and a
          # transient failure (e.g. herdr server not running) never kills the loop.
          relabel() {
            agents="$(herdr agent list 2>/dev/null)" || return 0
            printf '%s' "$agents" \
              | jq -r '.result.agents[]? | [.pane_id, (.display_agent // ""), (.foreground_cwd // .cwd // "")] | @tsv' \
              | while IFS="$(printf '\t')" read -r pane current dir; do
                  [ -n "$pane" ] || continue
                  [ -n "$dir" ] || continue
                  want="$(label_for "$dir")"
                  [ -n "$want" ] || continue
                  if [ "$current" != "$want" ]; then
                    herdr pane report-metadata "$pane" \
                      --source "$source_tag" --display-agent "$want" >/dev/null 2>&1 || true
                  fi
                done || true
          }

          while :; do
            relabel || true
            sleep "$interval"
          done
        '';
      };
    in
    {
      home.packages = [ herdr ];

      systemd.user.services.herdr-autolabel = {
        Unit = {
          Description = "Label herdr agents by worktree/branch/repo name";
          Documentation = "https://herdr.dev/docs/agents/";
        };
        Service = {
          ExecStart = "${autolabel}/bin/herdr-autolabel";
          Restart = "always";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };
    };
}
