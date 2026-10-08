{ config, ... }:

{
  configurations.nixos.sentinel = {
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
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf mkMerge optionalAttrs;
    in

    {
      config = mkIf config.services.caddy.enable (mkMerge [
        (optionalAttrs (options ? domains."nanoyaki.space".enable) (
          mkIf (config.domains."nanoyaki.space".enable && config.services.bluesky-pds.enable) {
            services.caddy.virtualHosts."pds.nanoyaki.space".useACMEHost = "nanoyaki.space";
          }
        ))
      ]);
    };

  modules.nixos.pds =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf optionalAttrs;
    in

    {
      config = optionalAttrs (options ? domains."nanoyaki.space".enable) (
        mkIf (config.domains."nanoyaki.space".enable && config.services.caddy.enable) {
          services.caddy.virtualHosts."pds.nanoyaki.space" = {
            listenAddresses = [
              "0.0.0.0"
              "::"
            ];

            extraConfig = ''
              import default_error_handler

              reverse_proxy 127.0.0.1:${toString config.services.bluesky-pds.settings.PDS_PORT}
            '';
          };
        }
      );
    };
}
