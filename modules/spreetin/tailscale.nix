{
  flake.modules.nixos.spreetin =
    { lib, ... }:
    {
      options.spreetin = {
        tailscale = {
          ip = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
          };
        };
      };
    };
}
