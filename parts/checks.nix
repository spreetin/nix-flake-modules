{
  inputs,
  lib,
  config,
  ...
}:
{
  perSystem =
    { system, pkgs, ... }:
    {
      checks = {
        nixos-modules-eval =
          let
            evaluated = inputs.nixpkgs.lib.nixosSystem {
              modules = [
                {
                  nixpkgs.hostPlatform = system;
                  system.stateVersion = lib.trivial.release;
                }
              ]
              ++ builtins.attrValues (config.flake.modules.nixos or { });
            };
            ok = builtins.seq (builtins.length evaluated.config.environment.systemPackages) "ok";
          in
          pkgs.runCommand "nixos-modules-eval" { } ''
            echo ${ok} > $out
          '';

        lgogdownloader-module =
          let
            evalModule =
              extra:
              (inputs.nixpkgs.lib.nixosSystem {
                modules = [
                  {
                    nixpkgs.hostPlatform = system;
                    system.stateVersion = lib.trivial.release;
                  }
                  config.flake.modules.nixos.lgogdownloader
                  {
                    services.lgogdownloader = {
                      enable = true;
                      username = "me@example.com";
                      passwordFile = "/run/secrets/gog-password";
                      directory = "/srv/gog";
                    }
                    // extra;
                  }
                ];
              }).config;

            default = evalModule { };
            svcOf = c: c.systemd.services.lgogdownloader.serviceConfig;
            scriptOf = c: c.systemd.services.lgogdownloader.script;
            has = s: c: lib.hasInfix s (scriptOf c);
            # True iff an assertion whose message contains `msg` is present AND
            # failing. A bare nixosSystem has unrelated failing assertions (no
            # root fs, etc.), so match on message text to avoid a tautology.
            assertionFails = msg: c: lib.any (a: !a.assertion && lib.hasInfix msg a.message) c.assertions;

            conds = {
              "service exists" = default.systemd.services ? lgogdownloader;
              "timer OnCalendar default" =
                default.systemd.timers.lgogdownloader.timerConfig.OnCalendar == "*-*-* 03:00:00";
              "timer Persistent default" = default.systemd.timers.lgogdownloader.timerConfig.Persistent;
              "timer RandomizedDelaySec default" =
                default.systemd.timers.lgogdownloader.timerConfig.RandomizedDelaySec == "15min";
              "user created" =
                (default.users.users ? lgogdownloader) && default.users.users.lgogdownloader.isSystemUser;
              "group created" = default.users.groups ? lgogdownloader;
              "user not created when createUser=false" =
                !(
                  (evalModule {
                    createUser = false;
                    user = "david";
                  }).users.users ? david
                );
              "xdg config home set" =
                default.systemd.services.lgogdownloader.environment.XDG_CONFIG_HOME == "/var/lib/lgogdownloader";
              "StateDirectory set under /var/lib" = (svcOf default).StateDirectory or null == "lgogdownloader";
              "StateDirectory unset off /var/lib" =
                !(
                  svcOf (evalModule {
                    stateDir = "/home/david/.config";
                  }) ? StateDirectory
                );
              "TimeoutStartSec default" = (svcOf default).TimeoutStartSec == "infinity";

              "default has --download" = has "--download" default;
              "default has --repair" = has "--repair" default;
              "default has --check-orphans" = has "--check-orphans" default;
              "default has --delete-orphans" = has "--delete-orphans" default;
              "default has --update-cache" = has "--update-cache" default;
              "default has --directory /srv/gog" = has "--directory /srv/gog" default;
              "repair excludable" =
                !has "--repair" (evalModule {
                  repair = false;
                });
              "checkOrphans excludable" =
                !has "--check-orphans" (evalModule {
                  checkOrphans = false;
                });
              "checkOrphans drops delete-orphans" =
                !has "--delete-orphans" (evalModule {
                  checkOrphans = false;
                });
              "deleteOrphans excludable" =
                !has "--delete-orphans" (evalModule {
                  deleteOrphans = false;
                });
              "updateCache excludable" =
                !has "--update-cache" (evalModule {
                  updateCache = false;
                });
              "download excludable" =
                !has "--download" (evalModule {
                  download = false;
                });
              "orphan filter applied" = has "--check-orphans=\\.zip$" (evalModule {
                checkOrphansFilter = ''\.zip$'';
              });
              "extraArgs appended" = has "--threads 8" (evalModule {
                extraArgs = [
                  "--threads"
                  "8"
                ];
              });
              "platform arg set" = has "--platform w+l" default;
              "language arg set" = has "--language en" default;
              # Each operation is its own invocation (mutually-exclusive in lgogdownloader).
              "download is its own pass" = has "run --download" default;
              "update-cache is its own pass" = has "run --update-cache" default;
              # Orphan removal must come after download so nothing current is deleted.
              "download precedes orphan check" = lib.hasInfix "--download" (
                lib.head (lib.splitString "--check-orphans" (scriptOf default))
              );
              # A failed pass aborts before the destructive orphan pass.
              "fail-fast before orphan deletion" = has "aborting remaining passes" default;
              "orphan assertion fires" = assertionFails "deleteOrphans requires checkOrphans" (evalModule {
                checkOrphans = false;
                deleteOrphans = true;
              });
              "filter assertion fires" = assertionFails "checkOrphansFilter requires checkOrphans" (evalModule {
                checkOrphans = false;
                checkOrphansFilter = ''\.zip$'';
              });
              "no orphan/filter assertion on default" = !assertionFails "requires checkOrphans" default;

              "login status checked" = has "--check-login-status" default;
              "credential login present" = has "lgogdownloader --login" default;
              "recaptcha error message" = has "required a reCAPTCHA" default;

              "progress interval set" = has "--progress-interval" default;
              "progress bar collapsed for journal" = has "s/.*\\r//" default;
              "reads password file" = has "/run/secrets/gog-password" default;
              "password piped not in argv" = !has "--password" default;
              "hardening ProtectSystem strict" = (svcOf default).ProtectSystem or null == "strict";
              "hardening NoNewPrivileges" = (svcOf default).NoNewPrivileges or false;
              # `-` prefix: tolerate a missing directory at mount setup so preStart can report it.
              "rw path includes directory" = lib.elem "-/srv/gog" ((svcOf default).ReadWritePaths or [ ]);
              "prestart guards directory" =
                lib.hasInfix "/srv/gog" default.systemd.services.lgogdownloader.preStart;
              "rw path includes stateDir" = lib.elem "/var/lib/lgogdownloader" (
                (svcOf default).ReadWritePaths or [ ]
              );
            };

            failures = lib.filterAttrs (_: v: !v) conds;
          in
          pkgs.runCommand "lgogdownloader-module" { } (
            if failures == { } then
              "echo ok > $out"
            else
              throw "lgogdownloader-module checks failed: ${lib.concatStringsSep ", " (lib.attrNames failures)}"
          );

        home-modules-eval =
          let
            evaluated = inputs.home-manager.lib.homeManagerConfiguration {
              inherit pkgs;
              modules = [
                {
                  home.username = "check";
                  home.homeDirectory = "/home/check";
                  home.stateVersion = lib.trivial.release;
                }
              ]
              ++ builtins.attrValues (config.flake.modules.homeManager or { });
            };
            ok = builtins.seq evaluated.activationPackage.drvPath "ok";
          in
          pkgs.runCommand "home-modules-eval" { } ''
            echo ${ok} > $out
          '';
      };
    };
}
