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
                config.flake.nixosModules.default
              ];
            };
            ok = builtins.seq (builtins.length evaluated.config.environment.systemPackages) "ok";
          in
          pkgs.runCommand "nixos-modules-eval" { } ''
            echo ${ok} > $out
          '';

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
                config.flake.homeModules.default
              ];
            };
            ok = builtins.seq evaluated.activationPackage.drvPath "ok";
          in
          pkgs.runCommand "home-modules-eval" { } ''
            echo ${ok} > $out
          '';
      };
    };
}
