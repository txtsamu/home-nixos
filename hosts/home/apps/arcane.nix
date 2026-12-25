{ config, ... }:
{
  systemd.tmpfiles.rules = [
    "d /var/lib/arcane 0750 root root -"
  ];

  virtualisation.quadlet.containers.arcane = {
    containerConfig = {
      image = "ghcr.io/getarcaneapp/manager@sha256:ff7209a78fe9aaaada80b743128330665f7d691864b6a1b93cb80304ab33b617";
      publishPorts = [ "127.0.0.1:3552:3552" ];
      environments = {
        TZ = "Asia/Jakarta";
        ARCANE_APP_URL = "https://arcane.ssamu.id";
        ARCANE_TRUSTED_PROXIES = "127.0.0.1/32,10.88.0.0/16";
        PUID = "0";
        PGID = "0";
      };
      environmentFiles = [ config.age.secrets.arcane-env.path ];
      volumes = [
        "/run/podman/podman.sock:/var/run/docker.sock"
        "/run/dbus/system_bus_socket:/run/dbus/system_bus_socket"
        "/var/lib/arcane:/app/data"
      ];
      podmanArgs = [ "--cgroupns=host" ];
    };
    unitConfig = {
      Requires = [ "podman.socket" ];
      After = [ "podman.socket" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "1G";
    };
  };
}
