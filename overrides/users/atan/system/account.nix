{
  users.users.atan = {
    isNormalUser = true;
    description = "Atan";
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "video"
      "audio"
      "input"
      "uinput"
    ];
    # Don't set the login shell to a Non-POSIX shell, since that tends to break
    # things.
    # shell = pkgs.fish;
  };
}
