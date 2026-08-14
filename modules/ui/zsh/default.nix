{
  flake.modules = {
    nixos.zsh = {
      programs.zsh.enable = true;
    };
    homeManager.zsh =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        imgViewer = "${pkgs.timg}/bin/timg";
        videoPlayer = imgViewer;
        suffixAliases = {
          md = "${pkgs.glow}/bin/glow -p";
          #md = "${pkgs.frogmouth}/bin/frogmouth";
          json = "${pkgs.jq}/bin/jq .";
          #log = "${pkgs.less}/bin/less +G";
          log = "${pkgs.lnav}/bin/lnav";
          #sqlite = "${pkgs.sqlit-tui}/bin/sqlit --db-type sqlite --file-path";
          csv = "${pkgs.tabiew}/bin/tw";
          tsv = "${pkgs.tabiew}/bin/tw";
          xls = "${pkgs.xleak}/bin/xleak -i";
          xlsx = "${pkgs.xleak}/bin/xleak -i";
          pdf = "${pkgs.pdf-cli}/bin/pdf-cli";
          epub = "${pkgs.pdf-cli}/bin/pdf-cli";
          docx = "${pkgs.pdf-cli}/bin/pdf-cli";
          html = "${pkgs.pdf-cli}/bin/pdf-cli";
          jpg = imgViewer;
          jpeg = imgViewer;
          png = imgViewer;
          gif = imgViewer;
          bmp = imgViewer;
          xpm = imgViewer;
          avi = videoPlayer;
          mp4 = videoPlayer;
          wmv = videoPlayer;
          mkv = videoPlayer;
          mpg = videoPlayer;
          mpeg = videoPlayer;
          flv = videoPlayer;
          m2v = videoPlayer;
          mov = videoPlayer;
          webm = videoPlayer;
          mts = videoPlayer;
          m4v = videoPlayer;
        };
        renderAlias = ext: cmd: "alias -s ${ext}=${lib.escapeShellArg cmd}";
      in
      {
        programs = {
          bat.enable = true;
          direnv = {
            enable = true;
            enableZshIntegration = true;
            nix-direnv.enable = true;
          };
          eza = {
            enable = true;
            enableZshIntegration = true;
            icons = "auto";
            git = true;
            colors = "auto";
            theme = "catppuccin";
          };
          tmux = {
            enable = true;
            baseIndex = 1;
            clock24 = true;
            keyMode = "vi";
            mouse = true;
            prefix = "C-a";
            sensibleOnTop = true;
            shell = "${pkgs.zsh}/bin/zsh";
            terminal = "tmux-256color";
            extraConfig = ''
              set -s extended-keys always
              set -as terminal-features '*:extkeys'
              set -as terminal-features '*:RGB'
            '';
          };
          zsh = {
            dotDir = "${config.xdg.configHome}/zsh";
            enable = true;
            syntaxHighlighting.enable = true;
            oh-my-zsh = {
              enable = true;
              theme = "af-magic";
              plugins = [
                "colored-man-pages"
                "compleat"
                "direnv"
                "extract"
                "fzf"
                "git"
                "magic-enter"
                "ssh"
                "sudo"
                "vi-mode"
                "web-search"
              ];
            };
            initContent = lib.mkAfter (
              lib.concatStringsSep "\n" (lib.mapAttrsToList renderAlias suffixAliases)
            );
            shellAliases = {
              ls = "eza";
              cat = "bat";
            };
            shellGlobalAliases = {
              "--help" = "--help 2>&1 | bat --language=help --style=plain";
            };
          };
        };
        home.packages = with pkgs; [
          zsh-syntax-highlighting
          fd
          fzf
          glow
          jq
          w3m
        ];
      };
  };
}
