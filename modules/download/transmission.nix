{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.transmission ];

    systemd.services.transmission.unitConfig.RequiresMountsFor = "/mnt/raid";
    services.transmission.settings.download-dir = "/mnt/raid/media-manager/download/complete";
    services.transmission.settings.incomplete-dir = "/mnt/raid/media-manager/download/incomplete";
  };

  modules.nixos.transmission =
    { pkgs, ... }:

    {
      systemd.services.transmission.environment.TR_SAVE_VERSION_FORMAT = "4";

      services.transmission = {
        enable = true;
        package = pkgs.transmission_4;

        settings = {
          rpc-enabled = true;
          rpc-bind-address = "0.0.0.0";
          rpc-port = 8022;
          rpc-host-whitelist-enabled = false;
          rpc-whitelist-enabled = true;
          rpc-whitelist = "127.0.0.1,10.0.0.*,192.168.15.*";
          rpc-authentication-required = true;

          speed-limit-down-enabled = true;
          speed-limit-down = 15000;
          speed-limit-up-enabled = true;
          speed-limit-up = 2500;
          download-queue-enabled = false;
          incomplete-dir-enabled = true;

          ratio-limit-enabled = true;
          ratio-limit = 2.0;

          blocklist-enabled = true;
          blocklist-url = "https://github.com/Naunter/BT_BlockLists/raw/refs/heads/master/bt_blocklists.gz";
        };
      };
    };

  modules.nixos.vpn-confinement =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.transmission.enable {
        systemd.services.transmission.vpnConfinement = {
          enable = true;
          vpnNamespace = "wg";
        };

        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.transmission.settings.rpc-port;
            to = config.services.transmission.settings.rpc-port;
          }
        ];
      };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.transmission.enable) {
        services.rustic.backups.transmission.paths = [ config.services.transmission.home ];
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
            && config.services.transmission.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."transmission.theless.one".useACMEHost = "theless.one";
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
        mkIf (config.services.transmission.enable && (config.domains.theless-one.enable or false))
          {
            services.caddy.virtualHosts."transmission.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy ${
                if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
              }:${toString config.services.transmission.settings.rpc-port}

              import default_error_handler
            '';
          };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.transmission.value = "tailnet";
  };

  modules.nixos.sops =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.transmission.enable {
        sops.secrets."transmission/username".sopsFile = ./secrets.yaml;
        sops.secrets."transmission/password".sopsFile = ./secrets.yaml;

        sops.templates."credentials.json".file = (pkgs.formats.json { }).generate "credentials.json.tpl" {
          rpc-username = config.sops.placeholder."transmission/username";
          rpc-password = config.sops.placeholder."transmission/password";
        };

        services.transmission.credentialsFile = config.sops.templates."credentials.json".path;
      };
    };

  modules.nixos.media =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.transmission.enable {
        services.transmission.group = "arr";
      };
    };
}
