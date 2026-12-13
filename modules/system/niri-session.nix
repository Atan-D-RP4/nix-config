{
  inputs,
  pkgs,
  ...
}:
let
  lua = pkgs.luajitPackages;
in
{
  imports = [ inputs.dms-greeter.nixosModules.default ];

  # Register Niri as a system session so the greeter offers it.
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  # The upstream greeter module manages greetd and starts Niri.
  programs.dms-greeter = {
    enable = true;
    compositor.name = "niri";
  };

  # Preserve the PATH imported by niri-session for the Niri user service.
  systemd.user.services.niri.enableDefaultPath = false;

  xdg.portal.config.niri = {
    default = [
      "gnome"
      "gtk"
    ];
    "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
  };

  # The machine-local Niri config uses app2unit and Lua IPC scripts.
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    LUA_PATH = "${lua.dkjson}/share/lua/5.1/?.lua;${lua.dkjson}/share/lua/5.1/?/init.lua;;";
    LUA_CPATH = "${lua.luv}/lib/lua/5.1/?.so;;";
  };

  environment.systemPackages = with pkgs; [
    xwayland-satellite
    app2unit
    luajit
  ];
}
