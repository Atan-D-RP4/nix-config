# Common NixOS system base configuration shared across hosts.
#
# Host-specific settings live under overrides/hosts/<host>/system/; host
# hardware is imported separately by the flake.
{
  pkgs,
  lib,
  ...
}:
let
  importNixFiles = import ./lib/import-nix-files.nix { inherit lib; };
in
{
  imports = importNixFiles ./base/system;

  nix = {
    # Use a separate configuration file for the GitHub token, so it can be
    # managed by a different tool (e.g. pass) and not be checked into the
    # repo. The file is expected to contain a single line with the token.
    extraOptions = "!include /etc/nix/github-token.conf";
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      substituters = [
        # Nix Binary cache.
        "https://cache.nixos.org/"
      ];

      trusted-public-keys = [
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;

  networking.networkmanager.enable = true;

  # SSH is used for remote deployment (nixos-rebuild --target-host/--build-host).
  services.openssh.enable = true;

  services.tailscale.enable = true;

  programs.fish.enable = true;
  programs.starship.enable = true;

  environment.systemPackages = with pkgs; [
    wget
    curl
    git

    unzip
    zip
    p7zip

    ripgrep
    neovim
    fd
    btop
    lsof
    tree
    jq
    yq-go
  ];

  environment.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    PAGER = "less";
    LESS = "-R -S -i --save-marks -x4";

    MESA_SHADER_CACHE_MAX_SIZE = "12G";
  };

  # Kanata is a system service: it needs /dev/uinput and the input group,
  # which a user service cannot reliably own. Keep its keymap beside this
  # shared configuration so every host uses the same layout.
  hardware.uinput.enable = true;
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
}
