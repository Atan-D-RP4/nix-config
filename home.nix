# Common Home Manager module shared by every user and host.
#
# This module defines shared defaults and imports direct base modules from
# base/home. User and host overrides are imported by flake.nix.
{
  config,
  lib,
  ...
}: let
  importNixFiles = import ./lib/import-nix-files.nix {inherit lib;};
in {
  imports = importNixFiles ./base/home;

  xdg.enable = true;
  home.preferXdgDirectories = true;
  xdg.binHome = "${config.home.homeDirectory}/.local/bin";

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    LANG = "en_GB.UTF-8";
    LC_MESSAGES = "C";
    MANPAGER = "nvim +Man!";
  };
}
