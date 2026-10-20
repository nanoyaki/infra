{ self, config, ... }:

{
  flake-file.inputs.nanoyaki-space.url = "git+https://git.theless.one/nanoyaki/nanoyaki.space.git?ref=refs/tags/v1.0.0";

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
    imports = [ config.modules.nixos.nanoyaki-space ];

    services.nanoyaki-space.enable = true;
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.nanoyaki-space ];
  };

  modules.nixos.nanoyaki-space =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkEnableOption mkIf;
    in

    {
      options.domains.nanoyaki-space.enable = mkEnableOption "the nanoyaki.space domain" // {
        default = true;
      };

      options.services.nanoyaki-space.enable = mkEnableOption "the nanoyaki.space web-server";

      config = mkIf config.services.nanoyaki-space.enable {
        nixpkgs.overlays = [ self.overlays.nanoyaki-space ];

        systemd.services.nanoyaki-space = {
          description = "Nanoyaki.Space Web Server";
          wantedBy = [ "multi-user.target" ];
          after = [ "network.target" ];

          serviceConfig = {
            ExecStart = "${pkgs.nanoyaki-space}/bin/nanoyaki_space";
            Restart = "on-failure";
            RestartSec = "5s";

            DynamicUser = true;
            UMask = "0077";
            NoNewPrivileges = true;
            CapabilityBoundingSet = "";
            AmbientCapabilities = "";
            RestrictSUIDSGID = true;
            LockPersonality = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            PrivateDevices = true;
            ProtectProc = "invisible";
            ProcSubset = "pid";
            ProtectClock = true;
            ProtectControlGroups = true;
            ProtectKernelLogs = true;
            ProtectKernelModules = true;
            ProtectKernelTunables = true;
            ProtectHostname = true;
            RemoveIPC = true;
            PrivateUsers = true;
            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
            ];
            SystemCallArchitectures = "native";
            SystemCallFilter = [
              "@system-service"
              "~@privileged"
              "~@resources"
            ];
            MemoryDenyWriteExecute = true;
            LimitNOFILE = 65536;
          };
        };
      };
    };

  modules.nixos.sops =
    {
      lib,
      pkgs,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.nanoyaki-space.enable) {
          sops.secrets."nanoyaki-space/steam-api-key".sopsFile = ./secrets.yaml;
          sops.templates."nanoyaki-space.env".file =
            (pkgs.formats.keyValue { }).generate "nanoyaki-space.env.tpl"
              {
                STEAM_API_KEY = config.sops.placeholder."nanoyaki-space/steam-api-key";
              };

          systemd.services.nanoyaki-space.serviceConfig.EnvironmentFile =
            config.sops.templates."nanoyaki-space.env".path;
        }
      );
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
        (optionalAttrs (options ? domains.nanoyaki-space.enable) (
          mkIf
            (
              config.domains.nanoyaki-space.enable
              && config.services.nanoyaki-space.enable
              && config.services.bluesky-pds.enable
            )
            {
              services.caddy.virtualHosts."nanoyaki.space".useACMEHost = "nanoyaki.space";
            }
        ))
      ]);
    };

  modules.nixos.caddy =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.nanoyaki-space.enable) {
          services.caddy.virtualHosts."nanoyaki.space" = {
            listenAddresses = [
              "0.0.0.0"
              "::"
            ];

            extraConfig = ''
              import default_error_handler

              rewrite /v1{uri}
              reverse_proxy 127.0.0.1:8080
            '';
          };
        }
      );
    };

  overlays.nanoyaki-space =
    { inputs', ... }:

    {
      inherit (inputs'.nanoyaki-space.packages) nanoyaki-space;
    };
}
