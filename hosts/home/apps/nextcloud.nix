{
  config,
  lib,
  pkgs,
  ...
}:
{
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud34;
    hostName = "nextcloud.lan";
    home = "/var/lib/nextcloud";
    datadir = "/mnt/nextcloud/data";
    configureRedis = true;
    database.createLocally = false;
    maxUploadSize = "4G";
    extraApps = {
      inherit (config.services.nextcloud.package.packages.apps) notes;
    };
    extraAppsEnable = true;
    config = {
      dbtype = "pgsql";
      dbname = "nextcloud";
      dbuser = "nextcloud";
      dbhost = "/run/postgresql";
      dbpassFile = config.age.secrets.nextcloud-db-password.path;
      # NixOS 26.11 removed config.adminpassFile and automatic admin creation.
      # Migrated instance keeps existing users/instanceid/salt/secret in
      # /var/lib/nextcloud/config/config.php.
    };
    settings = {
      trusted_domains = lib.mkForce [
        "nextcloud.lan"
        "nc.ssamu.id"
        "127.0.0.1"
      ];
      trusted_proxies = [
        "127.0.0.1"
        "::1"
      ];
      overwriteprotocol = "https";
      "overwrite.cli.url" = "https://nc.ssamu.id";
      dbtableprefix = "oc_";
    };
  };

  # Match TrueNAS /mnt/nextcloud/data ownership (33:33 / www-data) without chowning NFS.
  users.users.nextcloud.uid = 33;
  users.groups.nextcloud.gid = 33;

  services.nginx.virtualHosts."nextcloud.lan" = {
    listen = [
      {
        addr = "127.0.0.1";
        port = 8081;
      }
    ];
    serverAliases = [ "nc.ssamu.id" ];
  };

  age.secrets.nextcloud-db-password.owner = "nextcloud";
  age.secrets.nextcloud-admin-password.owner = "nextcloud";

  systemd.services.phpfpm-nextcloud.unitConfig.RequiresMountsFor = [
    "/mnt/nextcloud"
    "/mnt/photos"
  ];
}
