{ lib, pkgs, ... }:
let
  # Pin upstream Perses v0.55.2 (security fixes GHSA-4wxp/282r/23qq/vc4g +
  # updated v0.55.2 plugins) while nixpkgs 26.11 is still on 0.55.1.
  perses-0_55_2 = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "perses";
    version = "0.55.2";

    src = pkgs.fetchurl {
      url = "https://github.com/perses/perses/releases/download/v${version}/perses_${version}_linux_amd64.tar.gz";
      sha256 = "89152c66a9167bc14d5001e4d2e406f3d3a93274c53f3636c619c605f5ba6155";
    };

    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 perses "$out/bin/perses"
      install -Dm755 percli "$out/bin/percli"
      install -d "$out/share/perses/plugins-archive"
      cp -r plugins-archive/* "$out/share/perses/plugins-archive/"
      runHook postInstall
    '';

    meta = {
      description = "CNCF sandbox for observability visualisation";
      homepage = "https://perses.dev/";
      mainProgram = "perses";
    };
  };
in
{
  services.perses = {
    enable = true;
    package = perses-0_55_2;
    listenAddress = "127.0.0.1";
    port = 8083;
    settings = {
      security = {
        readonly = false;
      };
      plugin = {
        path = "/run/perses/plugins";
        archive_path = "${perses-0_55_2}/share/perses/plugins-archive";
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
