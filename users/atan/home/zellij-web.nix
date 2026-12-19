# Zellij web server for the `atan` user only.
#
# This is a per-user systemd service, so it runs with atan's Zellij data dir
# (web tokens persist there) and only ever serves atan's sessions. The TLS
# material is host-local state issued by this machine's mkcert CA; only the
# public rootCA.pem belongs in client trust stores -- never copy the server
# key or the CA key to a client machine.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  zellijBin = lib.getExe pkgs.zellij;
  tlsDir = "${config.home.homeDirectory}/.config/zellij";
  certFile = "${tlsDir}/nixos-x550jx.pem";
  keyFile = "${tlsDir}/nixos-x550jx-key.pem";
in
{
  home.packages = [ pkgs.zellij ];

  systemd.user.services.zellij-web = {
    Unit = {
      Description = "Zellij web server (HTTPS)";
      After = [ "network.target" ];
      # Stay inactive (rather than crash-looping) until the host-local
      # certificate has been generated.
      ConditionPathExists = [
        certFile
        keyFile
      ];
    };

    Service = {
      ExecStart = "${zellijBin} web --ip 0.0.0.0 --port 8082 --cert ${certFile} --key ${keyFile}";
      Restart = "on-failure";
      RestartSec = "5s";
    };

    Install.WantedBy = [ "default.target" ];
  };
}
