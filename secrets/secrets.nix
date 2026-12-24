let
  home = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICuMl1a2ZkqmctvGNjASFAYSzrSWyDWwxcCBdF51lnXn";
  recovery = "age1ttah86f7zxkfyeuvtsyys48vu5dg58nk3d3v5ycku534uu73kgdq6ekm3v";
  all = [
    home
    recovery
  ];
in
{
  "cloudflare-tunnel-credentials.age".publicKeys = all;
  "technitium-admin-password.age".publicKeys = all;
  "proxmox-mcp-config.age".publicKeys = all;
  "camofox-api-key.age".publicKeys = all;
  "restic-password.age".publicKeys = all;
  "restic-ssh-key.age".publicKeys = all;
  "vm-bot-env.age".publicKeys = all;
  "telegram-bot-token.age".publicKeys = all;
  "memogram-env.age".publicKeys = all;
  "copyparty-env.age".publicKeys = all;
  "copyparty-password.age".publicKeys = all;
  "couchdb-10-obsidian-ini.age".publicKeys = all;
  "cekping-env.age".publicKeys = all;
  "bookstack-db-password.age".publicKeys = all;
  "bookstack-app-key.age".publicKeys = all;
  "passbolt-env.age".publicKeys = all;
  "passbolt-db-password.age".publicKeys = all;
  "forgejo-db-password.age".publicKeys = all;
  "forgejo-internal-token.age".publicKeys = all;
  "forgejo-jwt-secret.age".publicKeys = all;
  "alertmanager-env.age".publicKeys = all;
  "nextcloud-db-password.age".publicKeys = all;
  "nextcloud-admin-password.age".publicKeys = all;
  "immich-server-env.age".publicKeys = all;
  "immich-db-env.age".publicKeys = all;
  "pve-exporter-yml.age".publicKeys = all;
  "snmp-auth-yml.age".publicKeys = all;
  "uptime-kuma-db-password.age".publicKeys = all;
  "uptime-kuma-env.age".publicKeys = all;
}
