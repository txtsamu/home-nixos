{ config, pkgs, ... }:
let
  prepCfg = pkgs.writeShellScript "couchdb-prep-cfg" ''
    install -d -m 0750 -o 5984 -g 5984 /run/couchdb-cfg
    install -m 0600 -o 5984 -g 5984 ${config.age.secrets.couchdb-10-obsidian-ini.path} /run/couchdb-cfg/10-obsidian.ini
  '';
in
{
  systemd.tmpfiles.rules = [ "d /var/lib/couchdb 0750 5984 5984 -" ];

  virtualisation.quadlet.containers.couchdb = {
    containerConfig = {
      image = "docker.io/library/couchdb@sha256:0ba6b4b8dd823232185fa2c7de04634b925be62f97c9b7cbece7dd9119470e17";
      publishPorts = [ "127.0.0.1:5984:5984" ];
      volumes = [
        "/var/lib/couchdb:/opt/couchdb/data"
        "/run/couchdb-cfg:/opt/couchdb/etc/local.d"
      ];
    };
    serviceConfig = {
      ExecStartPre = [ "+${prepCfg}" ];
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "512M";
    };
  };
}
