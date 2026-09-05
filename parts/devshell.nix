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
          pkgs.python3
          pkgs.pyright
          pkgs.uv
        ];
        inputsFrom = [ config.treefmt.build.devShell ];
      };
    };
}
