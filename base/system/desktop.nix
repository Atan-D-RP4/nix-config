{pkgs, ...}: {
  # === Desktop baseline (Wayland) ===

  # Trackpad support
  services.libinput.enable = true;

  # Let the graphical session access the touchpad (deployed-host parity).
  services.udev.extraRules = ''
    SUBSYSTEM=="input", ATTRS{name}=="*Touchpad*", TAG+="uaccess"
  '';

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # The deployed host runs PipeWire instead of PulseAudio.  PulseAudio is
  # disabled to avoid conflicts with PipeWire's PulseAudio emulation.
  services.pulseaudio.enable = false;

  # Enabling PipeWire also enables WirePlumber as its user-session manager.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;

    extraConfig.pipewire."92-low-latency" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.allowed-rates" = [ 48000 ];
        "default.clock.quantum" = 256;
        "default.clock.min-quantum" = 64;
        "default.clock.max-quantum" = 1024;
      };
    };
  };

  security.rtkit.enable = true; # Enable rtkit for real-time scheduling of audio threads (e.g. PipeWire, JACK, etc.).
  security.polkit.enable = true; # Enable polkit for privilege escalation in GUI apps (e.g. printing, mounting, etc.).

  services.thermald.enable = pkgs.stdenv.hostPlatform.isx86; # Enable thermald on x86 hosts for CPU thermal management.
  services.power-profiles-daemon.enable = true; # Enable power-profiles-daemon for CPU frequency scaling and power management.
  services.upower.enable = true; # Enable UPower for battery and power management.
  services.fwupd.enable = true; # Enable firmware updates for supported devices (e.g. ThinkPad, Dell, etc.).
  services.printing.enable = true; # Enable CUPS and the systemd service for it.
  services.udisks2.enable = true; # Automounting and device management.

  # GNOME portal backend for screencasting; GTK for the file chooser.
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
  };

  fonts.packages = with pkgs; [
    maple-mono.truetype
    maple-mono.NF-unhinted
    maple-mono.CN
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
    corefonts
  ];

  programs.thunar.enable = true;
  services.tumbler.enable = true;
  services.gvfs.enable = true;

  # OnlyOffice uses the Microsoft core fonts; allow just that unfree package.
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (pkgs.lib.getName pkg) [ "corefonts" ];

  environment.sessionVariables = {
    NIX_PAGER = "nvim +Man!";

    TERMINAL = "kitty";
    BROWSER = "zen-beta";
  };

  environment.systemPackages = with pkgs; [
    neovim
    kitty
    zellij
    udiskie
    easyeffects
    mpv
    zathura
    imv
    ripgrep
    fd
    ffmpeg
    fastfetch
    mesa-demos
  ];
}
