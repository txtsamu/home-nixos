{ config, pkgs, ... }:
let
  blackboxConfig = pkgs.writeText "blackbox.yml" ''
    modules:
      http_any:
        prober: http
        timeout: 8s
        http:
          valid_status_codes: [200, 201, 202, 204, 206, 301, 302, 303, 307, 308, 400, 401, 403, 404, 405]
          no_follow_redirects: true
          fail_if_not_ssl: false
          tls_config:
            insecure_skip_verify: true
          preferred_ip_protocol: ip4
      https_valid:
        prober: http
        timeout: 10s
        http:
          preferred_ip_protocol: ip4
      icmp:
        prober: icmp
        timeout: 4s
        icmp:
          preferred_ip_protocol: ip4
      tcp_connect:
        prober: tcp
        timeout: 5s
        tcp:
          preferred_ip_protocol: ip4
      dns_a:
        prober: dns
        timeout: 5s
        dns:
          query_name: cloudflare.com
          query_type: A
          preferred_ip_protocol: ip4
  '';
in
{
  services.prometheus.exporters = {
    node = {
      enable = true;
      listenAddress = "192.168.50.200";
      port = 9100;
      enabledCollectors = [ "systemd" ];
      extraFlags = [
        "--collector.filesystem.mount-points-exclude=^/(dev|proc|sys|run|var/lib/kubelet|var/lib/rancher|var/lib/containerd)($|/)"
        "--collector.systemd.unit-include=^.+\\.(service|timer)$"
        "--collector.systemd.enable-restarts-metrics"
        "--collector.systemd.enable-start-time-metrics"
        "--collector.systemd.enable-task-metrics"
      ];
    };

    blackbox = {
      enable = true;
      listenAddress = "127.0.0.1";
      port = 9115;
      configFile = blackboxConfig;
    };

    snmp = {
      enable = true;
      listenAddress = "127.0.0.1";
      port = 9116;
      configurationPath = "${pkgs.prometheus-snmp-exporter.src}/snmp.yml";
      enableConfigCheck = false;
      extraFlags = [
        "--config.file=/run/credentials/prometheus-snmp-exporter.service/auth.yml"
      ];
    };

    pve = {
      enable = true;
      listenAddress = "127.0.0.1";
      port = 9221;
      configFile = config.age.secrets.pve-exporter-yml.path;
    };
  };

  systemd.services.prometheus-snmp-exporter.serviceConfig.LoadCredential = [
    "auth.yml:${config.age.secrets.snmp-auth-yml.path}"
  ];

  # Keep cgroup_exporter as a pinned Quadlet so Perses dashboards retain
  # per-systemd-unit CPU/memory telemetry after k3s cAdvisor is gone.
  virtualisation.quadlet.containers.cgroup-exporter = {
    containerConfig = {
      image = "docker.io/treydock/cgroup_exporter@sha256:a8da672810339cb5995b0f51ef6f16a024a640ae76208db598597b87dd636647";
      publishPorts = [ "127.0.0.1:9306:9306" ];
      podmanArgs = [
        "--cgroupns=host"
        "--pid=host"
      ];
      exec = "--config.paths=/system.slice --web.listen-address=:9306";
      volumes = [ "/sys/fs/cgroup:/sys/fs/cgroup:ro" ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 5;
      MemoryMax = "128M";
    };
  };
}
