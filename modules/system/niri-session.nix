{
  pkgs,
  nyx_pkgs_unstable,
  ...
}:
let
  lua = pkgs.luajitPackages;
  dmsLayerVariables = {
    DMS_DANKBAR_LAYER = "overlay";
    DMS_POPOUT_LAYER = "overlay";
    DMS_MODAL_LAYER = "overlay";
    DMS_OSD_LAYER = "overlay";
    DMS_NOTIFICATION_LAYER = "overlay";
  };
in
{
  # Register Niri as a system session so the greeter offers it.
  programs.niri = {
    enable = true;
    useNautilus = false;
    # Chaotic Nyx's rolling niri_git instead of nixpkgs' stable niri, taken
    # from the `nyx_pkgs_unstable` package set (see repoPkgsFor in flake.nix).
    # That set is built on the nixpkgs-unstable revision Nyx's CI built
    # against, so the derivation matches nyx-cache.chaotic.cx (configured in
    # configuration.nix) and is substituted rather than built locally.
    package = nyx_pkgs_unstable.niri_git;
  };

  # NixOS 26.11 ships the upstream Dux modules. The native greeter module
  # manages greetd and starts Niri inside the greeter session.
  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
  };

  # The pre-native greeter ran greetd as a different user ("greeter") and
  # left files under /var/lib/dms-greeter/.cache that user owns. The native
  # module only claims the top directory for "dms-greeter", so recursively
  # hand over the whole tree — otherwise the greeter (now uid 999) cannot
  # extract its embedded UI into .cache and fails to launch.
  systemd.tmpfiles.settings."10-dms-greeter"."/var/lib/dms-greeter".Z = {
    user = "dms-greeter";
    group = "dms-greeter";
    mode = "0750";
  };

  # The native shell module installs `pkgs.dux-shell`, which substitutes from
  # cache.nixos.org; the dux-shell flake input pointed at the same version but
  # produced cache-miss derivations (its deps were built locally).
  programs.dux-shell = {
    enable = true;
    systemd = {
      enable = true;
      target = "niri.service";
    };
  };

  # Keep DMS tied to Niri sessions and share the layer choices with the unit.
  systemd.user.services.dms = {
    unitConfig.ConditionEnvironment = "NIRI_SOCKET";
    serviceConfig.Environment = pkgs.lib.mapAttrsToList (
      name: value: "${name}=${value}"
    ) dmsLayerVariables;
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
