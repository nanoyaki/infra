{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.caddy ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.caddy ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.caddy ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.caddy ];
  };

  modules.nixos.caddy =
    { lib, ... }:

    let
      inherit (lib) mkForce;
    in

    {
      services.caddy = {
        enable = true;
        enableReload = true;
        email = "contact@nanoyaki.space";

        globalConfig = ''
          auto_https disable_certs
        '';

        logFormat = mkForce ''
          output stderr
          format console
          level INFO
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

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.caddy.enable {
        systemd.services.caddy.serviceConfig = {
          ProtectSystem = "strict";
          ProtectHome = true;
          PrivateTmp = true;
          NoNewPrivileges = true;
          CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
          ProtectKernelTunables = true;
          ProtectControlGroups = true;
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
          MemoryDenyWriteExecute = true;
        };
      };
    };

  modules.nixos.networking =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.caddy.enable {
        networking.firewall.allowedTCPPorts = [
          80
          443
        ];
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
