# Host-level NFS4 mounts to TrueNAS (192.168.50.10).
# Replaces static NFS PVs from k3s so native services and Quadlets access NAS
# datasets directly with zero data copy.
{ ... }:
let
  nfsOpts = [
    "_netdev"
    "nofail"
    "x-systemd.automount"
    "x-systemd.idle-timeout=0"
  ];
in
{
  boot.supportedFilesystems = [ "nfs" ];
  services.rpcbind.enable = true;

  fileSystems."/mnt/photos" = {
    device = "192.168.50.10:/mnt/data/photos";
    fsType = "nfs4";
    options = nfsOpts;
  };

  fileSystems."/mnt/immich-upload" = {
    device = "192.168.50.10:/mnt/data/immich-upload";
    fsType = "nfs4";
    options = nfsOpts;
  };

  fileSystems."/mnt/nextcloud" = {
    device = "192.168.50.10:/mnt/data/nextcloud";
    fsType = "nfs4";
    options = nfsOpts;
  };
}
