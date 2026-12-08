# OpenObserve host collector on `home`.
#
# The Kubernetes OpenObserve collector (helm chart `openobserve-collector`,
# namespace `openobserve-collector`) already ships this node's pod logs and
# host metrics. This unit covers what the in-cluster agent cannot see: the
# operating system's own journald (Caddy, k3s, cloudflared, hermes, ...).
#
# The ingestion endpoint and passcode live outside the repo in
# /var/lib/otelcol-o2/env (root, 0600), because they are a credential:
#
#   OO_ENDPOINT="http://192.168.50.230:5080/api/default"
#   OO_AUTH="Basic <base64 of email:org-passcode>"
#
# Recreate it from the OpenObserve org passcode
# (GET /api/default/passcode with the root account) if it is ever lost.
# Keep the config itself secret-free so it can live in the Nix store.
{ pkgs, ... }:
let
  config = pkgs.writeText "otelcol-o2-config.yaml" ''
    receivers:
      journald:
        directory: /var/log/journal
        start_at: end
      hostmetrics:
        collection_interval: 30s
        scrapers:
          cpu: {}
          disk: {}
          filesystem:
            exclude_fs_types:
              match_type: strict
              fs_types:
                - autofs
                - binfmt_misc
                - bpf
                - cgroup
                - cgroup2
                - configfs
                - debugfs
                - devpts
                - devtmpfs
                - fusectl
                - hugetlbfs
                - iso9660
                - mqueue
                - nsfs
                - overlay
                - proc
                - pstore
                - ramfs
                - rpc_pipefs
                - securityfs
                - selinuxfs
                - squashfs
                - sysfs
                - tmpfs
                - tracefs
          load: {}
          memory: {}
          network:
            exclude:
              match_type: regexp
              interfaces:
                - lo
                - veth.*
                - docker.*
                - br-.*
                - virbr.*
                - cni.*
                - flannel.*
                - tunl0
                - dummy.*
          paging: {}
          processes: {}

    processors:
      resource:
        attributes:
          - key: host.name
            value: ''${env:HOST_NAME}
            action: upsert
          - key: deployment.environment
            value: homelab
            action: upsert
      batch:
        timeout: 10s
        send_batch_size: 2000

    exporters:
      otlphttp/oo_metrics:
        endpoint: ''${env:OO_ENDPOINT}
        headers:
          Authorization: ''${env:OO_AUTH}
      otlphttp/oo_logs:
        endpoint: ''${env:OO_ENDPOINT}
        headers:
          Authorization: ''${env:OO_AUTH}
          stream-name: host_logs

    service:
      telemetry:
        logs:
          level: info
      pipelines:
        logs:
          receivers: [journald]
          processors: [resource, batch]
          exporters: [otlphttp/oo_logs]
        metrics:
          receivers: [hostmetrics]
          processors: [resource, batch]
          exporters: [otlphttp/oo_metrics]
  '';
in
{
  environment.etc."otelcol-o2/config.yaml".source = config;

  systemd.tmpfiles.rules = [ "d /var/lib/otelcol-o2 0700 root root -" ];

  systemd.services.otelcol-o2 = {
    description = "OpenObserve OpenTelemetry collector (host journald logs + hostmetrics)";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.systemd ];
    serviceConfig = {
      ExecStart = "${pkgs.opentelemetry-collector-contrib}/bin/otelcol-contrib --config=/etc/otelcol-o2/config.yaml";
      EnvironmentFile = "/var/lib/otelcol-o2/env";
      Environment = [ "HOST_NAME=home" ];
      Restart = "always";
      RestartSec = 15;
      MemoryMax = "192M";
      CPUQuota = "50%";
      NoNewPrivileges = true;
    };
  };
}
