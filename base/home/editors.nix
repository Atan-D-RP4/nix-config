{ pkgs, ... }: {
  # === Neovim ===
  # The flake applies neovim-nightly-overlay globally, so `programs.neovim`
  # and the system `neovim` package both use the nightly build.
  # Dotfiles owns init.vim and links the custom init.lua from its Neovim submodule.
  programs.neovim = {
    enable = true;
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
