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
          services.caddy.virtualHosts."pds.nanoyaki.space".extraConfig = ''
            reverse_proxy 127.0.0.1:${toString config.services.bluesky-pds.settings.PDS_PORT}

            import default_error_handler
          '';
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

  modules.nixos.nix-secrets =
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
        security.nix-secrets.secrets = {
          "pds/jwt" = { };
          "pds/admin-password" = { };
          "pds/k256-key" = { };
          "pds/smtp-dsn" = { };
        };

        security.nix-secrets.templates."bluesky-pds.env".content =
          (pkgs.formats.keyValue { }).generate "bluesky-pds.env.tpl"
            {
              PDS_JWT_SECRET = toString config.security.nix-secrets.secrets."pds/jwt";
              PDS_ADMIN_PASSWORD = toString config.security.nix-secrets.secrets."pds/admin-password";
              PDS_PLC_ROTATION_KEY_K256_PRIVATE_KEY_HEX =
                toString
                  config.security.nix-secrets.secrets."pds/k256-key";
              PDS_EMAIL_SMTP_URL = toString config.security.nix-secrets.secrets."pds/smtp-dsn";
            };

        services.bluesky-pds.environmentFiles = [
          config.security.nix-secrets.templates."bluesky-pds.env".path
        ];
      };
    };
}
