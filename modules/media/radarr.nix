{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.radarr ];
  };

  modules.nixos.radarr = {
    services.radarr.enable = true;
    services.radarr.settings.server.port = 8033;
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
