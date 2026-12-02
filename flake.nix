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
      # v5 mainline. The repo was renamed noctalia-shell -> noctalia, and v5 is
      # a native rewrite (meson/C++ on wayland+cairo) rather than the old
      # Quickshell/Qt app -- which is why the legacy-v4 pin had to go: it built
      # against the noctalia-qs Quickshell fork, and that fork stopped at Qt
      # 6.10 while nixpkgs moved to 6.12. Upstream marks legacy-v4 unsupported.
      #
      # NB: `inputs.nixpkgs.follows` defeats upstream's Cachix cache (it changes
      # the derivation hash), so noctalia is compiled locally. Dropping the
      # follows and adding https://noctalia.cachix.org as a substituter trades a
      # second nixpkgs in the lock for not building a C++ shell on every bump.
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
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
