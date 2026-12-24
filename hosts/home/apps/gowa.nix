{ ... }:
{
  systemd.tmpfiles.rules = [
    "d /var/lib/gowa 0755 - - -"
    "d /var/lib/gowa/storages 0755 - - -"
    "d /var/lib/gowa/statics 0755 - - -"
  ];

  virtualisation.quadlet.containers.gowa = {
    containerConfig = {
      image = "docker.io/aldinokemal2104/go-whatsapp-web-multidevice@sha256:caec634771e3a60b55f0651a70594593d63fb9ae751492260608b81ee4fd4abf";
      publishPorts = [ "127.0.0.1:3002:3000" ];
      environments = {
        APP_PORT = "3000";
        APP_HOST = "0.0.0.0";
        APP_OS = "GOWA";
        TZ = "Asia/Jakarta";
        APP_TRUSTED_PROXIES = "0.0.0.0/0";
        WHATSAPP_AUTO_DOWNLOAD_MEDIA = "false";
        APP_ALLOW_UNAUTHENTICATED = "true";
      };
      volumes = [
        "/var/lib/gowa/storages:/app/storages"
        "/var/lib/gowa/statics:/app/statics"
      ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "512M";
    };
  };
}
