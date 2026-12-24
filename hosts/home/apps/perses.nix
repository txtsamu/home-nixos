{ lib, ... }:
{
  services.perses = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 8083;
    settings = {
      security = {
        readonly = false;
      };
      datasource = {
        proxy = {
          allowed_networks = [
            "127.0.0.1/32"
            "::1/128"
          ];
        };
      };
      database = {
        file = {
          folder = "/var/lib/perses/data";
          extension = "json";
        };
      };
    };
  };

  # NixOS runs Perses with DynamicUser = true and StateDirectory = "perses",
  # so a static tmpfiles rule cannot own /var/lib/perses/data. Extend the
  # systemd-managed state directory instead so it is created for the dynamic user.
  systemd.services.perses.serviceConfig = {
    StateDirectory = lib.mkForce "perses perses/data";
    MemoryMax = "512M";
  };
}
