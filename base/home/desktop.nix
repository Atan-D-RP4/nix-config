{pkgs, ...}: {
  services.easyeffects.enable = true;

  home.packages = with pkgs; [
    wl-kbptr
    wlr-which-key
    libnotify
    onlyoffice-desktopeditors
    czkawka
  ];

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
}
