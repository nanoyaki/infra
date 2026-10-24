{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.vaultwarden ];
  };

  modules.nixos.vaultwarden = _: {
    services.vaultwarden = {
      enable = true;
      dbBackend = "sqlite";
      backupDir = "/var/backup/builtin-vaultwarden";

      config = {
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = 8011;

        SMTP_HOST = "mail.nanoyaki.space";
        SMTP_PORT = 465;
        SMTP_SECURITY = "force_tls";
        SMTP_DEBUG = true;

        SMTP_USERNAME = "no-reply@theless.one";
        SMTP_FROM = "no-reply@theless.one";
        SMTP_FROM_NAME = "Vaultwarden Theless.one";

        SIGNUPS_ALLOWED = false;
        SIGNUPS_VERIFY = true;
        REQUIRE_DEVICE_EMAIL = true;

        ORG_CREATION_USERS = "hanakretzer@gmail.com";
      };
    };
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
      config = mkIf config.services.vaultwarden.enable {
        sops.secrets."vaultwarden/no-reply".sopsFile = ./secrets.yaml;
        # sops.secrets."vaultwarden/admin-token".sopsFile = ./secrets.yaml;

        sops.templates."vaultwarden.env".restartUnits = [ "vaultwarden.service" ];
        sops.templates."vaultwarden.env".file = (pkgs.formats.keyValue { }).generate "vaultwarden.env.tpl" {
          SMTP_PASSWORD = config.sops.placeholder."vaultwarden/no-reply";
          # ADMIN_TOKEN= "'${config.sops.placeholder."vaultwarden/admin-token"}'";
        };

        services.vaultwarden.environmentFile = config.sops.templates."vaultwarden.env".path;
      };
    };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.vaultwarden.enable && (config.domains.theless-one.enable or false)) {
        services.caddy.virtualHosts."vaultwarden.theless.one".useACMEHost = "theless.one";
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.vaultwarden.enable && (config.domains.theless-one.enable or false)) {
        services.caddy.virtualHosts."vaultwarden.theless.one".extraConfig = ''
          reverse_proxy 127.0.0.1:${toString config.services.vaultwarden.config.ROCKET_PORT}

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
      config = mkIf config.services.vaultwarden.enable {
        # FIXME: remote backup
        services.rustic.backups.vaultwarden.paths = [
          "/var/lib/vaultwarden"
          config.services.vaultwarden.backupDir
        ];
      };
    };

  modules.nixos.theless-one =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.vaultwarden.enable {
        services.vaultwarden.config.DOMAIN = "https://vaultwarden.theless.one";
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.vaultwarden.value = "de01";
  };
}
