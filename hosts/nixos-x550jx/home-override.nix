# Host-specific Home Manager override for `nixos-x550jx`.
#
# Imported alongside nix/home.nix and users/<name>.nix. Nix module import order
# does not set override precedence; use lib.mkForce for a scalar setting that
# must replace a common or user definition. Keep this empty until the host
# needs a Home Manager setting that is not portable to other machines.
{...}: {
  # Host-only Home Manager settings go here, for example:
  #
  # home.sessionVariables.HOST_TAG = "nixos-x550jx";
}
