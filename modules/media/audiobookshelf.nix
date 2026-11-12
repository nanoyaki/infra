{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.audiobookshelf ];

    systemd.services.audiobookshelf.unitConfig.RequiresMountsFor = "/mnt/raid/audiobookshelf";
    fileSystems."/var/lib/audiobookshelf" = {
      device = "/mnt/raid/audiobookshelf";
      fsType = "none";
      options = [
        "bind"
        "nofail"
        "_netdev"
        "x-systemd.automount"
        "x-systemd.requires=mnt-raid.mount"
      ];
    };

    services.rustic.backups.audiobookshelf.paths = [ "/mnt/raid/audiobookshelf" ];
  };

  modules.nixos.audiobookshelf = {
    services.audiobookshelf = {
      enable = true;
      port = 8018;
    };
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.audiobookshelf.enable {
        systemd.services.audiobookshelf.serviceConfig = {
          NoNewPrivileges = true;
          PrivateDevices = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectKernelLogs = true;
          ProtectControlGroups = true;
          ProtectClock = true;
          ProtectHostname = true;
          ProtectProc = "invisible";
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          LockPersonality = true;
          SystemCallArchitectures = "native";
          CapabilityBoundingSet = [ "" ];
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];

          PrivateTmp = true;
          ProtectHome = true;
          ProtectSystem = "strict";
          ReadWritePaths = [
            "/var/lib/audiobookshelf"
            "/mnt/raid/audiobookshelf"
          ];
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
            config.services.audiobookshelf.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."audiobookshelf.theless.one".useACMEHost = "theless.one";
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
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? domains.theless-one.enable) (
        mkIf
          (
            config.services.audiobookshelf.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."audiobookshelf.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy 127.0.0.1:${toString config.services.audiobookshelf.port}

              import default_error_handler
            '';
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.audiobookshelf.value = "tailnet";
  };
}
