{ inputs, ... }: {
  flake.modules = {
    nixos.zsh = {
      programs.zsh.enable = true;
    };
    homeManager.zsh = {
      imports = [ inputs.zsh-flake.homeManager.default ];
    };
  };
}
