{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.acme ];
  };

  modules.nixos.acme = {
    security.acme.acceptTerms = true;
    security.acme.defaults = {
      inherit (config.services.caddy) group;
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
        security.acme.defaults.reloadServices = [ "caddy.service" ];
      };
    };

  modules.nixos."nanoyaki.space" =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.security.acme.acceptTerms {
        security.acme.certs."nanoyaki.space".extraDomainNames = [ "*.nanoyaki.space" ];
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
        (optionalAttrs (options ? domains."nanoyaki.space".enable) (
          mkIf (config.domains."nanoyaki.space".enable) {
            sops.secrets."porkbun/api-key".sopsFile = ./secrets.yaml;
            sops.secrets."porkbun/secret-api-key".sopsFile = ./secrets.yaml;

            sops.templates."nanoyaki.space-acme.env".file =
              (pkgs.formats.keyValue { }).generate "nanoyaki.space-acme.env.tpl"
                {
                  PORKBUN_API_KEY = config.sops.placeholder."porkbun/api-key";
                  PORKBUN_SECRET_API_KEY = config.sops.placeholder."porkbun/secret-api-key";
                };

            security.acme.certs."nanoyaki.space".environmentFile =
              config.sops.templates."nanoyaki.space-acme.env".path;
          }
        ))
      ]);
    };
}
