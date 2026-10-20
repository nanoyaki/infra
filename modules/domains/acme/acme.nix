{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.acme ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.acme ];
  };

  configurations.nixos.tubaki = {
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

  modules.nixos.aslija-com =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.domains.aslija-com.enable && config.security.acme.acceptTerms) {
        security.acme.certs."aslija.com".extraDomainNames = [ "*.aslija.com" ];
      };
    };

  modules.nixos.hanakretzer-de =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.domains.hanakretzer-de.enable && config.security.acme.acceptTerms) {
        security.acme.certs."hanakretzer.de".extraDomainNames = [ "*.hanakretzer.de" ];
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
        (optionalAttrs (options ? domains.hanakretzer-de.enable) (
          mkIf (config.domains.hanakretzer-de.enable) {
            sops.secrets."porkbun/hanakretzer/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/hanakretzer/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."hanakretzer.de-acme.env".file =
              (pkgs.formats.keyValue { }).generate "hanakretzer.de-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/hanakretzer/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/hanakretzer/secret-api-key";
                };

            security.acme.certs."hanakretzer.de".environmentFile =
              config.sops.templates."hanakretzer.de-acme.env".path;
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
        (optionalAttrs (options ? domains.aslija-com.enable) (
          mkIf (config.domains.aslija-com.enable) {
            sops.secrets."porkbun/aslija/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/aslija/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."aslija.com-acme.env".file =
              (pkgs.formats.keyValue { }).generate "aslija.com-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/aslija/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/aslija/secret-api-key";
                };

            security.acme.certs."aslija.com".environmentFile = config.sops.templates."aslija.com-acme.env".path;
          }
        ))
      ]);
    };

  modules.nixos.thunderbird-autoconfig =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib)
        optionalAttrs
        mkMerge
        mkIf
        ;
    in

    {
      config =
        mkIf
          (
            config.security.acme.acceptTerms
            && (config.services.thunderbird-autoconfig.enable || config.services.roundcube.enable)
          )
          (mkMerge [
            (optionalAttrs (options ? domains.theless-one.enable) (
              mkIf config.domains.theless-one.enable {
                services.caddy.virtualHosts."mail.theless.one".useACMEHost = "theless.one";
              }
            ))
            (optionalAttrs (options ? domains.nanoyaki-space.enable) (
              mkIf config.domains.nanoyaki-space.enable {
                services.caddy.virtualHosts."mail.nanoyaki.space".useACMEHost = "nanoyaki.space";
              }
            ))
            (optionalAttrs (options ? domains.aslija-com.enable) (
              mkIf config.domains.aslija-com.enable {
                services.caddy.virtualHosts."mail.aslija.com".useACMEHost = "aslija.com";
              }
            ))
          ]);
    };
}
