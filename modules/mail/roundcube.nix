{
  self,
  config,
  ...
}:

{
  modules.nixos.mail = {
    imports = [ config.modules.nixos.roundcube ];
  };

  modules.nixos.roundcube =
    { pkgs, ... }:

    {
      services.roundcube = {
        enable = true;
        configureNginx = false;

        plugins = [ "managesieve" ];
        dicts = with pkgs.aspellDicts; [
          en
          de
        ];

        extraConfig = ''
          $config['log_logins'] = true;

          $config['smtp_user'] = "%u";
          $config['smtp_pass'] = "%p";

          $config['managesieve_port'] = 4190;
          $config['managesieve_usetls'] = true;
        '';
      };
    };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf mkForce;
    in

    {
      config = mkIf config.services.roundcube.enable {
        systemd.services.phpfpm-roundcube.serviceConfig = {
          NoNewPrivileges = true;
          PrivateTmp = true;
          PrivateDevices = true;
          ProtectSystem = mkForce "strict";
          ProtectHome = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectKernelLogs = true;
          ProtectControlGroups = true;
          ProtectClock = true;
          ProtectHostname = true;
          ProtectProc = "invisible";
          ProcSubset = "pid";
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          RestrictAddressFamilies = [
            "AF_UNIX"
            "AF_INET"
            "AF_INET6"
          ];
          LockPersonality = true;
          MemoryDenyWriteExecute = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [ "@system-service" ];
          CapabilityBoundingSet = [
            "CAP_CHOWN"
            "CAP_SETUID"
            "CAP_SETGID"
            "CAP_KILL"
          ];
          UMask = "0017";
          ReadWritePaths = [ "/var/lib/roundcube" ];
        };
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf ((config.domains.nanoyaki-space.enable or false) && config.services.roundcube.enable)
          {
            services.phpfpm.pools.roundcube.settings."listen.owner" = "caddy";
            services.phpfpm.pools.roundcube.settings."listen.group" = "caddy";

            services.caddy.virtualHosts."mail.nanoyaki.space".extraConfig = ''
              handle {
                root * ${config.services.roundcube.package}/public_html

                encode zstd gzip
                file_server

                php_fastcgi unix/${config.services.phpfpm.pools.roundcube.socket} {
                  root ${config.services.roundcube.package}/public_html
                  resolve_root_symlink
                  capture_stderr
                }
              }

              import default_error_handler
            '';
          };
    };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        services.roundcube.hostName = "mail.nanoyaki.space";
        services.roundcube.extraConfig = ''
          $config['imap_host'] = "ssl://mail.nanoyaki.space";
          $config['smtp_host'] = "ssl://mail.nanoyaki.space";

          $config['managesieve_host'] = "tls://mail.nanoyaki.space";
        '';
      };
    };

  modules.nixos.mailserver =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        services.roundcube.maxAttachmentSize = config.mailserver.messageSizeLimit / 1024 / 1024;
      };
    };

  modules.nixos.fail2ban =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        nixpkgs.overlays = [ self.overlays.fail2ban ];

        services.fail2ban.jails.roundcube.enabled = true;
        services.fail2ban.jails.roundcube.settings = {
          filter = "roundcube-auth";
          action = "nftables-allports";
        };
      };
    };

  perSystem =
    { pkgs, ... }:

    {
      packages.fail2ban = pkgs.fail2ban.overrideAttrs (
        _finalAttrs: prevAttrs: {
          patches = (prevAttrs.patches or [ ]) ++ [ ./roundcube.patch ];
        }
      );
    };

  overlays.fail2ban =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages) fail2ban;
    };
}
