{
  config,
  lib,
  pkgs,
  ...
}:
{
  # === Local DNS resolver (Blocky) ===

  # NetworkManager must not overwrite /etc/resolv.conf; Blocky owns DNS.
  networking.networkmanager.dns = "none";
  networking.nameservers = [
    "127.0.0.1"
    "::1"
  ];

  services.blocky = {
    enable = true;

    settings = {
      # Bootstrap resolvers must not depend on Blocky itself.
      bootstrapDns = [
        "tcp+udp:9.9.9.9"
        "tcp+udp:1.1.1.1"
      ];

      upstreams = {
        groups.default = [
          "quic:9.9.9.9:853#dns.quad9.net"
          "quic:dns.quad9.net:853"
          "quic:unfiltered.adguard-dns.com:853"
          "quic:dns.nextdns.io:853"
        ];

        timeout = "5s";
        userAgent = "NixOS/Blocky";
      };

      # Local clients only. Do not expose this resolver to the LAN.
      ports.dns = [
        "127.0.0.1:53"
        "[::1]:53"
      ];

      blocking = {
        denylists = {
          # Adblocking
          ads = [ "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts" ];
          # Adult-site filter
          adult = [ "https://blocklistproject.github.io/Lists/porn.txt" ];
        };

        # Which categories apply to which clients. `kids-ipad` only takes
        # effect once a matching entry is added under blocking.clients.
        clientGroupsBlock = {
          default = [ "ads" ];
          kids-ipad = [
            "ads"
            "adult"
          ];
        };
      };

      caching = {
        minTime = "5m";
        maxTime = "30m";
        prefetching = true;
      };
    };
  };

  # Blocky needs a working network path before it starts resolving.
  systemd.services.blocky = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
  };
}
