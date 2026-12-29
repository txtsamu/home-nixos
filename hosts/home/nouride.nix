{ pkgs, ... }:
let
  dir = "/srv/nouride";
  launcher = pkgs.writeShellScriptBin "nouride" ''
    bin=/srv/nouride/nouride
    if [ "$(id -u)" = 0 ]; then
      key=$(grep -E '^[[:space:]]*(export[[:space:]]+)?NOURIDE_ENCRYPTION_KEY[[:space:]]*=' /etc/nouride/nouride.env 2>/dev/null | tail -n 1 | cut -d= -f2- | tr -d "\"' \t\r")
      if [ -n "$key" ]; then
        NOURIDE_ENCRYPTION_KEY=$key
        export NOURIDE_ENCRYPTION_KEY
      fi
      unset key
      export HOME=/srv/nouride/.nouride/home
      export USER=root
      export LOGNAME=root
      exec "$bin" "$@"
    fi
    exec "$bin" "$@"
  '';
in
{
  environment.systemPackages = [ launcher ];

  systemd.tmpfiles.rules = [
    "d /usr/sbin 0755 root root -"
    "L+ /usr/sbin/useradd - - - - ${pkgs.shadow}/bin/useradd"
    "L+ /usr/sbin/usermod - - - - ${pkgs.shadow}/bin/usermod"
    "L+ /usr/sbin/groupadd - - - - ${pkgs.shadow}/bin/groupadd"
    "L+ /usr/sbin/nologin - - - - ${pkgs.shadow}/bin/nologin"
    "L+ /usr/bin/id - - - - ${pkgs.coreutils}/bin/id"
    "L+ /usr/bin/find - - - - ${pkgs.findutils}/bin/find"
    "L+ /usr/bin/chmod - - - - ${pkgs.coreutils}/bin/chmod"
    "L+ /usr/bin/chgrp - - - - ${pkgs.coreutils}/bin/chgrp"
    "L+ /usr/bin/sh - - - - ${pkgs.bash}/bin/sh"
    "L+ /usr/bin/tar - - - - ${pkgs.gnutar}/bin/tar"
    "L+ /usr/bin/git - - - - ${pkgs.git}/bin/git"
    "L+ /usr/bin/systemctl - - - - ${pkgs.systemd}/bin/systemctl"
    "L+ /usr/local/bin/nouride - - - - ${launcher}/bin/nouride"
    "R /usr/local/lib/nouride-run - - - -"
  ];

  users.groups.nouride.gid = 994;
  users.groups.nr-agents.gid = 993;
  users.groups.nr-creds.gid = 992;
  users.groups.nr-nourider.gid = 987;

  users.users.nouride = {
    uid = 996;
    isSystemUser = true;
    group = "nouride";
    extraGroups = [ "nr-agents" ];
    home = "${dir}/.nouride/home";
    shell = "/run/current-system/sw/bin/nologin";
  };

  users.users.nr-nourider = {
    uid = 989;
    isSystemUser = true;
    group = "nr-nourider";
    extraGroups = [ "nr-agents" ];
    description = "nouride agent nourider";
    home = "${dir}/.nouride/workspace/private/nourider";
    shell = "/usr/sbin/nologin";
  };

  systemd.services.nouride = {
    description = "Nouride multi-agent runtime";
    documentation = [ "https://github.com/nouverse/nouride" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    path = [ "/run/current-system/sw" ];

    unitConfig = {
      StartLimitBurst = 10;
      StartLimitIntervalSec = 120;
    };

    environment = {
      NOURIDE_SERVICE_KIND = "systemd";
      NOURIDE_CGROUP = "delegated";
      HOME = "${dir}/.nouride/home";
    };

    serviceConfig = {
      Type = "simple";
      User = "root";
      WorkingDirectory = dir;
      UMask = "0027";

      ExecStartPre = [
        (
          "-/bin/sh -c 'd=\"/srv/nouride\"; p=\"$$d/.nouride-pending-update\"; "
          + "[ -f \"$$p\" ] || exit 0; "
          + "n=$$(( $$(cat \"$$p.attempts\" 2>/dev/null || echo 0) + 1 )); echo \"$$n\" > \"$$p.attempts\"; "
          + "[ \"$$n\" -le 3 ] && exit 0; "
          + "for f in nouride dashboard skills frontend run lib config.example.toml; do "
          + "[ -e \"$$d/.nouride-previous/$$f\" ] || continue; rm -rf \"$$d/$$f.failed\"; "
          + "[ -e \"$$d/$$f\" ] && mv \"$$d/$$f\" \"$$d/$$f.failed\"; "
          + "mv \"$$d/.nouride-previous/$$f\" \"$$d/$$f\"; done; "
          + "mv \"$$p\" \"$$d/.nouride-rolled-back\"; rm -f \"$$p.attempts\"; "
          + "echo \"nouride: the update did not come up; restored the previous version\" >&2; exit 0'"
        )
      ];
      ExecStart = "${dir}/nouride start";
      EnvironmentFile = [
        "${dir}/.env"
        "-/etc/nouride/nouride.env"
      ];

      Restart = "always";
      RestartSec = 5;
      TimeoutStopSec = 45;
      KillSignal = "SIGTERM";
      KillMode = "mixed";

      MemoryHigh = "13356810240";
      OOMPolicy = "continue";
      Delegate = "yes";

      TemporaryFileSystem = [
        "/tmp:size=1073741824,mode=1777"
      ];

      StandardOutput = "journal";
      StandardError = "journal";
      SyslogIdentifier = "nouride";
    };
  };
}
