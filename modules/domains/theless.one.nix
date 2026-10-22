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

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.theless-one ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.theless-one ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.theless-one ];
  };

  modules.nixos.theless-one =
    { lib, ... }:

    let
      inherit (lib) mkEnableOption;
    in

    {
      options.domains.theless-one.enable = mkEnableOption "the theless.one domain" // {
        default = true;
      };
    };
}
