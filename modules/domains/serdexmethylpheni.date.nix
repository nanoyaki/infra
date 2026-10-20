{ config, ... }:

{
  configurations.dns."serdexmethylpheni.date" = _: {
    imports = [ config.modules.dns.dnscontrol ];

    domains."serdexmethylpheni.date" = {
      provider = "porkbun";
      registrar = "porkbun";
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.serdexmethylpheni-date ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.serdexmethylpheni-date ];
  };

  modules.nixos.serdexmethylpheni-date =
    { lib, ... }:

    let
      inherit (lib) mkEnableOption;
    in

    {
      options.domains.serdexmethylpheni-date.enable =
        mkEnableOption "the serdexmethylpheni.date domain"
        // {
          default = true;
        };
    };
}
