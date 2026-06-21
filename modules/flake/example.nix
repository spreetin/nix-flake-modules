{
  perSystem =
    { pkgs, ... }:
    {
      packages.hello-from-modules = pkgs.hello;
    };
}
