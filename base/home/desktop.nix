{pkgs, ...}: {
  services.easyeffects.enable = true;

  home.packages = with pkgs; [
    wl-kbptr
    libnotify
  ];
}
