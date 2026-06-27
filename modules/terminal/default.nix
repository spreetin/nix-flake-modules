{
  flake.modules.homeManager.terminal =
    { pkgs, ... }:
    {
      programs = {
        yazi = {
          enable = true;
          plugins = with pkgs.yaziPlugins; {
            inherit
              git
              ouch
              glow
              mount
              chmod
              yatline
              lazygit
              mediainfo
              relative-motions
              ;
          };
          shellWrapperName = "y";
        };
      };
      home.packages = with pkgs; [
        baobab
        btop
        curl
        dnsutils
        duf
        fastfetch
        fend
        file
        fzf
        gdu
        git-crypt
        glow
        gping
        gnupg
        gnused
        gnutar
        gtt
        harlequin
        htop
        iftop
        igrep
        iotop
        lazygit
        lazyjournal
        libsecret
        lm_sensors
        lshw
        lsof
        mc
        ncdu
        nettools
        nmap
        p7zip
        pciutils
        programmer-calculator
        pvetui
        reddix
        rgx
        ripgrep
        sshfs
        sqlit-tui
        systemctl-tui
        tldr
        traceroute
        unzip
        usbutils
        wget
        which
        wiremix
        xz
        zip
      ];
    };
}
