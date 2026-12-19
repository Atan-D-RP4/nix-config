# Common Home Manager module shared by every user and host.
#
# This module defines shared defaults and imports direct base modules from
# base/home. User- and host-specific modules are imported by flake.nix.
{
  config,
  lib,
  ...
}:
let
  importNixFiles = import ./lib/import-nix-files.nix { inherit lib; };
in
{
  imports = importNixFiles ./base/home;

  xdg = {
    enable = true;
    userDirs = {
      enable = true;
      createDirectories = true;
    };
    mimeApps.enable = true;
    binHome = "${config.home.homeDirectory}/.local/bin";
  };

  home = {
    preferXdgDirectories = true;
    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      LANG = "en_GB.UTF-8";
      LC_MESSAGES = "C";
      MANPAGER = "nvim +Man!";
      MOZ_ENABLE_WAYLAND = "1";
    };
  };
}
