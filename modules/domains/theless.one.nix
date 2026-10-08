{ config, ... }:

{
  configurations.dns."theless.one" = _: {
    imports = [ config.modules.dns.dnscontrol ];

    domains."theless.one" = {
      provider = "porkbun";
      registrar = "porkbun";
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };
}
