# Shared host database engines, localhost Nginx defaults, and Podman/Quadlet runtime.
# - PostgreSQL 16 (pinned explicitly) serves Forgejo + Nextcloud.
#   Immich runs its own isolated PostgreSQL 19 + vectorchord 1.5.0 via Quadlet.
# - MariaDB (11.8) serves BookStack, Passbolt, and Uptime Kuma (`kuma`).
# - Nginx (used by Nextcloud & BookStack modules) binds strictly to 127.0.0.1
#   so it never collides with Caddy on :80/:443.
{ config, pkgs, ... }:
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

  # Idempotently sync DB passwords & MariaDB container grants from agenix on
  # boot so a bare-metal reinstall needs zero manual SQL before apps start.
  systemd.services.databases-credentials-sync = {
    description = "Sync PostgreSQL and MariaDB app passwords/grants from agenix";
    after = [
      "postgresql.service"
      "mysql.service"
    ];
    wants = [
      "postgresql.service"
      "mysql.service"
    ];
    wantedBy = [ "multi-user.target" ];
    before = [
      "forgejo.service"
      "phpfpm-nextcloud.service"
      "phpfpm-bookstack.service"
      "passbolt.service"
      "uptime-kuma.service"
    ];
    path = [
      pkgs.postgresql_16
      pkgs.mariadb
      pkgs.util-linux
      pkgs.coreutils
      pkgs.gnused
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
            set -euo pipefail

            sync_pg() {
              local user="$1" file="$2" pw
              pw=$(tr -d '\r\n' < "$file")
              runuser -u postgres -- psql -v ON_ERROR_STOP=1 -v user="$user" -v pw="$pw" >/dev/null <<EOF
      ALTER ROLE :"user" WITH PASSWORD :'pw';
      EOF
            }

            sync_pg forgejo "${config.age.secrets.forgejo-db-password.path}"
            sync_pg nextcloud "${config.age.secrets.nextcloud-db-password.path}"

            sync_maria() {
              local user="$1" db="$2" file="$3" hosts="$4" pw esc q="'"
              pw=$(tr -d '\r\n' < "$file")
              esc=$(printf '%s' "$pw" | sed "s/$q/$q$q/g")
              for h in $hosts; do
                mariadb -e "
                  CREATE USER IF NOT EXISTS '$user'@'$h' IDENTIFIED BY '$esc';
                  ALTER USER '$user'@'$h' IDENTIFIED BY '$esc';
                  GRANT ALL PRIVILEGES ON \`$db\`.* TO '$user'@'$h';
                "
              done
            }

            sync_maria bookstack bookstack "${config.age.secrets.bookstack-db-password.path}" "localhost 127.0.0.1"
            sync_maria passbolt passbolt "${config.age.secrets.passbolt-db-password.path}" "localhost 127.0.0.1 10.88.%"
            sync_maria kuma kuma "${config.age.secrets.uptime-kuma-db-password.path}" "localhost 127.0.0.1"
            mariadb -e "FLUSH PRIVILEGES;"
    '';
  };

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
