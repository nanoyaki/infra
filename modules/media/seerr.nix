{ self, config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.seerr ];
  };

  modules.nixos.seerr = {
    nixpkgs.overlays = [ self.overlays.seerr ];

    services.seerr.enable = true;
    services.seerr.port = 8029;
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.seerr.enable {
        systemd.services.seerr.serviceConfig = {
          NoNewPrivileges = true;
          PrivateTmp = true;
          PrivateDevices = true;
          ProtectSystem = "strict";
          ProtectHome = true;
          ReadWritePaths = config.services.seerr.configDir;
          RestrictAddressFamilies = [
            "AF_UNIX"
            "AF_INET"
            "AF_INET6"
          ];
          LockPersonality = true;
          ProtectControlGroups = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "~@clock"
            "~@debug"
            "~@module"
            "~@mount"
            "~@reboot"
            "~@swap"
            "~@privileged"
            "~@resources"
          ];
        };
      };
    };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.seerr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."seerr.theless.one".useACMEHost = "theless.one";
          };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.seerr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."seerr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy 127.0.0.1:${toString config.services.seerr.port}

              import default_error_handler
            '';
          };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.seerr.enable {
        services.rustic.backups.seerr.paths = [ config.services.seerr.configDir ];
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.seerr.value = "tailnet";
  };

  perSystem =
    { pkgs, ... }:

    {
      packages.seerr = pkgs.seerr.overrideAttrs (
        finalAttrs: _: {
          version = "preview-new-oidc";
          src = pkgs.fetchFromGitHub {
            owner = "seerr-team";
            repo = "seerr";
            tag = finalAttrs.version;
            hash = "sha256-VZN6C02nVuF6tunTLQhDYF+nYS99jZlP/uywXRdkwZ4=";
          };

          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            pnpm = pkgs.pnpm_10.override { nodejs-slim = pkgs.nodejs_22; };
            fetcherVersion = 3;
            hash = "sha256-gqjz0DM0VYdFKTkoKPG9fjAwZlKeQZS1GB4wwUcwZ9M=";
          };
        }
      );
    };

  overlays.seerr =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages) seerr;
    };
}
