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

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.acme ];
  };

  modules.nixos.acme = {
    security.acme.acceptTerms = true;
    security.acme.defaults = {
      email = "contact@nanoyaki.space";

      dnsProvider = "porkbun";
      dnsResolver = "173.245.58.37:53";
      dnsAuthoritativePropagationCheck = true;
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

  modules.nixos.nix-secrets =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkIf mkMerge;
    in

    {
      config = mkIf config.security.acme.acceptTerms (mkMerge [
        (mkIf (config.domains.nanoyaki-space.enable or false) {
          security.nix-secrets.secrets."porkbun/nanoyaki/api-key" = { };
          security.nix-secrets.secrets."porkbun/nanoyaki/secret-api-key" = { };

          security.nix-secrets.templates."nanoyaki.space-acme.env".content =
            (pkgs.formats.keyValue { }).generate "nanoyaki.space-acme.env.tpl"
              {
                PORKBUN_API_KEY = toString config.security.nix-secrets.secrets."porkbun/nanoyaki/api-key";
                PORKBUN_SECRET_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/nanoyaki/secret-api-key";
              };

          security.acme.certs."nanoyaki.space".environmentFile =
            config.security.nix-secrets.templates."nanoyaki.space-acme.env".path;
        })
        (mkIf (config.domains.hanakretzer-de.enable or false) {
          security.nix-secrets.secrets."porkbun/hanakretzer/api-key" = { };
          security.nix-secrets.secrets."porkbun/hanakretzer/secret-api-key" = { };

          security.nix-secrets.templates."hanakretzer.de-acme.env".content =
            (pkgs.formats.keyValue { }).generate "hanakretzer.de-acme.env.tpl"
              {
                PORKBUN_API_KEY = toString config.security.nix-secrets.secrets."porkbun/hanakretzer/api-key";
                PORKBUN_SECRET_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/hanakretzer/secret-api-key";
              };

          security.acme.certs."hanakretzer.de".environmentFile =
            config.security.nix-secrets.templates."hanakretzer.de-acme.env".path;
        })
        (mkIf (config.domains.serdexmethylpheni-date.enable or false) {
          security.nix-secrets.secrets."porkbun/serdexmethylphenidate/api-key" = { };
          security.nix-secrets.secrets."porkbun/serdexmethylphenidate/secret-api-key" = { };

          security.nix-secrets.templates."serdexmethylpheni.date-acme.env".content =
            (pkgs.formats.keyValue { }).generate "serdexmethylpheni.date-acme.env.tpl"
              {
                PORKBUN_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/serdexmethylphenidate/api-key";
                PORKBUN_SECRET_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/serdexmethylphenidate/secret-api-key";
              };

          security.acme.certs."serdexmethylpheni.date".environmentFile =
            config.security.nix-secrets.templates."serdexmethylpheni.date-acme.env".path;
        })
        (mkIf (config.domains.theless-one.enable or false) {
          security.nix-secrets.secrets."porkbun/thelessone/api-key" = { };
          security.nix-secrets.secrets."porkbun/thelessone/secret-api-key" = { };

          security.nix-secrets.templates."theless.one-acme.env".content =
            (pkgs.formats.keyValue { }).generate "theless.one-acme.env.tpl"
              {
                PORKBUN_API_KEY = toString config.security.nix-secrets.secrets."porkbun/thelessone/api-key";
                PORKBUN_SECRET_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/thelessone/secret-api-key";
              };

          security.acme.certs."theless.one".environmentFile =
            config.security.nix-secrets.templates."theless.one-acme.env".path;
        })
        (mkIf (config.domains.aslija-com.enable or false) {
          security.nix-secrets.secrets."porkbun/aslija/api-key" = { };
          security.nix-secrets.secrets."porkbun/aslija/secret-api-key" = { };

          security.nix-secrets.templates."aslija.com-acme.env".content =
            (pkgs.formats.keyValue { }).generate "aslija.com-acme.env.tpl"
              {
                PORKBUN_API_KEY = toString config.security.nix-secrets.secrets."porkbun/aslija/api-key";
                PORKBUN_SECRET_API_KEY =
                  toString
                    config.security.nix-secrets.secrets."porkbun/aslija/secret-api-key";
              };

          security.acme.certs."aslija.com".environmentFile =
            config.security.nix-secrets.templates."aslija.com-acme.env".path;
        })
      ]);
    };

  modules.nixos.thunderbird-autoconfig =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.security.acme.acceptTerms
            && (config.services.thunderbird-autoconfig.enable || config.services.roundcube.enable)
            && (config.domains.nanoyaki-space.enable or false)
          )
          {
            services.caddy.virtualHosts."mail.nanoyaki.space".useACMEHost = "nanoyaki.space";
          };
    };
}
