{
  perSystem =
    { pkgs, config, ... }:
    {
      devShells.default = pkgs.mkShell {
        packages = [
          pkgs.nil # Nix language server
          pkgs.nixfmt
          pkgs.statix
          pkgs.deadnix
        ];
        inputsFrom = [ config.treefmt.build.devShell ];
      };
    };
}
