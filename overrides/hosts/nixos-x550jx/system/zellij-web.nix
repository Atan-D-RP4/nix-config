{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Pass atan's Zellij web UI through the NixOS firewall. This alone is not
  # access control: Zellij still requires HTTPS and a per-user login token.
  networking.firewall.allowedTCPPorts = [ 8082 ];

  # Trust this host's mkcert CA in the system bundle so tools that verify TLS
  # against system roots (notably `zellij web --status`) accept the Zellij
  # web certificate. Only the public CA certificate is committed here; the
  # CA private key stays host-local under ~/.local/share/mkcert.
  security.pki.certificates = [
    (builtins.readFile ./mkcert-rootCA.pem)
  ];
}
