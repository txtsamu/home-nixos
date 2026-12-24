{ ... }:
let
  blackboxRelabel = [
    {
      source_labels = [ "__address__" ];
      target_label = "__param_target";
    }
    {
      source_labels = [ "__param_target" ];
      target_label = "instance";
    }
    {
      target_label = "__address__";
      replacement = "127.0.0.1:9115";
    }
  ];
in
{
  services.vmagent = {
    enable = true;
    remoteWrite.url = "http://127.0.0.1:8428/api/v1/write";
    extraArgs = [
      "-httpListenAddr=127.0.0.1:8429"
    ];
    prometheusConfig = {
      global = {
        scrape_interval = "30s";
      };
      scrape_configs = [
        {
          job_name = "node";
          static_configs = [
            {
              targets = [ "192.168.50.200:9100" ];
              labels.host = "home";
            }
            {
              targets = [ "192.168.50.20:9100" ];
              labels.host = "fedora";
            }
            {
              targets = [ "192.168.50.10:9100" ];
              labels.host = "nas";
            }
            {
              targets = [ "192.168.50.30:9100" ];
              labels.host = "px1";
            }
            {
              targets = [ "192.168.50.40:9100" ];
              labels.host = "arm1";
            }
            {
              targets = [ "192.168.50.42:9100" ];
              labels.host = "arm3";
            }
            {
              targets = [ "192.168.50.43:9100" ];
              labels.host = "arm4";
            }
            {
              targets = [ "192.168.50.50:9100" ];
              labels.host = "px2";
            }
          ];
        }
        {
          job_name = "smartctl";
          static_configs = [
            {
              targets = [ "192.168.50.10:9633" ];
              labels.host = "nas";
            }
          ];
        }
        {
          job_name = "cloudflared";
          static_configs = [
            {
              targets = [ "192.168.50.30:20241" ];
              labels.host = "px1";
            }
            {
              targets = [ "192.168.50.40:20241" ];
              labels.host = "arm1";
            }
          ];
        }
        {
          job_name = "perses";
          static_configs = [ { targets = [ "127.0.0.1:8083" ]; } ];
        }
        {
          job_name = "victoriametrics";
          static_configs = [ { targets = [ "127.0.0.1:8428" ]; } ];
        }
        {
          job_name = "vmagent";
          static_configs = [ { targets = [ "127.0.0.1:8429" ]; } ];
        }
        {
          job_name = "vmalert";
          static_configs = [ { targets = [ "127.0.0.1:8880" ]; } ];
        }
        {
          job_name = "alertmanager";
          static_configs = [ { targets = [ "127.0.0.1:9093" ]; } ];
        }
        {
          job_name = "pve";
          metrics_path = "/pve";
          params = {
            module = [ "px1" ];
            cluster = [ "1" ];
            node = [ "1" ];
          };
          relabel_configs = [
            {
              source_labels = [ "__address__" ];
              target_label = "__param_target";
            }
            {
              target_label = "__address__";
              replacement = "127.0.0.1:9221";
            }
          ];
          static_configs = [
            {
              targets = [ "192.168.50.30" ];
              labels.host = "px1";
            }
          ];
        }
        {
          job_name = "pve-px2";
          metrics_path = "/pve";
          params = {
            module = [ "px2" ];
            cluster = [ "1" ];
            node = [ "1" ];
          };
          relabel_configs = [
            {
              source_labels = [ "__address__" ];
              target_label = "__param_target";
            }
            {
              target_label = "__address__";
              replacement = "127.0.0.1:9221";
            }
            {
              target_label = "job";
              replacement = "pve";
            }
          ];
          static_configs = [
            {
              targets = [ "192.168.50.50" ];
              labels.host = "px2";
            }
          ];
        }
        {
          job_name = "snmp-mikrotik";
          metrics_path = "/snmp";
          params = {
            auth = [ "mikrotik_v2" ];
            module = [ "mikrotik" ];
          };
          relabel_configs = [
            {
              source_labels = [ "__address__" ];
              target_label = "__param_target";
            }
            {
              source_labels = [ "__param_target" ];
              target_label = "instance";
            }
            {
              target_label = "__address__";
              replacement = "127.0.0.1:9116";
            }
          ];
          static_configs = [
            {
              targets = [ "192.168.50.1" ];
              labels.host = "mikrotik";
            }
          ];
        }
        {
          job_name = "snmp-if_mib";
          metrics_path = "/snmp";
          params = {
            auth = [ "mikrotik_v2" ];
            module = [ "if_mib" ];
          };
          relabel_configs = [
            {
              source_labels = [ "__address__" ];
              target_label = "__param_target";
            }
            {
              source_labels = [ "__param_target" ];
              target_label = "instance";
            }
            {
              target_label = "__address__";
              replacement = "127.0.0.1:9116";
            }
          ];
          static_configs = [
            {
              targets = [ "192.168.50.1" ];
              labels.host = "mikrotik";
            }
          ];
        }
        {
          job_name = "blackbox-icmp";
          metrics_path = "/probe";
          params.module = [ "icmp" ];
          relabel_configs = blackboxRelabel;
          static_configs = [
            {
              targets = [ "192.168.50.1" ];
              labels.name = "mikrotik";
            }
            {
              targets = [ "192.168.50.252" ];
              labels.name = "mikrotik-2";
            }
            {
              targets = [ "192.168.50.10" ];
              labels.name = "nas";
            }
            {
              targets = [ "192.168.50.20" ];
              labels.name = "fedora";
            }
            {
              targets = [ "192.168.50.30" ];
              labels.name = "px1";
            }
            {
              targets = [ "192.168.50.50" ];
              labels.name = "px2";
            }
            {
              targets = [ "192.168.50.40" ];
              labels.name = "arm1";
            }
            {
              targets = [ "192.168.50.41" ];
              labels.name = "arm2";
            }
            {
              targets = [ "192.168.50.42" ];
              labels.name = "arm3";
            }
            {
              targets = [ "192.168.50.43" ];
              labels.name = "arm4";
            }
            {
              targets = [ "192.168.50.200" ];
              labels.name = "home";
            }
            {
              targets = [ "192.168.50.254" ];
              labels.name = "switch-254";
            }
            {
              targets = [ "192.168.50.60" ];
              labels.name = "switch-60";
            }
            {
              targets = [ "192.168.50.22" ];
              labels.name = "switch-22";
            }
            {
              targets = [ "192.168.50.23" ];
              labels.name = "switch-23";
            }
            {
              targets = [ "192.168.50.26" ];
              labels.name = "switch-26";
            }
            {
              targets = [ "192.168.50.3" ];
              labels.name = "lan-3";
            }
            {
              targets = [ "192.168.50.8" ];
              labels.name = "lan-8";
            }
            {
              targets = [ "192.168.50.14" ];
              labels.name = "lan-14";
            }
            {
              targets = [ "192.168.50.15" ];
              labels.name = "lan-15";
            }
            {
              targets = [ "192.168.50.16" ];
              labels.name = "lan-16";
            }
            {
              targets = [ "192.168.50.53" ];
              labels.name = "lan-53";
            }
            {
              targets = [ "192.168.50.55" ];
              labels.name = "lan-55";
            }
            {
              targets = [ "192.168.50.59" ];
              labels.name = "lan-59";
            }
            {
              targets = [ "1.1.1.1" ];
              labels.name = "internet-cloudflare";
            }
            {
              targets = [ "8.8.8.8" ];
              labels.name = "internet-google";
            }
          ];
        }
        {
          job_name = "blackbox-http";
          metrics_path = "/probe";
          params.module = [ "http_any" ];
          relabel_configs = blackboxRelabel;
          static_configs = [
            {
              targets = [ "http://127.0.0.1:8082" ];
              labels.name = "bookstack";
            }
            {
              targets = [ "http://127.0.0.1:3923" ];
              labels.name = "copyparty";
            }
            {
              targets = [ "http://127.0.0.1:5984/_up" ];
              labels.name = "couchdb";
            }
            {
              targets = [ "http://127.0.0.1:3001" ];
              labels.name = "uptime-kuma";
            }
            {
              targets = [ "http://127.0.0.1:3500" ];
              labels.name = "forgejo";
            }
            {
              targets = [ "http://127.0.0.1:8081/status.php" ];
              labels.name = "nextcloud";
            }
            {
              targets = [ "http://127.0.0.1:2283/api/server/ping" ];
              labels.name = "immich";
            }
            {
              targets = [ "http://127.0.0.1:3002" ];
              labels.name = "gowa";
            }
            {
              targets = [ "http://127.0.0.1:8083" ];
              labels.name = "perses";
            }
            {
              targets = [ "http://127.0.0.1:5230/healthz" ];
              labels.name = "memos";
            }
            {
              targets = [ "http://127.0.0.1:8084/healthcheck.json" ];
              labels.name = "passbolt";
            }
            {
              targets = [ "https://192.168.50.30:8006" ];
              labels.name = "proxmox";
            }
            {
              targets = [ "https://192.168.50.50:8006" ];
              labels.name = "proxmox-px2";
            }
            {
              targets = [ "https://192.168.50.10" ];
              labels.name = "truenas";
            }
            {
              targets = [ "http://192.168.50.1" ];
              labels.name = "mikrotik";
            }
            {
              targets = [ "http://192.168.50.40:5380" ];
              labels.name = "technitium-arm1";
            }
            {
              targets = [ "http://192.168.50.42:5380" ];
              labels.name = "technitium-arm3";
            }
            {
              targets = [ "http://192.168.50.43:5380" ];
              labels.name = "technitium-arm4";
            }
            {
              targets = [ "http://192.168.50.200:5380" ];
              labels.name = "technitium-home";
            }
            {
              targets = [ "http://192.168.50.200:7700" ];
              labels.name = "evomem";
            }
          ];
        }
        {
          job_name = "blackbox-internet";
          metrics_path = "/probe";
          params.module = [ "https_valid" ];
          relabel_configs = blackboxRelabel;
          static_configs = [
            {
              targets = [ "https://www.cloudflare.com" ];
              labels.name = "cloudflare";
            }
            {
              targets = [ "https://www.google.com" ];
              labels.name = "google";
            }
          ];
        }
        {
          job_name = "blackbox-dns";
          metrics_path = "/probe";
          params.module = [ "dns_a" ];
          relabel_configs = blackboxRelabel;
          static_configs = [
            {
              targets = [ "192.168.50.40:53" ];
              labels.name = "technitium-arm1";
            }
            {
              targets = [ "192.168.50.42:53" ];
              labels.name = "technitium-arm3";
            }
            {
              targets = [ "192.168.50.43:53" ];
              labels.name = "technitium-arm4";
            }
            {
              targets = [ "192.168.50.200:53" ];
              labels.name = "technitium-home";
            }
            {
              targets = [ "1.1.1.1:53" ];
              labels.name = "cloudflare";
            }
          ];
        }
        {
          job_name = "cgroup";
          scrape_interval = "30s";
          static_configs = [
            {
              targets = [ "127.0.0.1:9306" ];
              labels.host = "home";
            }
          ];
          metric_relabel_configs = [
            {
              action = "keep";
              source_labels = [ "__name__" ];
              regex = "cgroup_cpu_total_seconds|cgroup_cpu_user_seconds|cgroup_cpu_system_seconds|cgroup_memory_used_bytes|cgroup_memory_rss_bytes|cgroup_memory_cache_bytes|cgroup_memory_total_bytes";
            }
            {
              source_labels = [ "cgroup" ];
              regex = "/system\\.slice/(.+\\.service)";
              target_label = "name";
            }
          ];
        }
      ];
    };
  };

  systemd.services.vmagent = {
    after = [ "victoriametrics.service" ];
    wants = [ "victoriametrics.service" ];
    serviceConfig.MemoryMax = "384M";
  };
}
