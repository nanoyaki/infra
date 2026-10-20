{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.pds ];
  };

  modules.nixos.pds = {
    services.bluesky-pds = {
      enable = true;
      pdsadmin.enable = true;

      settings = {
        PDS_PORT = 19597;
        PDS_EMAIL_FROM_ADDRESS = "no-reply@theless.one";
        PDS_ADMIN_EMAIL = "contact@nanoyaki.space";
      };
    };
  };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.bluesky-pds.enable {
        services.bluesky-pds.settings.PDS_HOSTNAME = "pds.nanoyaki.space";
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
      inherit (lib) mkIf optionalAttrs;
    in

    {
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.bluesky-pds.enable) {
          services.caddy.virtualHosts."pds.nanoyaki.space" = {
            listenAddresses = [
              "0.0.0.0"
              "::"
            ];

            extraConfig = ''
              import default_error_handler

              reverse_proxy 127.0.0.1:${toString config.services.bluesky-pds.settings.PDS_PORT}
            '';
          };
        }
      );
    };

  modules.nixos.acme =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf optionalAttrs;
    in

    {
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.bluesky-pds.enable) {
          services.caddy.virtualHosts."pds.nanoyaki.space".useACMEHost = "nanoyaki.space";
        }
      );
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
      config = mkIf config.services.bluesky-pds.enable {
        sops.secrets = {
          "pds/jwt".sopsFile = ./secrets.yaml;
          "pds/admin-password".sopsFile = ./secrets.yaml;
          "pds/k256-key".sopsFile = ./secrets.yaml;
          "pds/smtp-dsn".sopsFile = ./secrets.yaml;
        };

        sops.templates."bluesky-pds.env".file = (pkgs.formats.keyValue { }).generate "bluesky-pds.env.tpl" {
          PDS_JWT_SECRET = config.sops.placeholder."pds/jwt";
          PDS_ADMIN_PASSWORD = config.sops.placeholder."pds/admin-password";
          PDS_PLC_ROTATION_KEY_K256_PRIVATE_KEY_HEX = config.sops.placeholder."pds/k256-key";
          PDS_EMAIL_SMTP_URL = config.sops.placeholder."pds/smtp-dsn";
        };

        services.bluesky-pds.environmentFiles = [ config.sops.templates."bluesky-pds.env".path ];
      };
    };
}
