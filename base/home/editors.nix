{
  pkgs,
  inputs,
  ...
}: {
  # === Neovim ===
  # Mirrors the remote host layout: install the nightly overlay as a separate
  # package while `programs.neovim` keeps the nixpkgs default package.
  # No authored configuration is linked from outside this flake; personal
  # Neovim config is migrated separately.

  home.packages = [
    inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  programs.neovim = {
    enable = true;
    viAlias = true;
    vimAlias = true;
    defaultEditor = true;

    extraPackages = with pkgs; [
      gcc
      ripgrep
      fd
      tree-sitter
      emmylua-ls
      stylua
      wordnet
      shfmt
      shellcheck
    ];
  };
}
