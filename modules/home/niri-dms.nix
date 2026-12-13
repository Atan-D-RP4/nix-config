{
  inputs,
  lib,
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
  imports = [ inputs.dms.homeModules.default ];

  programs.dank-material-shell = {
    enable = true;
    systemd = {
      enable = true;
      target = "niri.service";
    };
  };

  # Share layer choices with shells, transient app2unit units, and the DMS unit.
  home.sessionVariables = dmsLayerVariables;
  systemd.user.sessionVariables = dmsLayerVariables;
  systemd.user.services.dms = {
    Unit.ConditionEnvironment = "NIRI_SOCKET";
    Service.Environment = lib.mapAttrsToList (name: value: "${name}=${value}") dmsLayerVariables;
  };
}
