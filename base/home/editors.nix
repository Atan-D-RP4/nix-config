{ pkgs, neovim_nightly, ... }: {
  # === Neovim ===
  # `neovim_nightly` (see repoPkgsFor in flake.nix) pairs upstream's CI-built
  # unwrapped nightly with nixpkgs' wrapper.
  # Dotfiles owns init.vim and links the custom init.lua from its Neovim submodule.
  programs.neovim = {
    enable = true;
    package = neovim_nightly;
    # viAlias = true;
    # vimAlias = true;
    defaultEditor = true;
    # Don't claim ~/.config/nvim/init.lua; the dotfiles repo links the custom
    # file there, while HM passes provider settings through the wrapper.
    sideloadInitLua = true;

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
