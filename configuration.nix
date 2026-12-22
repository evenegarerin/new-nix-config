{ pkgs, ... }:
{
  imports = [
    ./system/audio.nix
    ./system/auto-upgrade.nix
    ./system/desktop.nix
    ./system/hardware.nix
    ./system/home.nix
    ./system/locale.nix
    ./system/networking.nix
    ./system/shell.nix
    ./system/theming.nix
    ./system/users.nix
    ./system/virtualisation.nix
    ./modules/config-links.nix
    ./modules/desktop-files.nix
    ./features/bluetooth.nix
    ./features/bluetui.nix
    ./features/btop.nix
    ./features/claude.nix
    ./features/docker.nix
    ./features/espanso.nix
    ./features/firefox.nix
    ./features/gitview.nix
    ./features/gnupg.nix
    ./features/herdr.nix
    ./features/hyprland.nix
    ./features/imv.nix
    ./features/keepassxc.nix
    ./features/keyd.nix
    ./features/kitty.nix
    ./features/latex.nix
    ./features/lazygit.nix
    ./features/mpd.nix
    ./features/neomutt.nix
    ./features/neovim.nix
    ./features/nushell.nix
    ./features/pcmanfm.nix
    ./features/progeek.nix
    ./features/quickshell.nix
    ./features/rmpc.nix
    ./features/starship.nix
    ./features/superfile.nix
    ./features/swaync.nix
    ./features/tmux.nix
    ./features/typtea.nix
    ./features/vimnm.nix
    ./features/voxtype.nix
    ./features/vscodium.nix
    ./features/vtop.nix
    ./features/walker.nix
    ./features/wiremix.nix
    ./features/yazi.nix
    ./features/zathura.nix
    ./features/zsh.nix
  ];

  environment.systemPackages = with pkgs; [
    file
    gnote
    glib
    lowfi
    spotify
    wev
    mp3gain
    evtest
    pass
    resonance
    ripgrep
    fd
    mission-center
    # nwg-displays
    # nwg-look
    wlrctl
    nemo
    xev
    showmethekey
    keypunch
    appflowy
    devtoolbox
    jq
    pulseaudio
    llmfit
    pnpm
    nodejs
    (python3.withPackages (
      python-pkgs: with python-pkgs; [
        dbus-python
        standard-imghdr
        numpy
        python-lsp-server
        python-lsp-ruff
        pynvim
      ]
    ))
    git
    fzf
    elmPackages.elm
    elmPackages.elm-review
    elm-land
    typescript
    sqlite-utils
    localsend
    polkit
    gnome-calculator
    # qalculate-gtk
    # wofi
    # ulauncher
    # qutebrowser
    # claude-code
    gnome-text-editor
    chromium
    just
    bubblewrap
    nftables
    # passt
    psmisc
    # steam
    kdePackages.filelight
    pinta
    blender
    # ddcutil
    qt6.qtdeclarative
    ghc
    hlint
    # wlr-randr
    # usbutils
    grim
    jdk25
    gradle_9
    rofi
    unzip
    # lazydocker
    pandoc
    nvd
    onlyoffice-desktopeditors
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  nix.optimise = {
    automatic = true;
    dates = [ "weekly" ];
  };

  nixpkgs.config.allowUnfree = true;

  system.stateVersion = "26.05";
}
