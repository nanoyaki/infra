{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.prowlarr ];
  };

  modules.nixos.prowlarr = {
    services.prowlarr = {
      enable = true;
      settings.server.port = 8032;
    };
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.prowlarr.enable {
        systemd.services.prowlarr.serviceConfig = {
          NoNewPrivileges = true;
          PrivateTmp = true;
          PrivateDevices = true;
          ProtectHome = true;
          ProtectSystem = "strict";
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
        };
      };
    };

  modules.nixos.vpn-confinement =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.prowlarr.enable {
        systemd.services.prowlarr.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.prowlarr.settings.server.port;
            to = config.services.prowlarr.settings.server.port;
          }
        ];
      };
    };

  modules.nixos.acme =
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
            config.services.prowlarr.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."prowlarr.theless.one".useACMEHost = "theless.one";
          }
      );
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
            config.services.prowlarr.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."prowlarr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.prowlarr.settings.server.port}

              import default_error_handler
            '';
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.prowlarr.value = "tailnet";
  };
}
