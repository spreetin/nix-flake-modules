# TaskView CE (https://github.com/Gimanh/taskview-community) — self-hosted
# project/task manager. Three pieces from one package (see ./_package.nix):
# a bundled node API, a static SPA, and a DB migration oneshot, backed by a
# local PostgreSQL.
#
# Unit ordering: postgresql → postgresql-setup (ensureUsers) →
# taskview-pg-password → taskview-migrate → taskview-api.
#
# Every deployment-specific value is an option under `services.taskview`; the
# defaults reproduce the original beria deployment. `webOrigin`, `apiOrigin`
# and `sopsFile` have no defaults — each host must set them.
#
# The host must import a sops module (this module declares `sops.secrets.*` but
# does not pull in sops-nix itself) and be a recipient of the referenced
# `sopsFile`. HTTPS/domain fronting is done by an external nginx: the web UI is
# served on `webPort`, the API on `apiPort`. The SPA does not bake in an API
# URL — each browser adds the API server URL in the UI on first use.
{ config, ... }:
let
  flakeConfig = config;
in
{
  flake.modules.nixos.taskview =
    {
      config,
      options,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.services.taskview;
      # Non-secret runtime config. Secrets (DB_PASSWORD, JWT_SIGN,
      # ENCRYPTION_KEY, SMTP_*) come from the sops EnvironmentFile.
      commonEnv = {
        NODE_ENV = cfg.nodeEnv;
        DB_HOST = cfg.database.host;
        DB_PORT = toString cfg.database.port;
        DB_USER = cfg.database.user;
        DB_NAME = cfg.database.name;
        APP_PORT = toString cfg.apiPort;
        APP_URL = cfg.webOrigin;
        API_URL = cfg.apiOrigin;
        # Required by the server's env schema (no built-in defaults); values
        # from upstream's deployment example.
        JWT_ALG = cfg.jwt.algorithm;
        ACCESS_LIFE_TIME = cfg.jwt.accessLifeTime;
        REFRESH_LIFE_TIME = cfg.jwt.refreshLifeTime;
        CORS_ALLOWED_ORIGINS = lib.concatStringsSep "," ([ cfg.webOrigin ] ++ cfg.extraCorsOrigins);
      };
    in
    {
      options.services.taskview = {
        enable = lib.mkEnableOption "TaskView CE, a self-hosted project and task manager";

        package = lib.mkOption {
          type = lib.types.package;
          default = flakeConfig.flake.packages.${pkgs.stdenv.hostPlatform.system}.taskview;
          defaultText = lib.literalExpression "the taskview-ce package built by nix-flake-modules";
          description = "The built taskview-ce package (bundled api, migration runner, and static web SPA).";
        };

        nodejs = lib.mkOption {
          type = lib.types.package;
          default = pkgs.nodejs_24;
          defaultText = lib.literalExpression "pkgs.nodejs_24";
          description = "Node.js runtime used to run the API server and migration runner.";
        };

        postgresqlPackage = lib.mkOption {
          type = lib.types.package;
          default = pkgs.postgresql_17;
          defaultText = lib.literalExpression "pkgs.postgresql_17";
          description = ''
            PostgreSQL package to provision. Pinned to 17 by default: upstream
            targets postgres 17, and moving to a newer major needs a deliberate
            pg_upgrade, never an implicit bump.
          '';
        };

        staticWebServer = lib.mkOption {
          type = lib.types.package;
          default = pkgs.static-web-server;
          defaultText = lib.literalExpression "pkgs.static-web-server";
          description = "Static file server used to serve the web SPA.";
        };

        user = lib.mkOption {
          type = lib.types.str;
          default = "taskview";
          description = "System user the API and migration services run as.";
        };

        group = lib.mkOption {
          type = lib.types.str;
          default = "taskview";
          description = "Primary group for the taskview system user.";
        };

        stateDir = lib.mkOption {
          type = lib.types.path;
          default = "/var/lib/taskview";
          description = ''
            Working/state directory for the API and migration services (holds
            ./logs and the migration symlink). Should stay under /var/lib so the
            systemd StateDirectory relationship holds.
          '';
        };

        apiPort = lib.mkOption {
          type = lib.types.port;
          default = 1401;
          description = "TCP port the API server listens on.";
        };

        webPort = lib.mkOption {
          type = lib.types.port;
          default = 1402;
          description = "TCP port the static web SPA is served on.";
        };

        webBindHost = lib.mkOption {
          type = lib.types.str;
          default = "0.0.0.0";
          description = "Address the static web server binds to.";
        };

        webOrigin = lib.mkOption {
          type = lib.types.str;
          example = "https://taskview.example.com";
          description = "Public origin of the web UI (APP_URL). Also the first entry of CORS_ALLOWED_ORIGINS.";
        };

        apiOrigin = lib.mkOption {
          type = lib.types.str;
          example = "https://taskview-api.example.com";
          description = "Public origin of the API server (API_URL).";
        };

        extraCorsOrigins = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = lib.literalExpression ''[ "http://10.2.1.74:1402" ]'';
          description = "Additional origins appended to CORS_ALLOWED_ORIGINS after webOrigin (e.g. a LAN address for smoke testing).";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open apiPort and webPort in the firewall.";
        };

        nodeEnv = lib.mkOption {
          type = lib.types.str;
          default = "production";
          description = "Value of NODE_ENV for the services.";
        };

        database = {
          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
            description = "Database host (DB_HOST).";
          };
          port = lib.mkOption {
            type = lib.types.port;
            default = 5432;
            description = "Database port (DB_PORT).";
          };
          user = lib.mkOption {
            type = lib.types.str;
            default = "taskview";
            description = "Database role name (DB_USER). Also the role provisioned via ensureUsers and given the sops-supplied password.";
          };
          name = lib.mkOption {
            type = lib.types.str;
            default = "taskview";
            description = "Database name (DB_NAME), provisioned via ensureDatabases.";
          };
        };

        jwt = {
          algorithm = lib.mkOption {
            type = lib.types.str;
            default = "HS256";
            description = "JWT signing algorithm (JWT_ALG).";
          };
          accessLifeTime = lib.mkOption {
            type = lib.types.str;
            default = "3d";
            description = "Access token lifetime (ACCESS_LIFE_TIME).";
          };
          refreshLifeTime = lib.mkOption {
            type = lib.types.str;
            default = "9d";
            description = "Refresh token lifetime (REFRESH_LIFE_TIME).";
          };
        };

        sopsFile = lib.mkOption {
          type = lib.types.path;
          example = lib.literalExpression "../../secrets/taskview.env";
          description = ''
            Encrypted dotenv (sops) providing the runtime secrets: DB_PASSWORD,
            JWT_SIGN, ENCRYPTION_KEY, and SMTP_*. The whole file becomes the
            services' EnvironmentFile; DB_PASSWORD is also read by the postgres
            ALTER ROLE oneshot.
          '';
        };
      };

      config = lib.mkIf cfg.enable (
        lib.mkMerge [
          {
            users.users.${cfg.user} = {
              isSystemUser = true;
              inherit (cfg) group;
            };
            users.groups.${cfg.group} = { };

            services.postgresql = {
              enable = true;
              package = cfg.postgresqlPackage;
              initdbArgs = [
                "--locale=C.UTF-8"
                "--encoding=UTF8"
              ];
              ensureDatabases = [ cfg.database.name ];
              ensureUsers = [
                {
                  name = cfg.database.user;
                  ensureDBOwnership = true;
                }
              ];
            };

            systemd.services.taskview-pg-password = {
              description = "Set password for the taskview postgres role";
              # ensureUsers runs in postgresql-setup.service, not postgresql.service.
              after = [ "postgresql-setup.service" ];
              requires = [ "postgresql-setup.service" ];
              wantedBy = [ "multi-user.target" ];
              path = [ config.services.postgresql.package ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                User = "postgres";
              };
              # DB_PASSWORD must stay unquoted and shell-safe in the dotenv (it is:
              # generated alphanumeric — see .sops.yaml). :'pw' is psql-side
              # quoting; the SQL must arrive via stdin because psql does not
              # interpolate variables in -c command strings.
              script = ''
                pw="$(sed -n 's/^DB_PASSWORD=//p' ${config.sops.secrets."taskview-env-postgres".path} | head -n1)"
                if [ -z "$pw" ]; then
                  echo "DB_PASSWORD not found in secret" >&2
                  exit 1
                fi
                echo "ALTER ROLE ${cfg.database.user} WITH PASSWORD :'pw'" \
                  | psql -v pw="$pw" -v ON_ERROR_STOP=1
              '';
            };

            systemd.services.taskview-migrate = {
              description = "TaskView database migrations";
              after = [ "taskview-pg-password.service" ];
              requires = [ "taskview-pg-password.service" ];
              wantedBy = [ "multi-user.target" ];
              path = [
                cfg.nodejs
                config.services.postgresql.package
              ];
              environment = commonEnv;
              serviceConfig = {
                Type = "oneshot";
                # Re-runs on switch whenever the unit content (= package) changes,
                # which is what applies pending migrations on version bumps.
                RemainAfterExit = true;
                User = cfg.user;
                Group = cfg.group;
                StateDirectory = lib.removePrefix "/var/lib/" cfg.stateDir;
                WorkingDirectory = cfg.stateDir;
                EnvironmentFile = config.sops.secrets."taskview-env".path;
              };
              # The runner resolves ./taskview/*.sql relative to cwd; --create only
              # on a virgin database (upstream entrypoint logic).
              script = ''
                ln -sfn ${cfg.package}/migration/taskview ./taskview
                export PGHOST="$DB_HOST" PGPORT="$DB_PORT" PGUSER="$DB_USER" \
                       PGPASSWORD="$DB_PASSWORD" PGDATABASE="$DB_NAME"
                tables=$(psql -tA -c \
                  "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'tasks'")
                if [ "$tables" = "0" ]; then
                  node ${cfg.package}/migration/taskview-db-migration.js --create
                else
                  node ${cfg.package}/migration/taskview-db-migration.js
                fi
              '';
            };

            systemd.services.taskview-api = {
              description = "TaskView API server";
              after = [
                "network.target"
                "taskview-migrate.service"
              ];
              requires = [ "taskview-migrate.service" ];
              wantedBy = [ "multi-user.target" ];
              environment = commonEnv;
              # rotating-file-stream writes to ./logs relative to cwd.
              preStart = "mkdir -p ${cfg.stateDir}/logs";
              serviceConfig = {
                User = cfg.user;
                Group = cfg.group;
                StateDirectory = lib.removePrefix "/var/lib/" cfg.stateDir;
                WorkingDirectory = cfg.stateDir;
                EnvironmentFile = config.sops.secrets."taskview-env".path;
                ExecStart = "${cfg.nodejs}/bin/node ${cfg.package}/api/taskview-server.js";
                Restart = "always"; # replaces upstream's pm2 supervision
                RestartSec = 5;
              };
            };

            # Hand-rolled static-web-server instance: the NixOS module is
            # single-instance and a host may already use it elsewhere.
            # --page-fallback = SPA routing (index.html with 200), replacing
            # upstream's nginx try_files.
            systemd.services.taskview-web = {
              description = "TaskView web UI (static SPA)";
              after = [ "network.target" ];
              wantedBy = [ "multi-user.target" ];
              serviceConfig = {
                DynamicUser = true;
                ExecStart = ''
                  ${cfg.staticWebServer}/bin/static-web-server \
                    --host ${cfg.webBindHost} --port ${toString cfg.webPort} \
                    --root ${cfg.package}/web \
                    --page-fallback ${cfg.package}/web/index.html
                '';
                Restart = "always";
              };
            };

            networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [
              cfg.apiPort
              cfg.webPort
            ];
          }
          # Only *declare* the secrets when a sops module is present. The module
          # system checks option existence structurally, independent of `mkIf`, so
          # guarding with `optionalAttrs` keeps `nix flake check` (which evaluates
          # every module in a bare nixosSystem without sops-nix) green. Real hosts
          # import a sops module, so `options ? sops` is true and these apply.
          (lib.optionalAttrs (options ? sops) {
            sops.secrets = {
              # Whole decrypted dotenv → systemd EnvironmentFile.
              "taskview-env" = {
                inherit (cfg) sopsFile;
                format = "dotenv";
                key = "";
                restartUnits = [
                  "taskview-migrate.service"
                  "taskview-api.service"
                ];
              };
              # Whole-file copy readable by postgres for ALTER ROLE. sops-nix
              # IGNORES `key` for dotenv-format files (sops-install-secrets only
              # extracts keys from yaml/json), so DB_PASSWORD is picked out in the
              # oneshot's shell instead. Tradeoff: the postgres user can read the
              # app's other secrets; they all belong to the same app on this box.
              "taskview-env-postgres" = {
                inherit (cfg) sopsFile;
                format = "dotenv";
                owner = "postgres";
                restartUnits = [ "taskview-pg-password.service" ];
              };
            };
          })
        ]
      );
    };
}
