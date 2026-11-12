{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.lidarr ];
  };

  modules.nixos.lidarr = {
    services.lidarr.enable = true;
    services.lidarr.settings.server.port = 8031;
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf mkForce;
    in

    {
      config = mkIf config.services.lidarr.enable {
        systemd.services.lidarr.serviceConfig = {
          UMask = mkForce "0027";

          CapabilityBoundingSet = "";
          NoNewPrivileges = true;
          PrivateDevices = true;
          PrivateTmp = true;
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          RemoveIPC = true;
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          LockPersonality = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@privileged"
            "~@debug"
            "~@mount"
            "@chown"
          ];

          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
          ProtectSystem = "strict";
          ReadOnlyPaths = [ "/mnt/raid/download" ];
          ReadWritePaths = [
            "/mnt/raid/arr-stack/libraries/music"
            config.services.lidarr.dataDir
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
      config = mkIf config.services.lidarr.enable {
        services.lidarr.group = "arr";
      };
    };

  modules.nixos.vpn-confinement =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.lidarr.enable {
        services.lidarr.settings.server.bindaddress = "192.168.15.1";
        systemd.services.lidarr.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.lidarr.settings.server.port;
            to = config.services.lidarr.settings.server.port;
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
            config.services.lidarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."lidarr.theless.one".useACMEHost = "theless.one";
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
            config.services.lidarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."lidarr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.lidarr.settings.server.port}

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
      config = mkIf config.services.lidarr.enable {
        services.rustic.backups.lidarr.paths = [ config.services.lidarr.dataDir ];
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.lidarr.value = "tailnet";
  };
}
