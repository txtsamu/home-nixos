# T8 (txtsamu/claude-research#16): MCP trio on home.
#
# hermes-gateway, hermes-mcp, and proxmox-mcp-plus, built as systemd units
# that run the (uv-built) venvs under /opt - same "artifacts live outside the
# Nix store" pattern as evomem (T7) and the other hand-provisioned binaries
# this flake expects. The venvs are provisioned out of band (uv + a Nix
# python3.13 as base interpreter - see the T8 resolution comment for the exact
# recipe), the hermes source is rsynced to /opt/hermes-source, and the
# /root/.hermes state dir is rsynced from warp-vm (node_modules included).
#
# Deliberate deviations from warp-vm's units:
#   - node: warp-vm's /root/.hermes/node is a dynamically-linked binary that
#     cannot run on NixOS. Use pkgs.nodejs_22 on PATH instead (gateway
#     sidecar/node usage). node_modules under /opt/hermes-source are kept.
#   - /usr/bin/python3 does not exist on NixOS; hermes-mcp runs the daemon
#     with the hermes venv python instead of the host python.
{ config, pkgs, ... }:
let
  hermesVenv = "/opt/hermes-venv";
  hermesBin = "${hermesVenv}/bin";
  proxmoxVenv = "/opt/proxmox-venv";
  nodeBin = "${pkgs.nodejs_22}/bin";
  # PATH for the hermes gateway + mcp child processes. Venv first (so
  # `python`/`hermes` resolve there), then Nix node, the source's
  # node_modules .bin (sidecar tooling), then system + /usr/local.
  basePath = "${hermesBin}:${nodeBin}:/opt/hermes-source/node_modules/.bin:/run/current-system/sw/bin:/usr/local/bin:/usr/bin:/bin";
  # Standard NixOS nix-ld buildEnv output (nixos/modules/programs/nix-ld.nix).
  # environment.sessionVariables only covers login shells, so systemd units
  # that spawn generic Linux binaries need this passed explicitly.
  nixLdLibraryPath = "/run/current-system/sw/share/nix-ld/lib";
in
{
  # python3.13 + nodejs_22 referenced by the system so the venv base
  # interpreter and gateway node usage stay available (GC roots).
  environment.systemPackages = [
    pkgs.python313
    pkgs.nodejs_22
  ];

  # `hermes update` shells out to its own vendored, dynamically-linked
  # generic-Linux `uv` binary (/root/.hermes/bin/uv) for the dependency-
  # install step - distinct from the Nix-packaged uv used to build the venv
  # above, and NixOS can't run it without a loader shim. Hit this twice
  # (2026-09-17, 2026-09-18) needing a manual per-update workaround each
  # time (see txtsamu/claude-research: hermes-update-broken-git-and-nixos-uv.md).
  # nix-ld is nix.dev's own documented general fix for exactly this error
  # class ("NixOS cannot run dynamically linked executables intended for
  # generic linux environments") - fixes it permanently and for any future
  # similarly-vendored binary, not just uv.
  programs.nix-ld.enable = true;

  # cua-driver (Hermes computer-use tool, installed by `hermes update`) is a
  # generic Linux binary linking libxkbcommon/libX11/libXi/libXtst. Put them
  # in the nix-ld library path, and pass NIX_LD_LIBRARY_PATH into the service
  # so the gateway's child processes (cua-driver probes, uv, etc.) can use it.
  # The path is the standard NixOS nix-ld buildEnv output (see nixos/modules/
  # programs/nix-ld.nix); environment.sessionVariables only covers login shells.
  programs.nix-ld.libraries = with pkgs; [
    libxkbcommon
    libX11
    libXi
    libXtst
  ];

  systemd.services.hermes-gateway = {
    description = "Hermes Agent Gateway - Messaging Platform Integration";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    startLimitIntervalSec = 0;
    serviceConfig = {
      Type = "simple";
      User = "root";
      Group = "root";
      ExecStart = "${hermesBin}/python -m hermes_cli.main gateway run";
      WorkingDirectory = "/root/.hermes";
      Environment = [
        "HOME=/root"
        "USER=root"
        "LOGNAME=root"
        "PATH=${basePath}"
        "VIRTUAL_ENV=${hermesVenv}"
        "HERMES_HOME=/root/.hermes"
        "HERMES_SUPERVISED_CHILD=1"
        "NIX_LD_LIBRARY_PATH=${nixLdLibraryPath}"
      ];
      Restart = "always";
      RestartSec = "5";
      RestartForceExitStatus = "75";
      RestartPreventExitStatus = "78";
      KillMode = "mixed";
      KillSignal = "SIGTERM";
      ExecReload = "${pkgs.coreutils}/bin/kill -USR1 $MAINPID";
      ExecStopPost = "${hermesBin}/python -m gateway.cgroup_cleanup";
      TimeoutStopSec = "90";
      StandardOutput = "journal";
      StandardError = "journal";
    };
  };

  systemd.services.hermes-mcp = {
    description = "Hermes MCP Bridge (pre-warmed stdio daemon)";
    after = [
      "network.target"
      "hermes-gateway.service"
    ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${hermesBin}/python /root/.hermes/mcp-daemon.py";
      Restart = "always";
      RestartSec = "3";
      User = "root";
      Environment = [
        "HOME=/root"
        "PATH=${basePath}"
        "NIX_LD_LIBRARY_PATH=${nixLdLibraryPath}"
      ];
      StandardOutput = "journal";
      StandardError = "journal";
    };
  };

  systemd.services.proxmox-mcp-plus = {
    description = "ProxmoxMCP-Plus MCP Server";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      Environment = "PROXMOX_MCP_CONFIG=${config.age.secrets.proxmox-mcp-config.path}";
      ExecStart = "${proxmoxVenv}/bin/proxmox-mcp-plus";
      Restart = "on-failure";
      RestartSec = "5";
      # Sandbox (config audit) - deliberately the conservative subset.
      # ProtectSystem=strict was tried and *fails*: the server runs with cwd=/
      # and opens its state relative to that, so it writes /proxmox-jobs.sqlite3
      # and /proxmox_mcp.log at the filesystem root (confirmed against the live
      # process's /proc/<pid>/fd). Locking the filesystem down therefore needs
      # it moved to a real state directory first - WorkingDirectory +
      # StateDirectory + ReadWritePaths - which would relocate an existing job
      # DB, so it is a separate change, not part of this audit.
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectHome = "read-only";
    };
  };

  # proxmox-mcp-plus is a streamable MCP server bound to :8811, reached by
  # Claude Code from other hosts. hermes-mcp is on a local Unix socket
  # (no firewall change needed); the gateway dials out (no inbound port).
  networking.firewall.allowedTCPPorts = [ 8811 ];
}
