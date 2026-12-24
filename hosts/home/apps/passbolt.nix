{ config, ... }:
{
  virtualisation.quadlet.containers.passbolt = {
    containerConfig = {
      image = "docker.io/passbolt/passbolt@sha256:403314438b9e74ab3f45ebb1dc2f8d6129430a6e5d3cf7e8c1d0f6f2e8337a56";
      publishPorts = [ "127.0.0.1:8084:80" ];
      addHosts = [ "host.containers.internal:host-gateway" ];
      environments = {
        APP_FULL_BASE_URL = "https://vault.ssamu.id";
        DATASOURCES_DEFAULT_HOST = "host.containers.internal";
        DATASOURCES_DEFAULT_PORT = "3306";
        DATASOURCES_DEFAULT_DATABASE = "passbolt";
        DATASOURCES_DEFAULT_USERNAME = "passbolt";
        EMAIL_DEFAULT_FROM_NAME = "Passbolt";
        EMAIL_DEFAULT_FROM = "passbolt@ssamu.id";
        TZ = "Asia/Jakarta";
      };
      environmentFiles = [ config.age.secrets.passbolt-env.path ];
      volumes = [
        "/var/lib/passbolt/gpg:/etc/passbolt/gpg"
        "/var/lib/passbolt/jwt:/etc/passbolt/jwt"
      ];
    };
    unitConfig = {
      After = [ "mysql.service" ];
      Wants = [ "mysql.service" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "768M";
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/passbolt 0750 33 33 -"
    "d /var/lib/passbolt/gpg 0750 33 33 -"
    "d /var/lib/passbolt/jwt 0750 33 33 -"
  ];
}
