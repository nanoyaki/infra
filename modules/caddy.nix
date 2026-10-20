{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.caddy ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.caddy ];
  };

  modules.nixos.caddy = {
    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    services.caddy = {
      enable = true;
      enableReload = true;
      email = "contact@nanoyaki.space";

      logFormat = ''
        format console
      '';

      extraConfig = ''
        (default_error_handler) {
          handle_errors {
            respond "{err.status_code} - {err.message}"
          }
        }
      '';
    };
  };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.caddy.enable {
        security.acme.defaults = {
          inherit (config.services.caddy) group;
          reloadServices = [ "caddy.service" ];
        };
      };
    };
}
