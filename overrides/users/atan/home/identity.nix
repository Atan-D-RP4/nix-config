# User-specific Home Manager settings for the `atan` account.
#
# Auto-imported for this user on any registered host.
# `username` comes from the Home Manager module args.
{username, ...}: {
  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.05";

    file.".hushlogin".text = "";
  };

  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };
}
