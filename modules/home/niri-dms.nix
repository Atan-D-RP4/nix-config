{
  ...
}:
let
  dmsLayerVariables = {
    DMS_DANKBAR_LAYER = "overlay";
    DMS_POPOUT_LAYER = "overlay";
    DMS_MODAL_LAYER = "overlay";
    DMS_OSD_LAYER = "overlay";
    DMS_NOTIFICATION_LAYER = "overlay";
  };
in
{
  # Dux Shell itself is a NixOS module (programs.dux-shell in
  # modules/system/niri-session.nix). Keep only the per-user layer choices
  # here so shells, transient app2unit units and the DMS unit agree.
  home.sessionVariables = dmsLayerVariables;
  systemd.user.sessionVariables = dmsLayerVariables;
}
