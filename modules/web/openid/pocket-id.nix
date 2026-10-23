{ config, ... }:

{
  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.pocket-id ];
  };

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.pocket-id ];
  };

  modules.nixos.pocket-id = _: {
    services.pocket-id.enable = true;
    services.pocket-id.settings = {
      TRUST_PROXY = true;
      ANALYTICS_DISABLED = true;
      PORT = 6767;
    };
  };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date".cname.id.value = "@";
  };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.id.value = "de01";
  };

  modules.nixos.serdexmethylpheni-date =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
      cfg = config.services.pocket-id;
    in

    {
      config = mkIf (cfg.enable && config.domains.serdexmethylpheni-date.enable) {
        services.pocket-id.settings.APP_URL = "https://id.serdexmethylpheni.date";
      };
    };

  modules.nixos.theless-one =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
      cfg = config.services.pocket-id;
    in

    {
      config = mkIf (cfg.enable && (config.domains.theless-one.enable or false)) {
        services.pocket-id.settings.APP_URL = "https://id.theless.one";
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkMerge mkIf;
      cfg = config.services.pocket-id;
    in

    {
      config = mkMerge [
        (mkIf (cfg.enable && (config.domains.serdexmethylpheni-date.enable or false)) {
          services.caddy.virtualHosts."id.serdexmethylpheni.date".extraConfig = ''
            reverse_proxy 127.0.0.1:${toString cfg.settings.PORT}

            import default_error_handler
          '';
        })
        (mkIf (cfg.enable && (config.domains.theless-one.enable or false)) {
          services.caddy.virtualHosts."id.theless.one".extraConfig = ''
            reverse_proxy 127.0.0.1:${toString cfg.settings.PORT}

            import default_error_handler
          '';
        })
      ];
    };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkMerge mkIf;
      cfg = config.services.pocket-id;
    in

    {
      config = mkMerge [
        (mkIf (cfg.enable && (config.domains.serdexmethylpheni-date.enable or false)) {
          services.caddy.virtualHosts."id.serdexmethylpheni.date".useACMEHost = "serdexmethylpheni.date";
        })
        (mkIf (cfg.enable && (config.domains.theless-one.enable or false)) {
          services.caddy.virtualHosts."id.theless.one".useACMEHost = "theless.one";
        })
      ];
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.pocket-id.enable {
        services.rustic.backups.pocket-id.paths = [ config.services.pocket-id.dataDir ];
      };
    };

  modules.nixos.sops =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.pocket-id.enable {
        sops.secrets."pocket-id/${config.networking.hostName}" = {
          sopsFile = ./secrets.yaml;
          owner = "pocket-id";
        };

        services.pocket-id.settings.ENCRYPTION_KEY_FILE =
          config.sops.secrets."pocket-id/${config.networking.hostName}".path;
      };
    };
}
