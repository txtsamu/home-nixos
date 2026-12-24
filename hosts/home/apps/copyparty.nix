{ config, pkgs, ... }:
let
  copypartyStart = pkgs.writeShellScript "copyparty-start" ''
    set -eu
    set -- \
      -i 127.0.0.1 \
      -p 3923 \
      -v "/mnt/photos:photos:A,$COPYPARTY_USER" \
      -a "$COPYPARTY_USER:$COPYPARTY_PASSWORD" \
      --no-dav \
      -e2d \
      -e2t \
      --rproxy 1 \
      --xff-src 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,100.64.0.0/16 \
      --xf-proto-fb=https \
      --hist /var/lib/copyparty
    if [ -f /var/lib/copyparty/copyparty.conf ]; then
      set -- -c /var/lib/copyparty/copyparty.conf "$@"
    fi
    exec ${pkgs.copyparty}/bin/copyparty "$@"
  '';
in
{
  systemd.services.copyparty = {
    description = "Copyparty file server";
    wantedBy = [ "multi-user.target" ];
    after = [
      "network-online.target"
      "mnt-photos.automount"
    ];
    wants = [ "network-online.target" ];
    unitConfig.RequiresMountsFor = "/mnt/photos";
    serviceConfig = {
      ExecStart = "${copypartyStart}";
      EnvironmentFile = config.age.secrets.copyparty-env.path;
      StateDirectory = "copyparty";
      MemoryMax = "512M";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
