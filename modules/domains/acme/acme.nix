{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.acme ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.acme ];
  };

  modules.nixos.acme = {
    security.acme.acceptTerms = true;
    security.acme.defaults = {
      email = "contact@nanoyaki.space";

      dnsProvider = "porkbun";
      dnsResolver = "173.245.58.37:53";
      dnsPropagationCheck = true;
    };
  };

  modules.nixos.caddy =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.security.acme.acceptTerms {
        security.acme.defaults = {
          inherit (config.services.caddy) group;
          reloadServices = [ "caddy.service" ];
        };
      };
    };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.domains.nanoyaki-space.enable && config.security.acme.acceptTerms) {
        security.acme.certs."nanoyaki.space".extraDomainNames = [ "*.nanoyaki.space" ];
      };
    };

  modules.nixos.theless-one =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.domains.theless-one.enable && config.security.acme.acceptTerms) {
        security.acme.certs."theless.one".extraDomainNames = [ "*.theless.one" ];
      };
    };

  modules.nixos.serdexmethylpheni-date =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.domains.serdexmethylpheni-date.enable && config.security.acme.acceptTerms) {
        security.acme.certs."serdexmethylpheni.date".extraDomainNames = [ "*.serdexmethylpheni.date" ];
      };
    };

  modules.nixos.sops =
    {
      lib,
      pkgs,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf mkMerge optionalAttrs;
    in

    {
      config = mkIf config.security.acme.acceptTerms (mkMerge [
        (optionalAttrs (options ? domains.nanoyaki-space.enable) (
          mkIf (config.domains.nanoyaki-space.enable) {
            sops.secrets."porkbun/nanoyaki/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/nanoyaki/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."nanoyaki.space-acme.env".file =
              (pkgs.formats.keyValue { }).generate "nanoyaki.space-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/nanoyaki/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/nanoyaki/secret-api-key";
                };

            security.acme.certs."nanoyaki.space".environmentFile =
              config.sops.templates."nanoyaki.space-acme.env".path;
          }
        ))
        (optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
          mkIf (config.domains.serdexmethylpheni-date.enable) {
            sops.secrets."porkbun/serdexmethylphenidate/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/serdexmethylphenidate/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."serdexmethylpheni.date-acme.env".file =
              (pkgs.formats.keyValue { }).generate "serdexmethylpheni.date-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/serdexmethylphenidate/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/serdexmethylphenidate/secret-api-key";
                };

            security.acme.certs."serdexmethylpheni.date".environmentFile =
              config.sops.templates."serdexmethylpheni.date-acme.env".path;
          }
        ))
        (optionalAttrs (options ? domains.theless-one.enable) (
          mkIf (config.domains.theless-one.enable) {
            sops.secrets."porkbun/thelessone/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/thelessone/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."theless.one-acme.env".file =
              (pkgs.formats.keyValue { }).generate "theless.one-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/thelessone/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/thelessone/secret-api-key";
                };

            security.acme.certs."theless.one".environmentFile =
              config.sops.templates."theless.one-acme.env".path;
          }
        ))
      ]);
    };
}
