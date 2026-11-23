{username, ...}: {
  imports = [
    ../../modules/home/shell.nix
    ../../modules/home/editors.nix
    ../../modules/home/terminals.nix
    ../../modules/home/dev.nix
    ../../modules/home/dotfiles.nix
    ../../modules/home/desktop.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";

    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };

    file.".hushlogin".text = "";
  };

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
}
