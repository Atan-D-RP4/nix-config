# User-specific Home Manager settings for the `atan` account.
#
# Auto-imported for this user on any registered host.
# `username` comes from the Home Manager module args.
{ username, ... }: {
  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "26.11";

    file.".hushlogin".text = "";
  };

  # Apply further user-specific overrides here or in files beside this one, e.g.
  # overrides/users/atan/home/new_override.nix, which will be auto-imported by flake.nix.
}
