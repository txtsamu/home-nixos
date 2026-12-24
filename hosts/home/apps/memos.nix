{ config, pkgs, ... }:
{
  systemd.tmpfiles.rules = [
    "d /var/lib/memos 0750 10001 10001 -"
    "d /var/lib/memogram 0750 memogram memogram -"
  ];

  users.users.memogram = {
    isSystemUser = true;
    group = "memogram";
  };
  users.groups.memogram = { };

  virtualisation.quadlet.containers.memos = {
    containerConfig = {
      image = "docker.io/neosmemo/memos@sha256:087e7dc6b76b31fcd1107a5767398b2a310ced209adb791efd8760c745dc8034";
      publishPorts = [ "127.0.0.1:5230:5230" ];
      environments = {
        TZ = "Asia/Jakarta";
      };
      volumes = [ "/var/lib/memos:/var/opt/memos" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "512M";
    };
  };

  systemd.services.memogram = {
    description = "Memogram Telegram bot for Memos";
    after = [
      "network-online.target"
      "memos.service"
    ];
    wants = [
      "network-online.target"
      "memos.service"
    ];
    wantedBy = [ "multi-user.target" ];
    environment = {
      SERVER_ADDR = "http://127.0.0.1:5230";
      DATA = "/var/lib/memogram/data.txt";
    };
    serviceConfig = {
      User = "memogram";
      Group = "memogram";
      ExecStart = "${pkgs.memogram}/bin/memogram";
      EnvironmentFile = config.age.secrets.memogram-env.path;
      ReadWritePaths = [ "/var/lib/memogram" ];
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      MemoryMax = "128M";
      Restart = "always";
      RestartSec = 5;
    };
  };
}
