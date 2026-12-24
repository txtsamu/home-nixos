{
  config,
  lib,
  pkgs,
  ...
}:
{
  services.forgejo = {
    enable = true;
    package = pkgs.forgejo;
    stateDir = "/var/lib/forgejo";
    database = {
      type = "postgres";
      createDatabase = false;
      socket = "/run/postgresql";
      name = "forgejo";
      user = "forgejo";
      passwordFile = config.age.secrets.forgejo-db-password.path;
    };
    secrets = {
      security = {
        INTERNAL_TOKEN = lib.mkForce config.age.secrets.forgejo-internal-token.path;
      };
      oauth2 = {
        JWT_SECRET = lib.mkForce config.age.secrets.forgejo-jwt-secret.path;
      };
    };
    settings = {
      server = {
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = 3500;
        DOMAIN = "git.ssamu.id";
        ROOT_URL = "https://git.ssamu.id/";
        START_SSH_SERVER = true;
        SSH_DOMAIN = "git.ssamu.id";
        SSH_PORT = 2223;
        SSH_LISTEN_PORT = 2223;
      };
      service = {
        DISABLE_REGISTRATION = true;
        REQUIRE_SIGNIN_VIEW = false;
      };
      migrations = {
        ALLOWED_DOMAINS = "github.com,*.github.com,gitlab.com,*.gitlab.com,gitea.com,*.gitea.com,codeberg.org,*.codeberg.org,git.sr.ht,bitbucket.org";
      };
      security = {
        INSTALL_LOCK = true;
      };
      mailer = {
        ENABLED = false;
      };
    };
  };

  age.secrets.forgejo-db-password.owner = "forgejo";
  age.secrets.forgejo-internal-token.owner = "forgejo";
  age.secrets.forgejo-jwt-secret.owner = "forgejo";

  networking.firewall.allowedTCPPorts = [ 2223 ];

  systemd.services.forgejo = {
    after = [ "postgresql.service" ];
    wants = [ "postgresql.service" ];
    serviceConfig.MemoryMax = "1G";
  };
}
