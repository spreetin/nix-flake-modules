{ inputs, lib, ... }:
let
  collect =
    dir:
    let
      inherit (((inputs.import-tree.withLib lib).addPath dir)) files;
      named = lib.listToAttrs (
        map (file: {
          name = lib.removeSuffix ".nix" (baseNameOf file);
          value = file;
        }) files
      );
    in
    named // { default = inputs.import-tree dir; };
in
{
  flake = {
    flakeModules = collect ../modules/flake;
    nixosModules = collect ../modules/nixos;
    homeModules = collect ../modules/home;
  };
}
