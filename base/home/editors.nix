{
  pkgs,
  ...
}: {
  # === Neovim ===
  # The flake applies neovim-nightly-overlay globally, so `programs.neovim`
  # and the system `neovim` package both use the nightly build.
  # No authored configuration is linked from outside this flake; personal
  # Neovim config is migrated separately.

  programs.neovim = {
    enable = true;
    # viAlias = true;
    # vimAlias = true;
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
