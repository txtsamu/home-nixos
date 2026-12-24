# Shared host database engines, localhost Nginx defaults, and Podman/Quadlet runtime.
# - PostgreSQL 16 (pinned explicitly) serves Forgejo + Nextcloud.
#   Immich runs its own isolated PostgreSQL 19 + vectorchord 1.5.0 via Quadlet.
# - MariaDB (11.8) serves BookStack, Passbolt, and Uptime Kuma (`kuma`).
# - Nginx (used by Nextcloud & BookStack modules) binds strictly to 127.0.0.1
#   so it never collides with Caddy on :80/:443.
{ pkgs, ... }:
{
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_16;
    ensureDatabases = [
      "forgejo"
      "nextcloud"
    ];
    ensureUsers = [
      {
        name = "forgejo";
        ensureDBOwnership = true;
      }
      {
        name = "nextcloud";
        ensureDBOwnership = true;
      }
    ];
  };

  services.mysql = {
    enable = true;
    package = pkgs.mariadb;
    ensureDatabases = [
      "bookstack"
      "passbolt"
      "kuma"
    ];
    ensureUsers = [
      {
        name = "bookstack";
        ensurePermissions = {
          "bookstack.*" = "ALL PRIVILEGES";
        };
      }
      {
        name = "passbolt";
        ensurePermissions = {
          "passbolt.*" = "ALL PRIVILEGES";
        };
      }
      {
        name = "kuma";
        ensurePermissions = {
          "kuma.*" = "ALL PRIVILEGES";
        };
      }
    ];
    settings.mysqld = {
      # Bind 0.0.0.0 so Podman containers (Passbolt) reach MariaDB on podman0;
      # NixOS firewall blocks TCP 3306 on eth0.
      bind-address = "0.0.0.0";
      character-set-server = "utf8mb4";
      collation-server = "utf8mb4_unicode_ci";
    };
  };

  networking.firewall.interfaces."podman+".allowedTCPPorts = [ 3306 ];

  # Ensure Nginx never steals :80/:443 from Caddy when PHP apps enable it.
  services.nginx = {
    defaultHTTPListenPort = 8081;
    defaultListenAddresses = [ "127.0.0.1" ];
  };

  virtualisation.podman = {
    enable = true;
    autoPrune.enable = true;
    # Technitium DNS binds 0.0.0.0:53 on this host, so aardvark-dns cannot bind
    # 10.88.0.1:53. Standalone containers need no internal DNS, and multi-container
    # stacks (Immich) use a shared Podman Pod (localhost).
    defaultNetwork.settings.dns_enabled = false;
  };
  virtualisation.quadlet.enable = true;
}
