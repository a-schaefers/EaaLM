{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.report;
  port = 8080;
  backup = pkgs.writeShellScript "backup" ''
    set -eu
    pg_dumpall > /var/backup/all.sql
    rm -f ${lib.escapeShellArgs cfg.databases}
  '';
in
{
  # What the module adds to the system.
  options.services.report = {
    enable = lib.mkEnableOption "the report server";
    databases = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "accounts"
        "orders"
      ];
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      curl
      jq
    ];

    systemd.services.report = {
      wantedBy = [ "multi-user.target" ];
      serviceConfig.ExecStart = "${backup} --port ${toString port}";
    };

    networking.firewall.allowedTCPPorts =
      if cfg.databases == [ ] then
        [ ]
      else
        [
          port
          443
        ];
  };
}
