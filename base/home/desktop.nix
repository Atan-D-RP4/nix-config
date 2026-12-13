{ pkgs, ... }: {
  services.easyeffects.enable = true;

  # Icon theme for DMS/Quickshell tray and app icons: hicolor alone lacks
  # theme icon names such as media-optical (udiskie tray) and
  # application-x-executable.
  gtk = {
    enable = true;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  home.packages = with pkgs; [
    wl-kbptr
    wlr-which-key
    czkawka

    # Office suite
    libreoffice
    hunspell
    hunspellDicts.en_US
  ];

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
}
