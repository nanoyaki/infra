{ config, ... }:

{
  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.pocket-id ];
  };

  modules.nixos.pocket-id = {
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

  modules.nixos.serdexmethylpheni-date =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.pocket-id.enable && config.domains.serdexmethylpheni-date.enable) {
        services.pocket-id.settings.APP_URL = "https://id.serdexmethylpheni.date";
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
      cfg = config.services.pocket-id;
    in

    {
      config = optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
        mkIf (cfg.enable && config.domains.serdexmethylpheni-date.enable) {
          services.caddy.virtualHosts."id.serdexmethylpheni.date".extraConfig = ''
            reverse_proxy 127.0.0.1:${toString cfg.settings.PORT}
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
      inherit (lib) optionalAttrs mkIf;
      cfg = config.services.pocket-id;
    in

    {
      config = optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
        mkIf (cfg.enable && config.domains.serdexmethylpheni-date.enable) {
          services.caddy.virtualHosts."id.serdexmethylpheni.date".useACMEHost = "serdexmethylpheni.date";
        }
      );
    };

  modules.nixos.sops =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.pocket-id.enable {
        sops.secrets."pocket-id/encryption".sopsFile = ./secrets.yaml;
        sops.secrets."pocket-id/encryption".owner = "pocket-id";

        services.pocket-id.credentials.ENCRYPTION_KEY = config.sops.secrets."pocket-id/encryption".path;
      };
    };
}
