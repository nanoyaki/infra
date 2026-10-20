{ config, ... }:

{
  configurations.dns."aslija.com" = {
    imports = [ config.modules.dns.dnscontrol ];

    domains."aslija.com" = {
      provider = "porkbun";
      registrar = "porkbun";

      a."@".address = "31.70.93.127";
      aaaa."@".address = "2a01:239:43e:2c00::1";
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.aslija-com ];
  };

  modules.nixos.aslija-com =
    { lib, ... }:

    let
      inherit (lib) mkEnableOption;
    in

    {
      options.domains.aslija-com.enable = mkEnableOption "the aslija.com domain" // {
        default = true;
      };
    };
}
