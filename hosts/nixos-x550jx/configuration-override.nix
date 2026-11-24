{
  config,
  lib,
  pkgs,
  userNames,
  ...
}: {
  # Kanata is a system service: it needs /dev/uinput and the input group,
  # which a user service cannot reliably own.  The keymap lives beside this
  # file (`./kanata.kbd`) so the nix tree is self-contained; the defcfg is
  # supplied through extraDefCfg rather than duplicated in the keymap.
  services.kanata = {
    enable = true;
    keyboards.default = {
      config = builtins.readFile ./kanata.kbd;
      # Omit the (defcfg ...) call in the config
      extraDefCfg = ''
        process-unmapped-keys yes
        concurrent-tap-hold yes
        sequence-input-mode hidden-suppressed
        override-release-on-activation yes
        delegate-to-first-layer yes
        alias-to-trigger-on-load hrw
      '';
    };
  };

  system.stateVersion = "26.05";

  networking.hostName = "nixos-x550jx";

  # The deployed host runs wpa_supplicant alongside NetworkManager.
  networking.wireless.enable = true;

  time.timeZone = "Asia/Kolkata";
  i18n.defaultLocale = "en_US.UTF-8";

  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
    # Do not also set useXkbConfig = true with an explicit keyMap.
  };

  # UEFI + GRUB. Secure Boot is intentionally not configured.
  boot.loader = {
    systemd-boot.enable = false;

    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };

    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      copyKernels = true;
      configurationLimit = 10;
    };

    timeout = 5;
  };

  # The xserver setting does not mean we're now using X11. It's jush historical
  # Nix convention.
  services.xserver.videoDrivers = ["nvidia"];

  # Btrfs mount options are layered on the generated device/subvolume entries.
  # Compression is set on the root mount; all these subvolumes share one Btrfs FS.
  fileSystems = {
    "/" = {
      options = ["compress=zstd:5" "noatime"];
    };

    "/home".options = ["noatime"];
    "/home/.snapshots".options = ["noatime"];
    "/nix".options = ["noatime"];
    "/swap".options = ["noatime"];

    # Replace the generated FAT mask options with restrictive permissions.
    "/boot".options = lib.mkForce ["fmask=0077" "dmask=0077"];
  };

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = ["/"];
  };

  services.fstrim.enable = true;

  # Btrfs swapfile. This workaround is needed by the pinned NixOS 26.05
  # swap submodule revision used in this installation: label is read even
  # when a device path is supplied. Force the real device path so it wins
  # over the derived /dev/disk/by-label path.
  swapDevices = lib.mkForce [
    {
      label = "swapfile";
      device = lib.mkForce "/swap/swapfile";
      size = 8 * 1024;
      priority = 10;
    }
  ];

  # Resume from the same device as the root filesystem, so a fresh install
  # with a new filesystem UUID does not need a hand-edited UUID here.  The
  # swapfile offset is still host-specific (see README).
  boot.resumeDevice = config.fileSystems."/".device;
  boot.kernelParams = ["resume_offset=533760"];

  # zswap uses the disk-backed swapfile as its backing swap area.
  # maxPoolPercent is a percentage of RAM, not an 8 GiB pool size.
  boot.zswap = {
    enable = true;
    compressor = "lz4";
    maxPoolPercent = 30;
    zpool = "zsmalloc";
    shrinkerEnabled = true;
    acceptThresholdPercent = 90;
  };

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  # This host uses an NVIDIA GTX 950M, a Maxwell GPU.
  hardware.nvidia = {
    # GTX 950M is Maxwell. Open kernel modules require Turing
    # or newer, so use the proprietary module.
    open = false;

    # Last driver series supporting Maxwell.
    branch = "legacy_580";

    modesetting.enable = true;

    # Preserve VRAM across suspend/resume.
    powerManagement.enable = true;

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };

      intelBusId = "PCI:0@0:2:0";
      nvidiaBusId = "PCI:1@0:0:0";
    };
  };

  # Snapper is configured for /home only. Keep this as one configs.home block.
  services.snapper = {
    snapshotInterval = "hourly";
    persistentTimer = true;
    cleanupInterval = "1d";

    configs.home = {
      SUBVOLUME = "/home";
      FSTYPE = "btrfs";
      ALLOW_USERS = userNames;

      TIMELINE_CREATE = true;
      TIMELINE_CLEANUP = true;
      TIMELINE_LIMIT_HOURLY = 12;
      TIMELINE_LIMIT_DAILY = 7;
      TIMELINE_LIMIT_WEEKLY = 4;
      TIMELINE_LIMIT_MONTHLY = 3;
      TIMELINE_LIMIT_YEARLY = 0;
    };
  };

  users.users.atan = {
    isNormalUser = true;
    description = "Atan";
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "video"
      "audio"
      "input"
      "uinput"
    ];
    shell = pkgs.fish;
  };

  environment.systemPackages = with pkgs; [
    btrfs-progs
    pciutils
    usbutils
    lm_sensors
    wget
    curl
    git
  ];
}
