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

      cname.de01.value = "l2vn6xe7fds8kwk9.myfritz.net.";
      a.vpn.address = "100.64.0.11";
      cname.zuhause.value = "vpn";
      cname.z2m.value = "vpn";
      cname.papra.value = "vpn";
    };

    credentials.porkbun = {
      type = "porkbun";
      api_key = "PORKBUN_API_KEY";
      secret_key = "PORKBUN_SECRET_API_KEY";
    };
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.hanakretzer-de ];
  };

  modules.nixos.hanakretzer-de =
    { lib, ... }:

    let
      inherit (lib) mkEnableOption;
    in

    {
      options.domains.hanakretzer-de.enable = mkEnableOption "the hanakretzer.de domain" // {
        default = true;
      };
    };
}
