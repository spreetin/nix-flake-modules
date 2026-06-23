{ inputs, ... }:
{
  flake.modules = {
    nixos.neovim =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };

    homeManager = {
      neovim =
        { pkgs, ... }:
        {
          home.packages = [
            inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        };

      neovim_full = { pkgs, ... }: {
        home.packages = [
          inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
      };

      neovim_small = { pkgs, ... }: {
        home.packages = [
          inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.small
        ];
      };

      neovim_minimal = { pkgs, ... }: {
        home.packages = [
          inputs.neovim-flake.packages.${pkgs.stdenv.hostPlatform.system}.minimal
        ];
      };
    };
  };
}
