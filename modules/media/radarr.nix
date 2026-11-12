{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.radarr ];
  };

  modules.nixos.radarr = {
    services.radarr.enable = true;
    services.radarr.settings.server.port = 8033;
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf mkForce;
    in

    {
      config = mkIf config.services.radarr.enable {
        systemd.services.radarr.serviceConfig = {
          CapabilityBoundingSet = "";
          NoNewPrivileges = true;
          ProtectClock = true;
          ProtectKernelLogs = true;
          PrivateDevices = true;
          PrivateUsers = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectControlGroups = true;
          RestrictSUIDSGID = true;
          RemoveIPC = true;
          ProtectHostname = true;
          ProtectProc = "invisible";
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
          RestrictRealtime = true;
          LockPersonality = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@privileged"
            "~@debug"
            "~@mount"
          ];

          UMask = mkForce "0027";
          PrivateTmp = true;
          ProtectHome = true;
          ProtectSystem = "strict";
          ReadOnlyPaths = [ "/mnt/raid/download" ];
          ReadWritePaths = [
            "/mnt/raid/media/movie"
            config.services.radarr.dataDir
          ];
        };
      };
    };

  modules.nixos.media =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.radarr.enable {
        services.radarr.group = "arr";
      };
    };

  modules.nixos.vpn-confinement =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.radarr.enable {
        services.radarr.settings.server.bindaddress = "192.168.15.1";
        systemd.services.radarr.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.radarr.settings.server.port;
            to = config.services.radarr.settings.server.port;
          }
        ];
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
            config.services.radarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."radarr.theless.one".useACMEHost = "theless.one";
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
            config.services.radarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."radarr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.radarr.settings.server.port}

              import default_error_handler
            '';
          };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.radarr.enable {
        services.rustic.backups.radarr.paths = [ config.services.radarr.dataDir ];
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.radarr.value = "tailnet";
  };
}
