# agenix secret declarations for `home`.
# Per-service ownership/mode overrides live inside each app module under ./apps/.
{ ... }:
{
  age.secrets = {
    cloudflare-tunnel-credentials.file = ../../secrets/cloudflare-tunnel-credentials.age;
    technitium-admin-password.file = ../../secrets/technitium-admin-password.age;
    proxmox-mcp-config.file = ../../secrets/proxmox-mcp-config.age;
    camofox-api-key.file = ../../secrets/camofox-api-key.age;
    restic-password.file = ../../secrets/restic-password.age;
    restic-ssh-key.file = ../../secrets/restic-ssh-key.age;
    vm-bot-env.file = ../../secrets/vm-bot-env.age;
    telegram-bot-token.file = ../../secrets/telegram-bot-token.age;
    memogram-env.file = ../../secrets/memogram-env.age;
    copyparty-env.file = ../../secrets/copyparty-env.age;
    copyparty-password.file = ../../secrets/copyparty-password.age;
    couchdb-10-obsidian-ini.file = ../../secrets/couchdb-10-obsidian-ini.age;
    cekping-env.file = ../../secrets/cekping-env.age;
    bookstack-db-password.file = ../../secrets/bookstack-db-password.age;
    bookstack-app-key.file = ../../secrets/bookstack-app-key.age;
    passbolt-env.file = ../../secrets/passbolt-env.age;
    passbolt-db-password.file = ../../secrets/passbolt-db-password.age;
    forgejo-db-password.file = ../../secrets/forgejo-db-password.age;
    forgejo-internal-token.file = ../../secrets/forgejo-internal-token.age;
    forgejo-jwt-secret.file = ../../secrets/forgejo-jwt-secret.age;
    alertmanager-env.file = ../../secrets/alertmanager-env.age;
    nextcloud-db-password.file = ../../secrets/nextcloud-db-password.age;
    nextcloud-admin-password.file = ../../secrets/nextcloud-admin-password.age;
    immich-server-env.file = ../../secrets/immich-server-env.age;
    immich-db-env.file = ../../secrets/immich-db-env.age;
    pve-exporter-yml.file = ../../secrets/pve-exporter-yml.age;
    snmp-auth-yml.file = ../../secrets/snmp-auth-yml.age;
    uptime-kuma-db-password.file = ../../secrets/uptime-kuma-db-password.age;
    uptime-kuma-env.file = ../../secrets/uptime-kuma-env.age;
    arcane-env.file = ../../secrets/arcane-env.age;
  };
}
