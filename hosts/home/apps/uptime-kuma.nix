{ config, ... }:
{
  services.uptime-kuma = {
    enable = true;
    settings = {
      HOST = "127.0.0.1";
      PORT = "3001";
      UPTIME_KUMA_DB_TYPE = "mariadb";
      UPTIME_KUMA_DB_HOSTNAME = "127.0.0.1";
      UPTIME_KUMA_DB_PORT = "3306";
      UPTIME_KUMA_DB_NAME = "kuma";
      UPTIME_KUMA_DB_USERNAME = "kuma";
    };
  };

  systemd.services.uptime-kuma = {
    after = [ "mysql.service" ];
    wants = [ "mysql.service" ];
    serviceConfig = {
      EnvironmentFile = config.age.secrets.uptime-kuma-env.path;
      MemoryMax = "768M";
    };
  };
}
