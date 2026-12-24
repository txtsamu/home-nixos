{ config, ... }:
{
  services.victoriametrics = {
    enable = true;
    listenAddress = "127.0.0.1:8428";
    retentionPeriod = "62d";
    stateDir = "victoriametrics";
  };

  systemd.services.victoriametrics.serviceConfig.MemoryMax = "1G";

  services.vmalert.instances.home = {
    enable = true;
    settings = {
      "datasource.url" = "http://127.0.0.1:8428";
      "notifier.url" = [ "http://127.0.0.1:9093" ];
      "remoteRead.url" = "http://127.0.0.1:8428";
      "remoteWrite.url" = "http://127.0.0.1:8428";
      "httpListenAddr" = "127.0.0.1:8880";
    };
    rules = {
      groups = [
        {
          name = "arm4";
          interval = "30s";
          rules = [
            {
              alert = "Arm4Down";
              expr = ''probe_success{job="blackbox-icmp",name="arm4"} == 0'';
              for = "2m";
              labels = {
                severity = "critical";
                host = "arm4";
              };
              annotations = {
                summary = "arm4 is down (no ping)";
                description = "arm4 (192.168.50.43) has not answered ICMP for 2 minutes.";
              };
            }
            {
              alert = "Arm4NodeExporterDown";
              expr = ''up{job="node",host="arm4"} == 0'';
              for = "2m";
              labels = {
                severity = "warning";
                host = "arm4";
              };
              annotations = {
                summary = "arm4 node_exporter is down";
                description = "node_exporter on arm4 (192.168.50.43:9100) has not been scrapable for 2 minutes.";
              };
            }
            {
              alert = "Arm4LinkFlap";
              expr = ''increase(node_network_carrier_changes_total{host="arm4",device="eth0"}[10m]) > 0'';
              labels = {
                severity = "warning";
                host = "arm4";
              };
              annotations = {
                summary = "arm4 eth0 link flapped";
                description = "eth0 on arm4 changed carrier state {{ $value }} time(s) in the last 10 minutes.";
              };
            }
            {
              alert = "Arm4DnsDown";
              expr = ''probe_success{job="blackbox-dns",name="technitium-arm4"} == 0'';
              for = "3m";
              labels = {
                severity = "critical";
                host = "arm4";
              };
              annotations = {
                summary = "Technitium DNS on arm4 not answering";
                description = "The DNS probe against Technitium on arm4 (192.168.50.43:53) has failed for 3 minutes.";
              };
            }
            {
              alert = "Arm4TechnitiumWebDown";
              expr = ''probe_success{job="blackbox-http",name="technitium-arm4"} == 0'';
              for = "3m";
              labels = {
                severity = "warning";
                host = "arm4";
              };
              annotations = {
                summary = "Technitium web UI on arm4 not answering";
                description = "The HTTP probe against http://192.168.50.43:5380 (arm4) has failed for 3 minutes.";
              };
            }
            {
              alert = "Arm4HighMemory";
              expr = ''(1 - node_memory_MemAvailable_bytes{host="arm4"} / node_memory_MemTotal_bytes{host="arm4"}) * 100 > 90'';
              for = "10m";
              labels = {
                severity = "warning";
                host = "arm4";
              };
              annotations = {
                summary = "arm4 memory above 90%";
                description = ''arm4 memory use is {{ $value | printf "%.0f" }}% for 10 minutes.'';
              };
            }
            {
              alert = "Arm4DiskFull";
              expr = ''(1 - node_filesystem_avail_bytes{host="arm4",fstype!~"tmpfs|overlay|squashfs|vfat"} / node_filesystem_size_bytes{host="arm4",fstype!~"tmpfs|overlay|squashfs|vfat"}) * 100 > 90'';
              for = "10m";
              labels = {
                severity = "warning";
                host = "arm4";
              };
              annotations = {
                summary = "arm4 filesystem above 90%";
                description = ''arm4 filesystem {{ $labels.mountpoint }} is {{ $value | printf "%.0f" }}% full.'';
              };
            }
          ];
        }
        {
          name = "arm1";
          interval = "30s";
          rules = [
            {
              alert = "Arm1DiskFull";
              expr = ''(1 - node_filesystem_avail_bytes{host="arm1",fstype="ext4",mountpoint="/"} / node_filesystem_size_bytes{host="arm1",fstype="ext4",mountpoint="/"}) * 100 > 80'';
              for = "10m";
              labels = {
                severity = "warning";
                host = "arm1";
              };
              annotations = {
                summary = "arm1 root filesystem above 80%";
                description = ''arm1 / (5.7 GB eMMC) is {{ $value | printf "%.0f" }}% full.'';
              };
            }
          ];
        }
        {
          name = "hosts";
          interval = "30s";
          rules = [
            {
              alert = "HostDiskFull";
              expr = ''(1 - node_filesystem_avail_bytes{host!="arm1",fstype=~"ext4|xfs|btrfs",device!~"/dev/zram.*"} / node_filesystem_size_bytes{host!="arm1",fstype=~"ext4|xfs|btrfs",device!~"/dev/zram.*"}) * 100 > 85'';
              for = "10m";
              labels.severity = "warning";
              annotations = {
                summary = "{{ $labels.host }} {{ $labels.mountpoint }} above 85%";
                description = ''{{ $labels.host }} filesystem {{ $labels.mountpoint }} ({{ $labels.device }}) is {{ $value | printf "%.0f" }}% full.'';
              };
            }
            {
              alert = "NasPoolFull";
              expr = ''100 * sum(max by (device)(node_filesystem_size_bytes{host="nas",fstype="zfs",device=~"data(/.*)?"} - node_filesystem_avail_bytes{host="nas",fstype="zfs",device=~"data(/.*)?"})) / (sum(max by (device)(node_filesystem_size_bytes{host="nas",fstype="zfs",device=~"data(/.*)?"} - node_filesystem_avail_bytes{host="nas",fstype="zfs",device=~"data(/.*)?"})) + max(node_filesystem_avail_bytes{host="nas",fstype="zfs",device="data"})) > 85'';
              for = "30m";
              labels = {
                severity = "warning";
                host = "nas";
              };
              annotations = {
                summary = "NAS ZFS pool above 85%";
                description = ''NAS pool 'data' is {{ $value | printf "%.0f" }}% full by node_exporter.'';
              };
            }
            {
              alert = "DiskCrcErrorsRising";
              expr = ''increase(smartctl_device_attribute{attribute_name="UDMA_CRC_Error_Count",attribute_value_type="raw"}[24h]) > 0'';
              for = "5m";
              labels.severity = "warning";
              annotations = {
                summary = "UDMA CRC errors increasing on {{ $labels.host }} /dev/{{ $labels.device }}";
                description = "SMART attribute 199 rose by {{ $value }} in 24h.";
              };
            }
            {
              alert = "DiskBadSectors";
              expr = ''smartctl_device_attribute{attribute_name=~"Reallocated_Sector_Ct|Current_Pending_Sector|Offline_Uncorrectable",attribute_value_type="raw"} > 0'';
              for = "5m";
              labels.severity = "warning";
              annotations = {
                summary = "{{ $labels.attribute_name }} = {{ $value }} on {{ $labels.host }} /dev/{{ $labels.device }}";
                description = "The drive reports media problems (reallocated, pending or uncorrectable sectors).";
              };
            }
            {
              alert = "DiskSmartFailed";
              expr = "smartctl_device_smart_status == 0";
              for = "5m";
              labels.severity = "critical";
              annotations = {
                summary = "SMART health FAILED on {{ $labels.host }} /dev/{{ $labels.device }}";
                description = "The drive's overall SMART self-assessment is failing. Replace it.";
              };
            }
            {
              alert = "HostRebooted";
              expr = "changes(node_boot_time_seconds[10m]) > 0";
              labels.severity = "warning";
              annotations = {
                summary = "{{ $labels.host }} rebooted";
                description = "{{ $labels.host }} ({{ $labels.instance }}) boot time changed within the last 10 minutes.";
              };
            }
            {
              alert = "HostNodeExporterDown";
              expr = ''up{job="node"} == 0'';
              for = "3m";
              labels.severity = "warning";
              annotations = {
                summary = "node_exporter down on {{ $labels.host }}";
                description = "Host {{ $labels.host }} ({{ $labels.instance }}) has not been scrapable for 3 minutes.";
              };
            }
            {
              alert = "TechnitiumDnsDown";
              expr = ''probe_success{job="blackbox-dns",name=~"technitium-.*"} == 0'';
              for = "3m";
              labels.severity = "critical";
              annotations = {
                summary = "DNS probe failing for {{ $labels.name }}";
                description = "Technitium DNS {{ $labels.name }} ({{ $labels.instance }}) has failed its DNS probe for 3 minutes.";
              };
            }
          ];
        }
        {
          name = "px2";
          interval = "30s";
          rules = [
            {
              alert = "Px2Down";
              expr = ''probe_success{job="blackbox-icmp",name="px2"} == 0'';
              for = "2m";
              labels = {
                severity = "critical";
                host = "px2";
              };
              annotations = {
                summary = "px2 is down (no ping)";
                description = "px2 (192.168.50.50) has not answered ICMP for 2 minutes.";
              };
            }
            {
              alert = "Px2NodeExporterDown";
              expr = ''up{job="node",host="px2"} == 0'';
              for = "3m";
              labels = {
                severity = "warning";
                host = "px2";
              };
              annotations = {
                summary = "px2 node_exporter is down";
                description = "node_exporter on px2 (192.168.50.50:9100) has not been scrapable for 3 minutes.";
              };
            }
            {
              alert = "Px2NodeExporterMissing";
              expr = ''absent(up{job="node",host="px2"})'';
              for = "10m";
              labels = {
                severity = "warning";
                host = "px2";
              };
              annotations = {
                summary = "px2 node_exporter target vanished from scraping";
                description = "No up{} series exists for host=px2.";
              };
            }
            {
              alert = "Px2HighMemory";
              expr = ''(1 - node_memory_MemAvailable_bytes{host="px2"} / node_memory_MemTotal_bytes{host="px2"}) * 100 > 90'';
              for = "10m";
              labels = {
                severity = "warning";
                host = "px2";
              };
              annotations = {
                summary = "px2 memory above 90%";
                description = ''px2 memory use is {{ $value | printf "%.0f" }}%.'';
              };
            }
          ];
        }
        {
          name = "home-nixos";
          interval = "30s";
          rules = [
            {
              alert = "SystemdUnitFailed";
              expr = ''node_systemd_unit_state{host="home",state="failed"} == 1'';
              for = "2m";
              labels = {
                severity = "warning";
                host = "home";
              };
              annotations = {
                summary = "NixOS systemd unit failed on home: {{ $labels.name }}";
              };
            }
            {
              alert = "BackupServiceFailed";
              expr = ''node_systemd_unit_state{host="home",name=~"(restic-backups-nas|postgresqlBackup-forgejo|postgresqlBackup-nextcloud|mysql-backup|sqlite-backup)\\.service",state="failed"} == 1'';
              for = "1m";
              labels = {
                severity = "critical";
                host = "home";
              };
              annotations = {
                summary = "Homelab backup failed on home: {{ $labels.name }}";
              };
            }
            {
              alert = "HomeServiceHttpDown";
              expr = ''probe_success{job="blackbox-http"} == 0'';
              for = "3m";
              labels.severity = "warning";
              annotations = {
                summary = "HTTP probe down: {{ $labels.name }} ({{ $labels.instance }})";
              };
            }
            {
              alert = "NfsMountMissing";
              expr = ''absent(node_filesystem_avail_bytes{host="home",mountpoint="/mnt/photos"}) or absent(node_filesystem_avail_bytes{host="home",mountpoint="/mnt/immich-upload"}) or absent(node_filesystem_avail_bytes{host="home",mountpoint="/mnt/nextcloud"})'';
              for = "3m";
              labels = {
                severity = "critical";
                host = "home";
              };
              annotations = {
                summary = "Critical TrueNAS NFS mount missing on home";
              };
            }
          ];
        }
      ];
    };
  };

  systemd.services.vmalert-home = {
    after = [
      "victoriametrics.service"
      "alertmanager.service"
    ];
    wants = [
      "victoriametrics.service"
      "alertmanager.service"
    ];
    serviceConfig.MemoryMax = "256M";
  };

  services.prometheus.alertmanager = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 9093;
    checkConfig = false;
    environmentFile = config.age.secrets.alertmanager-env.path;
    configText = ''
      route:
        receiver: telegram
        group_by: [alertname]
        group_wait: 30s
        group_interval: 5m
        repeat_interval: 12h
        routes:
          - matchers: ['severity="critical"']
            receiver: telegram
            repeat_interval: 4h
      receivers:
        - name: telegram
          telegram_configs:
            - bot_token: "$TELEGRAM_BOT_TOKEN"
              chat_id: $TELEGRAM_CHAT_ID
              parse_mode: ""
              send_resolved: true
              message: |-
                {{ if eq .Status "firing" }}🔴{{ else }}✅{{ end }} {{ .Status | toUpper }}{{ if eq .Status "firing" }} ({{ .Alerts.Firing | len }}){{ end }}
                {{ range .Alerts }}
                {{ .Labels.alertname }} [{{ .Labels.severity }}]
                {{ .Annotations.summary }}
                {{ end }}
    '';
  };

  systemd.services.alertmanager.serviceConfig.MemoryMax = "128M";
}
