{ pkgs, lib, system, inputs, unstable, hostConfig, ... }:

{
  home.packages = with pkgs; [
    unstable.vicinae

    neovim
    yazi
    ripgrep
    fd
    lazygit
    btop
    ghostty
    kitty

    # Review agent-written diffs in the terminal
    unstable.tuicr # vim-keyed PR-style review; comments go back to the agent

    go
    nodejs
    python313
    lua
    cmake
    gnumake
    gcc
    libgcc
    gdb
    lldb
    lua54Packages.luarocks

    gnome-calculator
    brave
    firefox
    chromium
    # inputs.zen-browser.packages."${system}".beta
    unstable.opencode
    unstable.claude-code
    unstable.antigravity-ide
    unstable.antigravity-cli
    # spotify
    # discord
    # zathura
    # evince
    unstable.obsidian
    unstable.zed-editor
    unstable.localsend
    # libreoffice

    # GTK file manager
    # xfce.thunar
    unstable.nautilus

    # Media viewers
    mpv
    unstable.imv

    # Desktop/Wayland utilities
    quickshell
    awww
    rofi
    libqalculate
    # no dunst: quickshell is the notification daemon, and dunst's D-Bus
    # activation would grab org.freedesktop.Notifications before it starts
    wl-clipboard
    cliphist
    pulseaudio
    wireplumber

    bibata-cursors
    adw-gtk3 # GTK3 theme that theme-switcher recolours
    base16-schemes

    grim
    slurp
    libnotify
    ntfs3g
    xwayland-satellite
    fastfetch

    # X11/i3 utilities
    picom # compositor: quickshell's transparent pill needs one on X11
    polybarFull
    feh
    maim
    xclip
    xdotool
    setxkbmap
    xset
    arandr

    # nvim dependencies
    imagemagick
    trash-cli
    sqlite
    python313Packages.pynvim

    # SQL database clients
    # usql # universal SQL CLI (mssql, postgres, mysql, sqlite, etc.)
    # unstable.dblab # interactive TUI database explorer
    # freetds # TDS protocol driver for MSSQL connections from Linux
    # unixODBC # ODBC driver manager (needed by some SQL tools)
    # dbeaver-bin # GUI database tool (SSMS replacement — mssql, postgres, mysql, etc.)
  ]
  # Packages only for bare-metal (not VM)
  ++ lib.optionals (!hostConfig.isVM) [
    hyprlock
    hypridle
    brightnessctl
    # obs-studio
  ];
}
