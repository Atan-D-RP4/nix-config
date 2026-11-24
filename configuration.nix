# Common NixOS system configuration shared across hosts.
#
# Host-specific settings live in hosts/<host>/configuration-override.nix and
# host hardware is imported separately by flake.nix. Keep this file portable.
{
  imports = [
    ./modules/system/base.nix
    ./modules/system/desktop.nix
    ./modules/system/dns.nix
    ./modules/system/performance.nix
  ];
}
