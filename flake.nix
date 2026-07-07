{
  description = "Reusable flake-parts, NixOS, and Home Manager modules, re-exported via import-tree";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    import-tree.url = "github:vic/import-tree";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    neovim-flake = {
      url = "github:spreetin/neovim_config";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
        nixvim.follows = "nixvim";
      };
    };
    herdr = {
      url = "github:ogulcancelik/herdr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      # Pinned to the tip of the `legacy-v4` branch (last commit of the old
      # `programs.noctalia-shell` module). `main` has moved to the v5
      # `programs.noctalia` module with a different (TOML) settings schema.
      url = "github:noctalia-dev/noctalia-shell/f816591afc2f2f606d1f0cf70b51e95c04a7a8aa";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:sodiboo/niri-flake";
    };
    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };
    devils-advocate = {
      url = "github:brandonsimpson/devils-advocate";
      flake = false;
    };
    taskview = {
      # TaskView Community (task/project manager), pinned to a release tag.
      # Bump together with `version` + pnpmDeps hash in modules/taskview/_package.nix.
      url = "github:Gimanh/taskview-community/v1.48.7";
      flake = false;
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      inputs.import-tree [
        ./parts
        ./modules
      ]
    );
}
