{ ... }:
{
  systemd.tmpfiles.rules = [ "d /var/www/cka-visual 0755 caddy caddy -" ];

  services.caddy.virtualHosts."cka.lan" = {
    logFormat = ''
      output file /var/log/caddy/access-cka.lan.log {
        roll_size 10MB
        roll_keep 5
        roll_keep_for 336h
      }
    '';
    extraConfig = ''
      tls internal
      root * /var/www/cka-visual
      file_server
    '';
  };
}
