# User-specific Home Manager settings for the `atan` account.
#
# Imported alongside nix/home.nix and the selected host's home override.
# `username` comes from the Home Manager module args.
{username, ...}: {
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
