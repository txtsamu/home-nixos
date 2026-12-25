# Declarative automated backups for `home` -> TrueNAS SFTP (192.168.50.10).
# Schedule (Asia/Jakarta):
#   02:00  Immich built-in DB dump -> /mnt/immich-upload/backups (TrueNAS NFS)
#   02:30  postgresqlBackup (forgejo, nextcloud) -> /var/backups/postgresql
#   02:45  mysqlBackup (bookstack, passbolt, kuma) -> /var/backups/mysql
#   02:50  sqlite-backup (memos, gowa) -> /var/backups/sqlite
#   03:15  restic-backups-nas -> sftp:moo@192.168.50.10:/mnt/data/backups/home-restic
{ config, pkgs, ... }:
{
  services.postgresqlBackup = {
    enable = true;
    databases = [
      "forgejo"
      "nextcloud"
    ];
    location = "/var/backups/postgresql";
    startAt = "*-*-* 02:30:00";
  };

  services.mysqlBackup = {
    enable = true;
    singleTransaction = true;
    databases = [
      "bookstack"
      "passbolt"
      "kuma"
    ];
    location = "/var/backups/mysql";
    calendar = "*-*-* 02:45:00";
  };

  systemd.services.sqlite-backup = {
    description = "Atomic SQLite backups for Memos and Gowa";
    path = [
      pkgs.sqlite
      pkgs.coreutils
    ];
    serviceConfig = {
      Type = "oneshot";
      UMask = "0077";
    };
    script = ''
      install -d -m 0700 /var/backups/sqlite
      if [ -f /var/lib/memos/memos_prod.db ]; then
        sqlite3 /var/lib/memos/memos_prod.db ".backup '/var/backups/sqlite/memos.db.tmp'"
        mv /var/backups/sqlite/memos.db.tmp /var/backups/sqlite/memos.db
      fi
      if [ -d /var/lib/gowa/storages ]; then
        for db in /var/lib/gowa/storages/*.db; do
          [ -f "$db" ] || continue
          base=$(basename "$db")
          sqlite3 "$db" ".backup '/var/backups/sqlite/gowa-$base.tmp'"
          mv "/var/backups/sqlite/gowa-$base.tmp" "/var/backups/sqlite/gowa-$base"
        done
      fi
    '';
  };

  systemd.timers.sqlite-backup = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 02:50:00";
      Persistent = true;
    };
  };

  services.restic.backups.nas = {
    repository = "sftp:moo@192.168.50.10:/mnt/data/backups/home-restic";
    passwordFile = config.age.secrets.restic-password.path;
    initialize = true;
    extraOptions = [
      "sftp.command='${pkgs.openssh}/bin/ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -i ${config.age.secrets.restic-ssh-key.path} moo@192.168.50.10 -s sftp'"
    ];
    paths = [
      "/var/backups/postgresql"
      "/var/backups/mysql"
      "/var/backups/sqlite"
      "/var/lib/forgejo"
      "/var/lib/nextcloud"
      "/var/lib/bookstack"
      "/var/lib/couchdb"
      "/var/lib/memos"
      "/var/lib/memogram"
      "/var/lib/passbolt"
      "/var/lib/gowa"
      "/var/lib/arcane"
      # DynamicUser services live under /var/lib/private/*; /var/lib/<name> is
      # only a symlink and Restic does not follow symlinks.
      "/var/lib/private/uptime-kuma"
      "/var/lib/private/perses"
      "/var/lib/private/victoriametrics"
      "/var/lib/private/technitium-dns-server"
      "/opt/tiktok-bot"
      "/opt/vm-bot"
      "/srv/nouride"
      "/usr/local/lib/nouride-run"
      "/usr/local/bin"
      "/root/.hermes"
      "/root/hermes-mcp-servers"
      "/root/gowa-archive"
      "/root/hermes-workspace"
      "/root/.ssh"
      "/root/.gitconfig"
    ];
    exclude = [
      "/root/.hermes/cache"
      "/var/lib/private/victoriametrics/tmp"
      "/srv/nouride/.nouride/tool-output"
      "*.sock"
    ];
    timerConfig = {
      OnCalendar = "*-*-* 03:15:00";
      Persistent = true;
    };
    pruneOpts = [
      "--keep-daily 14"
      "--keep-weekly 8"
      "--keep-monthly 6"
    ];
    checkOpts = [
      "--read-data-subset=5%"
    ];
  };
}
