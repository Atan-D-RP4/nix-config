{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  lua = pkgs.luajitPackages;
in {
  # === Desktop baseline (Wayland / niri / DMS) ===

  programs.niri.enable = true;
  programs.niri.useNautilus = false;

  programs.dms-shell.enable = true;

  # Use the same DMS build as the deployed host (the flake pins the stable
  # branch; nixpkgs' dms-shell can lag behind).
  programs.dms-shell.package = inputs.dms.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # The NixOS dms.service is the Nix-owned launcher for DMS.  The niri config
  # used to be authored here and started DMS through app2unit; that config is
  # no longer owned by nix, so a machine-local niri config may still launch
  # DMS as well.  If it does, DMS can start twice in the session; the Nix side
  # cannot detect or suppress that override, so this remains an explicit
  # caveat rather than a guarantee.
  programs.dms-shell.systemd.enable = true;

  # Layer-shell hints for the DMS surfaces.  Set on the user unit so the
  # systemd-managed instance gets them, and (below) in the session so other
  # launchers inherit the same values.
  systemd.user.services.dms.environment = {
    DMS_DANKBAR_LAYER = "overlay";
    DMS_POPOUT_LAYER = "overlay";
    DMS_MODAL_LAYER = "overlay";
    DMS_OSD_LAYER = "overlay";
    DMS_NOTIFICATION_LAYER = "overlay";
  };

  # The native DMS Greeter module (from the dms-greeter flake) manages
  # greetd. Do not add a separate services.greetd/tuigreet session alongside
  # it.
  programs.dms-greeter = {
    enable = true;
    compositor.name = "niri";
  };

  # Preserve the PATH imported by niri-session for the Niri user service.
  systemd.user.services.niri.enableDefaultPath = false;

  services.libinput.enable = true;

  # Let the graphical session access the touchpad (deployed-host parity).
  services.udev.extraRules = ''
    SUBSYSTEM=="input", ATTRS{name}=="*Touchpad*", TAG+="uaccess"
  '';

  # Kernel module + udev rule + uinput group for the system-wide kanata
  # service configured in hosts/nixos-x550jx/configuration.nix.
  hardware.uinput.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  security.rtkit.enable = true;
  security.polkit.enable = true;

  services.thermald.enable = pkgs.stdenv.hostPlatform.isx86;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.fwupd.enable = true;
  services.printing.enable = true;
  services.udisks2.enable = true;

  # GNOME portal backend for screencasting; GTK for the file chooser.
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];

    config.niri = {
      default = [
        "gnome"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = ["gtk"];
    };
  };

  fonts.packages = with pkgs; [
    maple-mono.truetype
    maple-mono.NF-unhinted
    maple-mono.CN
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
  ];

  programs.thunar.enable = true;
  services.tumbler.enable = true;
  services.gvfs.enable = true;

  # niri's init.kdl uses app2unit to launch apps and its Lua IPC scripts need
  # luajit + dkjson + luv. Portals are systemd units on NixOS, so the niri
  # config guards the Arch-only /usr/lib spawns.
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    NIX_PAGER = "nvim +Man!";

    TERMINAL = "kitty";
    BROWSER = "zen-beta";

    # The niri config is machine-local now; its Lua IPC scripts need luajit +
    # dkjson + luv.  Portals are systemd units on NixOS, so any Arch-only
    # /usr/lib spawns must be guarded in that config.
    LUA_PATH = "${lua.dkjson}/share/lua/5.1/?.lua;${lua.dkjson}/share/lua/5.1/?/init.lua;;";
    LUA_CPATH = "${lua.luv}/lib/lua/5.1/?.so;;";
  };

  environment.systemPackages = with pkgs; [
    neovim
    kitty
    zellij
    xwayland-satellite
    app2unit
    luajit
    udiskie
    easyeffects
    mpv
    zathura
    imv
    ripgrep
    fd
    ffmpeg
    btop
    fastfetch
    mesa-demos
  ];
}
