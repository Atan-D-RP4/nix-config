{
  config,
  pkgs,
  lib,
  ...
}: {
  # === Portable system baseline ===

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  nixpkgs.config.allowUnfree = true;

  networking.networkmanager.enable = true;

  # SSH is used for remote deployment (nixos-rebuild --target-host/--build-host).
  services.openssh.enable = true;

  programs.fish.enable = true;
  programs.starship.enable = true;

  virtualisation.docker.enable = true;

  environment.systemPackages = with pkgs; [
    vim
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
