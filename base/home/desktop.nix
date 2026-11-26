{pkgs, ...}: let
  # DMS layer-shell surfaces. DMS is started by niri through app2unit, which
  # launches transient units on the systemd user manager; exporting the
  # variables there is what makes the five overlays effective for that path.
  # They are also placed in the Home Manager session environment so shells
  # and directly launched DMS processes inherit the same values.
  dmsLayerVariables = {
    DMS_DANKBAR_LAYER = "overlay";
    DMS_POPOUT_LAYER = "overlay";
    DMS_MODAL_LAYER = "overlay";
    DMS_OSD_LAYER = "overlay";
    DMS_NOTIFICATION_LAYER = "overlay";
  };
in {
  services.easyeffects.enable = true;

  home.sessionVariables = dmsLayerVariables;
  systemd.user.sessionVariables = dmsLayerVariables;

  home.packages = with pkgs; [
    wl-kbptr
    libnotify
  ];
}
