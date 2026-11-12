{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.sonarr ];
  };

  modules.nixos.sonarr = {
    services.sonarr.enable = true;
    services.sonarr.settings.server.port = 8034;
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf mkForce;
    in

    {
      config = mkIf config.services.sonarr.enable {
        systemd.services.sonarr.serviceConfig = {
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
            "/mnt/raid/media/tv"
            config.services.sonarr.dataDir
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
      config = mkIf config.services.sonarr.enable {
        services.sonarr.group = "arr";
      };
    };

  modules.nixos.vpn-confinement =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.sonarr.enable {
        services.sonarr.settings.server.bindaddress = "192.168.15.1";
        systemd.services.sonarr.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.sonarr.settings.server.port;
            to = config.services.sonarr.settings.server.port;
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
            config.services.sonarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."sonarr.theless.one".useACMEHost = "theless.one";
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
            config.services.sonarr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."sonarr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.sonarr.settings.server.port}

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
      config = mkIf config.services.sonarr.enable {
        services.rustic.backups.sonarr.paths = [ config.services.sonarr.dataDir ];
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.sonarr.value = "tailnet";
  };
}
