{ inputs, ... }:
{
  # Exposed as a flake package so the pnpmDeps hash can be iterated on with
  # `nix build .#taskview` without evaluating a whole host config. The NixOS
  # module (./default.nix) consumes this same derivation.
  perSystem =
    { pkgs, ... }:
    {
      packages.taskview = pkgs.callPackage ./_package.nix { src = inputs.taskview; };
    };
}
