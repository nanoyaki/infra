{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.sabnzbd ];

    services.sabnzbd.settings.misc.download_dir = "/mnt/raid/download/nzbs/incomplete";
    services.sabnzbd.settings.misc.complete_dir = "/mnt/raid/download/nzbs/complete";
  };

  modules.nixos.sabnzbd =
    { lib, ... }:

    let
      inherit (lib) mapAttrs mergeAttrs;
    in

    {
      services.sabnzbd = {
        enable = true;
        configFile = null;

        allowConfigWrite = false;
        settings = {
          misc = {
            # Webinterface
            web_color = "Night";
            refresh_rate = 1;

            # Proxy
            host = "0.0.0.0";
            inet_exposure = 4;
            port = 8021;
            verify_xff_header = 1;
            # LAN and VPN
            local_ranges = "192.168.15.0/24, 10.0.0.0/24, 100.64.0.0/24";

            # Settings where i don't
            # know what they do
            sorters_converted = 1;
            direct_unpack_tested = 1;

            # Files
            permissions = 2770;
            no_dupes = 4;
            direct_unpack = 1;
            history_retention_number = 1;
            check_new_rel = 1;

            # Limits
            cache_limit = "1G";
            bandwidth_max = "10M";
            bandwidth_perc = 100;

            # Keep the disk usable
            complete_free = "100G";
            fulldisk_autoresume = 1;
          };

          logging.log_level = 2;

          servers."news.hitnews.com" = {
            enable = true;
            required = true;

            displayname = "Hitnews";
            name = "news.hitnews.com";
            host = "news.hitnews.com";
            # nntps
            port = 563;
            timeout = 60;
            connections = 50;
            ssl = true;
            ssl_verify = 3;

            expire_date = "2026-12-11";
          };

          categories =
            mapAttrs
              (
                name:
                mergeAttrs {
                  inherit name;
                  pp = "";
                  script = "Default";
                  dir = "";
                  newzbin = "";
                  priority = -100;
                }
              )
              {
                "*" = {
                  order = 0;
                  pp = 3;
                  script = "None";
                  priority = 0;
                };

                prowlarr.order = 1;
                sonarr.order = 2;
                radarr.order = 3;
                music.order = 4;
              };
        };
      };
    };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        systemd.services.sabnzbd.serviceConfig = {
          ProtectSystem = "strict";
          BindPaths = [ "/mnt/raid/download/nzbs" ];
          ProtectHome = true;
          PrivateTmp = true;
          PrivateDevices = true;
          NoNewPrivileges = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectKernelLogs = true;
          ProtectControlGroups = true;
          ProtectClock = true;
          ProtectHostname = true;
          ProtectProc = "invisible";
          ProcSubset = "pid";
          RestrictSUIDSGID = true;
          RestrictNamespaces = true;
          RestrictRealtime = true;
          LockPersonality = true;
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
          SystemCallArchitectures = "native";
          SystemCallFilter = [ "@system-service" ];
          CapabilityBoundingSet = "";
        };
      };
    };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.caddy.enable
            && config.services.sabnzbd.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."sabnzbd.theless.one".useACMEHost = "theless.one";
          };
    };

  modules.nixos.caddy =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.sabnzbd.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."sabnzbd.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.sabnzbd.settings.misc.port}

              import default_error_handler
            '';
          };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.sabnzbd.value = "tailnet";
  };

  modules.nixos.vpn-confinement =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        systemd.services.sabnzbd.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.sabnzbd.settings.misc.port;
            to = config.services.sabnzbd.settings.misc.port;
          }
        ];
      };
    };

  modules.nixos.theless-one =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        services.sabnzbd.settings.misc.host_whitelist = "theless.one";
      };
    };

  modules.nixos.media =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        services.sabnzbd.group = "arr";
      };
    };

  modules.nixos.nix =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        nixpkgs.allowUnfreePkgNames = [ "unrar" ];
      };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.sabnzbd.enable) {
        services.rustic.backups.sabnzbd.paths = [ "/var/lib/${config.services.sabnzbd.stateDir}" ];
      };
    };

  modules.nixos.nix-secrets =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sabnzbd.enable {
        security.nix-secrets.secrets = {
          "sabnzbd/api-key" = { };
          "sabnzbd/nzb-key" = { };
          "sabnzbd/username" = { };
          "sabnzbd/password" = { };
          "sabnzbd/hitnews-username" = { };
          "sabnzbd/hitnews-password" = { };
        };

        security.nix-secrets.templates."secrets.ini".owner = config.services.sabnzbd.user;
        security.nix-secrets.templates."secrets.ini".content = ''
          [misc]
          username = ${config.security.nix-secrets.secrets."sabnzbd/username"}
          password = ${config.security.nix-secrets.secrets."sabnzbd/password"}

          api_key = ${config.security.nix-secrets.secrets."sabnzbd/api-key"}
          nzb_key = ${config.security.nix-secrets.secrets."sabnzbd/nzb-key"}

          [servers]
          [[news.hitnews.com]]
          username = ${config.security.nix-secrets.secrets."sabnzbd/hitnews-username"}
          password = ${config.security.nix-secrets.secrets."sabnzbd/hitnews-password"}
        '';

        services.sabnzbd.secretFiles = [ config.security.nix-secrets.templates."secrets.ini".path ];
      };
    };
}
