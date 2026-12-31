# Base config for `home` (T1: provisioning skeleton).
# Every later ticket (T2-T20 in txtsamu/claude-research#10-#28) adds a module
# under ./ and imports it below - dns.nix, proxy.nix, tunnel.nix,
# mcp.nix, tiktok-bot.nix, evomem.nix, k3s.nix, secrets.nix.
{ lib, pkgs, ... }:
{
  imports = [
    ./secrets.nix # T2  - done
    ./storage.nix # host NFS4 mounts to TrueNAS
    ./databases.nix # host PostgreSQL 16, MariaDB, localhost Nginx, Podman/Quadlet
    ./backups.nix # nightly DB dumps + Restic SFTP to TrueNAS
    ./dns.nix # T3  - done
    ./proxy.nix # T4  - done
    ./tunnel.nix # T5  - done
    ./evomem.nix # T7  - done
    ./mcp.nix # T8  - done
    ./camofox.nix # T9  - done
    ./headroom.nix # T11 - done
    ./tiktok-bot.nix # T10 - done
    ./provision.nix # out-of-store app artifacts (venvs, source checkouts)
    ./logging.nix # journal size cap + Technitium log retention
    ./nouride.nix # Nouride agent daemon (/srv/nouride), units written out for NixOS
    ./google-mcp-proxy.nix # persistent HTTP MCP front-end for Google Workspace
    # Wave 4A migrated apps
    ./apps/cka-visual.nix
    ./apps/uptime-kuma.nix
    ./apps/vm-bot.nix
    ./apps/copyparty.nix
    ./apps/couchdb.nix
    ./apps/memos.nix
    # Wave 4B migrated apps
    ./apps/bookstack.nix
    ./apps/passbolt.nix
    ./apps/gowa.nix
    ./apps/cekping-agent.nix
    # Wave 5A migrated apps
    ./apps/forgejo.nix
    ./apps/perses.nix
    # Wave 5B migrated apps
    ./apps/nextcloud.nix
    # Wave 5C migrated apps
    ./apps/immich.nix
    # Phase 6 monitoring stack
    ./apps/monitoring-tsdb.nix
    ./apps/monitoring-exporters.nix
    ./apps/monitoring-scrape.nix
    ./apps/arcane.nix
  ];

  # Fix for initrd hang on boot: this VM uses a virtio-scsi-pci controller
  # (Proxmox `scsihw: virtio-scsi-pci`), so the initrd needs virtio_scsi
  # loaded early or /dev/disk/by-partlabel/disk-main-root never appears.
  # Hand-written config, never ran nixos-generate-config to auto-detect this.
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_scsi"
    "virtio_blk"
    "sd_mod"
    "sr_mod"
  ];

  # Matches warp-vm. Real bug hit standing up T13 (k3s): leaving this unset
  # means NixOS never creates /etc/localtime at all (not even a UTC
  # symlink), and containerd's default bind-mount of the host's
  # /etc/localtime into every pod then fails outright ("error mounting
  # /etc/localtime to rootfs ... not a directory") - broke democratic-csi's
  # node pod specifically. Needed on any NixOS host that runs k3s/containerd,
  # not just this one.
  time.timeZone = "Asia/Jakarta";

  networking.hostName = "home";
  # Predictable interface names disabled to match warp-vm's `eth0` (its cloud
  # image also disables them) - avoids depending on virtio PCI enumeration.
  networking.usePredictableInterfaceNames = false;
  networking.useDHCP = false;
  networking.interfaces.eth0.ipv4.addresses = [
    {
      # T19 (txtsamu/claude-research#27): cutover. This was the temp
      # parallel-build IP 192.168.50.202 (plan §4 phase 2-3) until every
      # service on `home` was verified working; now the real, permanent
      # LAN IP, taken over from `warp-vm` once its own remaining services
      # (technitium/caddy/cloudflared/evomem/hermes/proxmox-mcp)
      # were stopped and its network interface brought down to free it.
      address = "192.168.50.200";
      prefixLength = 24;
    }
  ];
  networking.defaultGateway = "192.168.50.1";
  # Primary LAN resolver first; public fallbacks after it.
  #
  # Real bug found while working T3 (txtsamu/claude-research#11): this was
  # "192.168.50.80" until now, carried over from T1's bootstrap-time
  # /etc/resolv.conf without ever being verified against the live service.
  # .80 doesn't answer DNS at all (times out) - warp-vm's actual Technitium
  # instance listens on warp-vm's own primary IP, .200 (host networking,
  # confirmed via `nslookup nas.lan 192.168.50.200`). The T1-era quirk about
  # accepting LAN queries but silently failing public-domain lookups (see
  # #9) was real and is still worth remembering once `home`'s own
  # Technitium (T3) is what everyone actually queries - just filed under
  # the wrong IP until this fix.
  networking.nameservers = [
    "192.168.50.200"
    "1.1.1.1"
    "8.8.8.8"
  ];

  # Deliberate trade-off on the public fallbacks: they are only reached when
  # Technitium itself is down, and during that window DNS filtering is bypassed
  # (no blocklists). Kept as-is because resolution surviving a resolver
  # restart matters more here than blocking during that window.
  #
  # LAN short names: Technitium's zone is a *suffix* (`nas.lan` exists, bare
  # `nas` is NXDOMAIN) and the MikroTik DHCP network hands out no `search`
  # domain, so bare names can only come from here - nsswitch consults `files`
  # before `dns`. Same list every other homelab host keeps in /etc/hosts:
  # ranked by IP, one name per line, sections kept. Source of truth is a live
  # peer (`ssh moo@192.168.50.20 cat /etc/hosts`) - re-pull and diff before
  # editing, a name at an IP does get replaced.
  networking.extraHosts = ''
    ### Home Network Hosts ###
    192.168.50.1    mikrotik
    192.168.50.10   nas
    192.168.50.20   fedora
    192.168.50.30   px1
    192.168.50.40   arm1
    192.168.50.41   arm2
    192.168.50.42   arm3
    192.168.50.43   arm4
    192.168.50.50   px2

    ### VPS ###
    103.250.10.200  vpz
  '';
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 22 ];

  services.qemuGuest.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "prohibit-password";
      KbdInteractiveAuthentication = false;
    };
  };

  users.mutableUsers = false;
  users.users.moo = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    # Key material lives in ./keys/admin.pub (not inlined) so the same file can
    # be handed to a new user or rotated with a one-file diff. Both accounts
    # currently share it - split it per user if a second operator is added.
    openssh.authorizedKeys.keyFiles = [ ./keys/admin.pub ];
  };
  users.users.root.openssh.authorizedKeys.keyFiles = [ ./keys/admin.pub ];
  security.sudo.wheelNeedsPassword = false;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # Bounds /boot and the number of system generations GC has to keep.
  boot.loader.systemd-boot.configurationLimit = 10;

  nix.settings = {
    # Flakes are how this host is built; without this every `nix` call
    # needed --extra-experimental-features.
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
    trusted-users = [
      "root"
      "@wheel"
    ];
  };

  # / was at 81% (k3s alone ~33G) with no GC timer at all. Venvs under /opt
  # are safe from this: provision.nix keeps their base python rooted and
  # rebuilds them if nixpkgs moves it.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
    persistent = true;
  };

  # 8G swapfile on the root disk (38G free at the time this was added,
  # 16GiB physical RAM, real overcommit already observed - Checkmk flags
  # memory CRIT at 157% committed across all containers). A host-level
  # safety net against OOM-killer thrashing under bursty load, not meant
  # to be worked hard continuously.
  #
  # Real gotcha this needed pairing with: k3s.nix's kubelet-arg below.
  # kubelet refuses to start at all on a node with swap enabled unless
  # explicitly told to tolerate it (`--fail-swap-on=false`) - adding a
  # swapfile without that flag would have broken the whole cluster again,
  # the same class of "one change, unexpected blast radius" as the T19
  # node-IP/MetalLB incident. Deliberately *not* enabling the NodeSwap
  # feature gate alongside it - that would let individual pod cgroups use
  # swap directly, which is still rough in current k3s/kubelet (real
  # upstream reports of pods ignoring configured swap limits) and isn't
  # needed for the actual goal here (host-level headroom, not per-pod
  # swap accounting).
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 8 * 1024;
    }
  ];

  environment.systemPackages = with pkgs; [
    git
    vim
    curl
    fastfetch
    htop
    btop
  ];

  system.stateVersion = "26.05";
}
