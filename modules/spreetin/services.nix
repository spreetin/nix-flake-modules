{
  flake.modules.nixos.spreetin =
    { lib, ... }:
    with lib;
    let
      service_list = lib.attrsToList config.spreetin.services;
      cfg = config.spreetin;
    in
    {
      options.spreetin = {
        services = types.attrsOf (
          types.submodule {
            options = {
              port = mkOption {
                type = types.int;
              };
              ip = mkOption {
                type = types.str;
                default = "127.0.0.1";
              };
              generateVhost = mkOption {
                type = types.bool;
                default = true;
                description = "Whether to set up a subdomain vhost for the service";
              };
              internalOnly = mkOption {
                type = types.bool;
                default = false;
                description = "Service is only internal, ignore all nginx setup";
              };
              backupFiles = mkOption {
                type = types.coercedTo types.str (f: [ f ]) (types.listOf types.str);
              };
              backupDB = types.nullOr (
                types.submodule {
                  options = {
                    type = mkOption {
                      type = types.enum [
                        "postgres"
                        "mysql"
                      ];
                    };
                    db = mkOption {
                      type = types.nullOr types.str;
                      default = null;
                    };
                  };
                }
              );
            };
          }
        );
        backuplocations = {
          paths = mkOption {
            type = types.listOf types.str;
            default = [ ];
            description = "File (or folder) paths to backup";
          };
          postgres = mkOption {
            type = types.listOf types.str;
            default = [ ];
            description = "PostgreSQL databases to dump and backup";
          };
          mysql = mkOption {
            type = types.listOf types.str;
            default = [ ];
            description = "MySQL/MariaDB databases to dump and backup";
          };
        };
        extraHosts = mkOption {
          type = types.listOf types.str;
          default = [ ];
          description = "FQDN for services that is set up manually to add to DNS";
        };
      };
      config = {
        spreetin = {
          extraHosts = map (x: x.name) (filter (x: !x.value.generateVhost) service_list);
          backupplatser =
            lib.foldAttrs
              (i: acc: {
                paths = acc.paths ++ i.paths;
                postgres = acc.postgres ++ i.postgres;
                mysql = acc.mysql ++ i.mysql;
              })
              {
                paths = [ ];
                postgres = [ ];
                mysql = [ ];
              }
              (
                map (x: {
                  paths = x.backupFiles;
                  postgres =
                    if (x.backupDB.db != null && x.backupDB.type == "postgres") then [ x.backupDB.db ] else [ ];

                  mysql = if (x.backupDB.db != null && x.backupDB.type == "mysql") then [ x.backupDB.db ] else [ ];
                }) (map (y: y.value) service_list)
              );
          vhosts = lib.mkIf cfg.vhosts.enable {
            subdomains = lib.listToAttrs (
              map (x: {
                inherit (x) name;
                value = {
                  inherit (x.value) port;
                  inherit (x.value) ip;
                };
              }) (filter (i: i.value.generateVhost) service_list)
            );
          };
        };
        services = {
          nginx.virtualHosts = lib.mkIf cfg.vhosts.enable (
            builtins.listToAttrs (
              map (x: {
                name = "${x}";
                value = {
                  listenAddresses = cfg.vhosts.host;
                  useACMEHost = lib.mkIf cfg.vhost.useSSL "${cfg.vhost.domain}";
                  forceSSL = lib.mkIf cfg.vhost.useSSL true;
                };
              }) (filter (x: !cfg.services."${x}".internalOnly) cfg.extraHosts)
            )
          );
        };
      };
    };
}
