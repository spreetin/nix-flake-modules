{
  flake.modules.nixos.githubkeys =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = config.services.githubKeyFallback;

      userType = lib.types.submodule {
        options = {
          name = lib.mkOption {
            type = lib.types.str;
            description = "Local system username to resolve fallback keys for.";
            example = "david";
          };
          githubUser = lib.mkOption {
            type = lib.types.str;
            description = "GitHub username whose public keys act as the fallback.";
            example = "octocat";
          };
        };
      };

      # One dispatch script for all users. sshd passes %u (target user)
      # and %k (offered key blob); we map %u -> the configured GitHub
      # user via a case statement, so only enrolled accounts ever cause
      # an outbound request.
      fetchKeys = pkgs.writeShellScript "fetch-github-keys" ''
        set -euo pipefail

        target="$1"
        key="$2"

        case "$target" in
        ${lib.concatMapStringsSep "\n" (u: ''
          ${lib.escapeShellArg u.name})
            ghuser=${lib.escapeShellArg u.githubUser}
            ;;'') cfg.users}
          *)
            exit 0
            ;;
        esac

        ${pkgs.curl}/bin/curl \
          --silent --show-error --fail \
          --max-time ${toString cfg.timeout} \
          "https://github.com/''${ghuser}.keys" \
          | ${pkgs.gnugrep}/bin/grep -F -- "$key" \
          || true
      '';
    in
    {
      options.services.githubKeyFallback = {
        enable = lib.mkEnableOption "GitHub public keys as an SSH auth fallback";

        users = lib.mkOption {
          type = lib.types.listOf userType;
          default = [ ];
          description = ''
            Users for which GitHub-hosted public keys are accepted as a
            fallback, only when no locally-defined key matches.
          '';
          example = [
            {
              name = "david";
              githubUser = "davidgh";
            }
            {
              name = "alice";
              githubUser = "alicegh";
            }
          ];
        };

        timeout = lib.mkOption {
          type = lib.types.ints.positive;
          default = 5;
          description = "Max seconds to wait on GitHub before giving up (no keys).";
        };

        commandUser = lib.mkOption {
          type = lib.types.str;
          default = "sshkeys";
          description = "Unprivileged user that runs the AuthorizedKeysCommand.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = cfg.users != [ ];
            message = "services.githubKeyFallback.enable is true but no users are defined.";
          }
        ];

        services.openssh = {
          enable = true;
          settings = {
            AuthorizedKeysCommand = "${fetchKeys} %u %k";
            AuthorizedKeysCommandUser = cfg.commandUser;
          };
        };

        users.users.${cfg.commandUser} = {
          isSystemUser = true;
          group = cfg.commandUser;
          description = "User for AuthorizedKeysCommand (github key fallback)";
        };
        users.groups.${cfg.commandUser} = { };
      };
    };
}

