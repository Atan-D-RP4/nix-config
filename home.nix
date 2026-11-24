# Common Home Manager module shared by every user and host.
#
# This module only aggregates the feature modules under modules/home. It is
# imported before the user override (users/<name>.nix) and the host override
# (hosts/<host>/home-override.nix), so both can add to or replace these
# settings.
{...}: {
  imports = [
    ./modules/home/shell.nix
    ./modules/home/editors.nix
    ./modules/home/terminals.nix
    ./modules/home/dev.nix
    ./modules/home/dotfiles.nix
    ./modules/home/desktop.nix
  ];
}
