{ inputs, ... }:
{
  flake.modules.nixos.neovim =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };

  flake.modules.homeManager.neovim =
    { pkgs, ... }:
    {
      home.packages = [
        inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.default
      ];
    };
}
