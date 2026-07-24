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
        htop
        iftop
        igrep
        iotop
        lazydocker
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
        rfc-reader
        rgx
        ripgrep
        sshfs
        sqlit-tui
        superfile
        systemctl-tui
        tabiew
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
