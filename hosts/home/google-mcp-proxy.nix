{ pkgs, ... }:
{
  systemd.services.google-mcp-proxy = {
    description = "Persistent HTTP MCP proxy for Google Workspace";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "simple";
      User = "root";
      WorkingDirectory = "/srv/google-mcp-proxy";
      ExecStart = "${pkgs.python3}/bin/python3 /srv/google-mcp-proxy/http_server.py";
      Restart = "always";
      RestartSec = 3;
      UMask = "0077";
      StandardOutput = "journal";
      StandardError = "journal";
      SyslogIdentifier = "google-mcp-proxy";
    };
  };

  # Make the Nouride runtime wait for the local Google MCP proxy on boot.
  systemd.services.nouride = {
    wants = [ "google-mcp-proxy.service" ];
    after = [ "google-mcp-proxy.service" ];
  };
}
