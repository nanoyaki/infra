{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.flaresolverr ];
  };

  modules.nixos.flaresolverr = {
    services.flaresolverr.enable = true;
  };

  modules.nixos.vpn-confinement =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.flaresolverr.enable {
        vpnNamespaces.wg.portMappings = [
          {
            from = config.services.flaresolverr.port;
            to = config.services.flaresolverr.port;
          }
        ];
      };
    };
}
