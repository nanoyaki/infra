{ config, ... }:

{
  configurations.dns."hanakretzer.de" = {
    imports = [ config.modules.dns.dnscontrol ];

    domains."hanakretzer.de" = {
      provider = "porkbun";
      registrar = "porkbun";

      alias."@".value = "l2vn6xe7fds8kwk9.myfritz.net.";
      alias."*".value = "l2vn6xe7fds8kwk9.myfritz.net.";
      txt = [
        {
          subdomain = "_acme-challenge";
          value = "placeholder-cause-alias-record-causes-bugs";
        }
      ];
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };
}
