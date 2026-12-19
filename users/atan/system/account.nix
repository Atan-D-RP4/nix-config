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
    # Leave this unset for NixOS's POSIX Bash default; interactive SSH TTYs
    # hand off to Fish through the Home Manager shell module.
  };
}
