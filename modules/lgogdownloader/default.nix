# Nightly GOG.com library sync via lgogdownloader.
#
# One-time bootstrap (needed because reCAPTCHA needs a human): establish the
# token once, e.g.
#   sudo -u lgogdownloader env HOME=/var/lib/lgogdownloader \
#     XDG_CONFIG_HOME=/var/lib/lgogdownloader lgogdownloader --login
# or copy an existing ~/.config/lgogdownloader into <stateDir>/lgogdownloader,
# or set user + stateDir to reuse an existing account's token directly.
{
  flake.modules.nixos.lgogdownloader =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.services.lgogdownloader;

      commonArgs = [
        "--no-color"
        "--no-unicode"
        "--platform"
        cfg.platform
        "--language"
        cfg.language
        "--progress-interval"
        (toString cfg.progressIntervalMs)
      ]
      ++ cfg.extraArgs
      ++ [
        "--directory"
        (toString cfg.directory)
      ];

      checkOrphansArgs = [
        (
          if cfg.checkOrphansFilter != null then
            "--check-orphans=${cfg.checkOrphansFilter}"
          else
            "--check-orphans"
        )
      ]
      ++ lib.optional cfg.deleteOrphans "--delete-orphans";

      passes =
        lib.optional cfg.updateCache [ "--update-cache" ]
        ++ lib.optional cfg.download [ "--download" ]
        ++ lib.optional cfg.repair [ "--repair" ]
        ++ lib.optional cfg.checkOrphans checkOrphansArgs;

      passLines = lib.concatMapStringsSep "\n" (p: "run ${lib.escapeShellArgs p}") passes;

      runScript = ''
        set -o pipefail

        # One lgogdownloader invocation per operation, shared args appended. The
        # progress bar is redrawn with carriage returns; sent straight to the
        # journal each redraw logs as an opaque "[NNB blob data]" line, so collapse
        # each CR-updated line to its final state and drop the blanks. Any pass
        # failing aborts the whole run, so the destructive orphan pass never runs
        # after a failed or partial download.
        run() {
          echo "lgogdownloader: === lgogdownloader $* ==="
          if ! lgogdownloader "$@" ${lib.escapeShellArgs commonArgs} 2>&1 | sed -u 's/.*\r//; /^$/d'; then
            echo "ERROR: 'lgogdownloader $*' failed; aborting remaining passes so orphan" >&2
            echo "deletion never runs after an incomplete download." >&2
            exit 1
          fi
        }

        if lgogdownloader --check-login-status; then
          echo "lgogdownloader: existing GOG session valid (token refreshed)."
        else
          echo "lgogdownloader: no valid session; attempting credential login..."
          if [[ -r ${lib.escapeShellArg (toString cfg.passwordFile)} ]]; then
            password="$(< ${lib.escapeShellArg (toString cfg.passwordFile)})"
            if printf '%s\n%s\n' ${lib.escapeShellArg cfg.username} "$password" | lgogdownloader --login; then
              unset password
            else
              unset password
              echo "ERROR: automatic login failed - GOG most likely required a reCAPTCHA," >&2
              echo "which cannot be solved headlessly. Bootstrap the token manually as user" >&2
              echo "'${cfg.user}' (see the module header), then let the timer retry." >&2
              exit 1
            fi
            if ! lgogdownloader --check-login-status; then
              echo "ERROR: still not logged in after the credential login attempt." >&2
              exit 1
            fi
          else
            echo "ERROR: not logged in and password file is unreadable; bootstrap manually." >&2
            exit 1
          fi
        fi

        ${passLines}
      '';
    in
    {
      options.services.lgogdownloader = {
        enable = lib.mkEnableOption "nightly GOG.com library sync via lgogdownloader";

        package = lib.mkOption {
          type = lib.types.package;
          default = pkgs.lgogdownloader;
          defaultText = lib.literalExpression "pkgs.lgogdownloader";
          description = "The lgogdownloader package to run.";
        };

        username = lib.mkOption {
          type = lib.types.str;
          example = "me@example.com";
          description = "GOG.com username/email. Non-secret; used only for the fallback credential login.";
        };

        passwordFile = lib.mkOption {
          type = lib.types.str;
          example = lib.literalExpression ''config.sops.secrets."gog-password".path'';
          description = ''
            Path to a file containing the GOG.com password. Read at runtime and
            piped to `lgogdownloader --login` on stdin; never read at eval time,
            so it does not enter the Nix store. Point it at a sops secret path.

            Typed as a string (a runtime path), not a Nix `path`, so a path
            literal cannot silently copy the secret into the Nix store.
          '';
        };

        directory = lib.mkOption {
          type = lib.types.path;
          example = "/srv/gog";
          description = ''
            Directory to sync the library into (passed to --directory). Assumed
            to already exist; the module does not create it or change ownership.
          '';
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "lgogdownloader";
          description = ''
            User the sync runs as. Defaults to a dedicated system user created by
            this module. Set to an existing account (with createUser = false) to
            reuse that account's existing token and library.
          '';
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = cfg.user;
          defaultText = lib.literalExpression "config.services.lgogdownloader.user";
          description = "Group the sync runs as.";
        };

        createUser = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Whether to create `user`/`group` as a system user/group. Set false
            when pointing `user` at an existing account.
          '';
        };

        stateDir = lib.mkOption {
          type = lib.types.path;
          default = "/var/lib/lgogdownloader";
          description = ''
            Directory holding the OAuth token, cookies, and game-details cache.
            Exported as HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME, so
            lgogdownloader stores its state under <stateDir>/lgogdownloader. When
            under /var/lib, systemd creates and owns it via StateDirectory; point
            it at an existing account's ~/.config to reuse an existing token.
          '';
        };

        schedule = lib.mkOption {
          type = lib.types.str;
          default = "*-*-* 03:00:00";
          description = "systemd OnCalendar expression for the nightly run.";
        };

        persistent = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Timer Persistent — run a missed nightly sync at next boot.";
        };

        randomizedDelaySec = lib.mkOption {
          type = lib.types.str;
          default = "15min";
          description = "Timer RandomizedDelaySec — jitter added to the scheduled time.";
        };

        timeoutStartSec = lib.mkOption {
          type = lib.types.str;
          default = "infinity";
          description = "Service TimeoutStartSec. A full sync can take hours; default is unbounded.";
        };

        download = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include --download in the sync call.";
        };

        repair = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include --repair in the sync call.";
        };

        checkOrphans = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include --check-orphans in the sync call.";
        };

        checkOrphansFilter = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = "\\.(zip|exe|bin)$";
          description = "Optional regex argument to --check-orphans. Requires checkOrphans.";
        };

        deleteOrphans = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include --delete-orphans (only acts during --check-orphans).";
        };

        updateCache = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Include --update-cache in the sync call.";
        };

        progressIntervalMs = lib.mkOption {
          type = lib.types.ints.between 1 10000;
          default = 10000;
          description = ''
            lgogdownloader --progress-interval, in milliseconds (1–10000).
            Defaults to the 10s maximum: the progress bar is collapsed out of the
            journal anyway (see the service script), so redrawing it slowly just
            avoids wasted work — it does not affect what is logged.
          '';
        };

        platform = lib.mkOption {
          type = lib.types.str;
          default = "w+l";
          example = "w+l+m";
          description = ''
            lgogdownloader --platform value (e.g. "w+l", "w+l+m", "all"). Scopes
            BOTH downloads and the orphan check. Set it to match the platforms you
            keep locally: files for platforms outside this value are treated as
            orphans and, with deleteOrphans, DELETED.
          '';
        };

        language = lib.mkOption {
          type = lib.types.str;
          default = "en";
          example = "en+de+fr";
          description = ''
            lgogdownloader --language value (e.g. "en", "en+de", "all"). Scopes
            BOTH downloads and the orphan check, exactly like `platform`. Set it to
            match the languages you keep locally, or the orphan pass will treat
            out-of-scope language files as orphans and, with deleteOrphans, DELETE
            them.
          '';
        };

        extraArgs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [
            "--platform"
            "l"
          ];
          description = "Extra arguments appended to the lgogdownloader call before --directory.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = cfg.deleteOrphans -> cfg.checkOrphans;
            message = "services.lgogdownloader: deleteOrphans requires checkOrphans (lgogdownloader only deletes orphans during an orphan check).";
          }
          {
            assertion = cfg.checkOrphansFilter != null -> cfg.checkOrphans;
            message = "services.lgogdownloader: checkOrphansFilter requires checkOrphans (the filter is only applied while --check-orphans runs).";
          }
        ];

        users.users = lib.mkIf cfg.createUser {
          ${cfg.user} = {
            isSystemUser = true;
            inherit (cfg) group;
            home = toString cfg.stateDir;
            createHome = false;
            description = "GOG.com library sync (lgogdownloader)";
          };
        };
        users.groups = lib.mkIf cfg.createUser {
          ${cfg.group} = { };
        };

        systemd.services.lgogdownloader = {
          description = "GOG.com library sync (lgogdownloader)";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          path = [
            cfg.package
            pkgs.gnused
          ];
          environment = {
            HOME = toString cfg.stateDir;
            XDG_CONFIG_HOME = toString cfg.stateDir;
            XDG_CACHE_HOME = toString cfg.stateDir;
          };
          script = runScript;
          preStart = ''
            if [ ! -d ${lib.escapeShellArg (toString cfg.directory)} ]; then
              echo "lgogdownloader: sync directory ${toString cfg.directory} does not exist." >&2
              echo "Create it (this module does not manage it) and re-run." >&2
              exit 1
            fi
          '';
          serviceConfig = {
            Type = "oneshot";
            User = cfg.user;
            Group = cfg.group;
            TimeoutStartSec = cfg.timeoutStartSec;
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectSystem = "strict";
            ReadWritePaths = [
              "-${toString cfg.directory}"
              (toString cfg.stateDir)
            ];
          }
          // lib.optionalAttrs (lib.hasPrefix "/var/lib/" (toString cfg.stateDir)) {
            StateDirectory = lib.removePrefix "/var/lib/" (toString cfg.stateDir);
          };
        };

        systemd.timers.lgogdownloader = {
          description = "Nightly GOG.com library sync (lgogdownloader)";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = cfg.schedule;
            Persistent = cfg.persistent;
            RandomizedDelaySec = cfg.randomizedDelaySec;
          };
        };
      };
    };
}
