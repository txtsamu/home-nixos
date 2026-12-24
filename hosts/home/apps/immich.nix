{ config, ... }:
{
  # Shared Podman Pod so immich-server talks to immich-postgres and immich-valkey
  # over localhost (identical to the k3s Pod, zero aardvark-dns port-53 conflict
  # against Technitium DNS).
  virtualisation.quadlet.pods.immich = {
    podConfig = {
      publishPorts = [
        "127.0.0.1:2283:2283"
        "127.0.0.1:5433:5432"
      ];
    };
  };

  virtualisation.quadlet.containers.immich-postgres = {
    containerConfig = {
      # ghcr.io/immich-app/postgres:19-vectorchord1.5.0
      image = "ghcr.io/immich-app/postgres@sha256:a1c18549fff597b92a7b7dbe25aac3f0a284195b2ca49d89a5fb15a1a226e0c3";
      pod = config.virtualisation.quadlet.pods.immich.ref;
      shmSize = "128m";
      environments = {
        PGDATA = "/var/lib/postgresql/data/19";
        TZ = "Asia/Jakarta";
      };
      environmentFiles = [ config.age.secrets.immich-db-env.path ];
      volumes = [ "/var/lib/immich-pg19:/var/lib/postgresql/data" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "2G";
    };
  };

  virtualisation.quadlet.containers.immich-valkey = {
    containerConfig = {
      image = "docker.io/valkey/valkey@sha256:c123e3715db63d06d4ad6964884037aa0d5d4d703939b9929954112889708e1d";
      pod = config.virtualisation.quadlet.pods.immich.ref;
      exec = "valkey-server --appendonly yes --auto-aof-rewrite-percentage 20 --auto-aof-rewrite-min-size 200mb --maxmemory 2gb --maxmemory-policy noeviction";
      volumes = [ "/var/lib/immich-valkey:/data" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "1G";
    };
  };

  virtualisation.quadlet.containers.immich-server = {
    containerConfig = {
      # ghcr.io/immich-app/immich-server:v4.0.1
      image = "ghcr.io/immich-app/immich-server@sha256:f77527b0defb6cb2a031913d654664096258383d80888cae77c15661b9593907";
      pod = config.virtualisation.quadlet.pods.immich.ref;
      environments = {
        DB_HOSTNAME = "127.0.0.1";
        REDIS_HOSTNAME = "127.0.0.1";
        IMMICH_CONFIG_MACHINE_LEARNING_ENABLED = "false";
        TZ = "Asia/Jakarta";
      };
      environmentFiles = [ config.age.secrets.immich-server-env.path ];
      volumes = [
        "/mnt/immich-upload:/usr/src/app/upload"
        "/mnt/photos:/mnt/photos"
        "/var/cache/immich:/cache"
        "${./immich-fluent-ffmpeg-processor.js}:/usr/src/app/server/node_modules/.pnpm/fluent-ffmpeg@2.1.3/node_modules/fluent-ffmpeg/lib/processor.js:ro"
      ];
    };
    unitConfig = {
      After = [
        "immich-postgres.service"
        "immich-valkey.service"
      ];
      Wants = [
        "immich-postgres.service"
        "immich-valkey.service"
      ];
      RequiresMountsFor = [
        "/mnt/immich-upload"
        "/mnt/photos"
      ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "6G";
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/immich-pg19 0700 999 999 -"
    "d /var/lib/immich-valkey 0750 999 999 -"
    "d /var/cache/immich 0750 root root -"
  ];
}
