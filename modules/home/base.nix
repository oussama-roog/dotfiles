{ config, pkgs, lib, ... }:

{
  # Basic home-manager settings
  home.stateVersion = "26.05";

  # Enable dark mode preference
  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  # User fonts
  fonts.fontconfig.enable = true;
  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    icomoon-feather
    (pkgs.callPackage ./phosphor-icons.nix { })
  ];

  # Media player control daemon
  services.playerctld.enable = true;

  # Git configuration (identity is a default; hosts can override it, e.g. hosts/vm/home.nix)
  programs.git = {
    enable = true;
    settings = {
      user = {
        email = lib.mkDefault "oussamaroog@gmail.com";
        name = lib.mkDefault "oussama-roog";
      };
      init.defaultBranch = "main";
    };
  };
}
