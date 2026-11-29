{lib}: directory: let
  entries =
    if builtins.pathExists directory
    then builtins.readDir directory
    else {};

  names =
    builtins.filter
    (name: entries.${name} == "regular" && lib.hasSuffix ".nix" name)
    (builtins.attrNames entries);
in
  map (name: directory + "/${name}") names
