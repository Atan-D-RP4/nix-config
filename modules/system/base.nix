{
  config,
  pkgs,
  lib,
  ...
}: {
  # === Portable system baseline ===

  nix.settings = {
    experimental-features = ["nix-command" "flakes"];
    auto-optimise-store = true;
    substituters = [
      "https://cache.lantian.pub/lantian"
      "https://cache.nixos.org/"
    ];

    trusted-public-keys = [
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    ];
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest;

  networking.networkmanager.enable = true;

  # SSH is used for remote deployment (nixos-rebuild --target-host/--build-host).
  services.openssh.enable = true;

  programs.fish.enable = true;
  programs.starship.enable = true;

  virtualisation.docker.enable = true;

  environment.systemPackages = with pkgs; [
    neovim
    wget
    curl
    git
    unzip
    zip
    p7zip
    ripgrep
    fd
    htop
    bottom
    lsof
    tree
    jq
    yq-go
  ];

  environment.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    PAGER = "less";
    LESS = "-R";
  };
}
