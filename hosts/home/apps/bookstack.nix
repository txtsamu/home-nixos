{ config, ... }:
{
  services.bookstack = {
    enable = true;
    hostname = "bookstack.lan";
    dataDir = "/var/lib/bookstack";
    settings = {
      APP_URL = "https://book.ssamu.id";
      DB_HOST = "127.0.0.1";
      DB_PORT = 3306;
      DB_DATABASE = "bookstack";
      DB_USERNAME = "bookstack";
      DB_PASSWORD_FILE = config.age.secrets.bookstack-db-password.path;
      APP_KEY_FILE = config.age.secrets.bookstack-app-key.path;
    };
    nginx = {
      listen = [
        {
          addr = "127.0.0.1";
          port = 8082;
        }
      ];
      serverAliases = [ "book.ssamu.id" ];
    };
  };

  age.secrets.bookstack-db-password.owner = "bookstack";
  age.secrets.bookstack-app-key.owner = "bookstack";

  systemd.services.phpfpm-bookstack = {
    after = [ "mysql.service" ];
    wants = [ "mysql.service" ];
  };
}
