# This modules requires the Lanzaboote flake is setup
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.boot.custom.secureboot;
in
{
  options.boot.custom.secureboot = {
    enable = lib.mkEnableOption "UEFI Secure Boot using Lanzaboote";

    pkiBundle = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/sbctl";
      description = "Directory where Secure Boot keys and database certificates are stored.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.sbctl ];

    # Lanzaboote provides its own systemd-boot binary
    boot.loader.systemd-boot.enable = lib.mkForce false;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = cfg.pkiBundle;
    };
  };
}
