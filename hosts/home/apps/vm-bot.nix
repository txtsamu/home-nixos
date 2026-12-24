{ config, pkgs, ... }:
{
  systemd.services.vm-bot = {
    description = "Proxmox VM bot and Uptime Kuma metrics reporter";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    environment = {
      PVE_URL = "https://192.168.50.30:8006";
      PVE_NODE = "px1";
      PVE_VMID = "100";
      VM_NAME = "tiny11";
      PVE_CERT_FINGERPRINT = "6A:91:AD:66:56:60:1C:27:63:DF:70:80:D8:6A:F6:E1:5D:A6:29:B2:57:4B:FE:B4:DF:6A:37:F8:91:53:BA:7A";
      KUMA_METRICS_URL = "http://127.0.0.1:3001/metrics";
      KUMA_UI_URL = "https://uptime.lan";
    };
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.nodejs_22}/bin/node /opt/vm-bot/dist/main.js";
      WorkingDirectory = "/opt/vm-bot";
      EnvironmentFile = config.age.secrets.vm-bot-env.path;
      DynamicUser = true;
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
