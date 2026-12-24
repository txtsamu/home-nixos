{ config, ... }:
{
  virtualisation.quadlet.containers.cekping-agent = {
    containerConfig = {
      image = "ghcr.io/awandataindonesia/cekping-agent@sha256:7384164758bc3785138eb4e92b9be45569e4553550cceca307c5d256fd266560";
      networks = [ "host" ];
      addCapabilities = [ "NET_RAW" ];
      environmentFiles = [ config.age.secrets.cekping-env.path ];
    };
    serviceConfig = {
      Restart = "always";
      RestartSec = 10;
      MemoryMax = "128M";
    };
  };
}
