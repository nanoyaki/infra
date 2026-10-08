{ config, ... }:

{
  configurations.dns."nanoyaki.space" = _: {
    imports = [ config.modules.dns.dnscontrol ];

    domains."nanoyaki.space" = {
      provider = "porkbun";
      registrar = "porkbun";

      txt = [
        {
          subdomain = "_atproto";
          value = "did=did:plc:majihettvb7ieflgmkvujecu";
          ttl = 86400;
        }
        {
          subdomain = "_discord";
          value = "dh=a90a54350f3a09336054e2f344a92c1bf81eb801";
          ttl = 86400;
        }
      ];
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos."nanoyaki.space" ];
  };

  modules.nixos."nanoyaki.space" =
    { lib, ... }:

    let
      inherit (lib) mkEnableOption;
    in

    {
      options.domains."nanoyaki.space".enable = mkEnableOption "the nanoyaki.space domain" // {
        default = true;
      };
    };
}
