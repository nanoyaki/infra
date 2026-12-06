{ self, config, ... }:

{
  modules.nixos.matrix = {
    imports = [ config.modules.nixos.livekit ];
  };

  modules.nixos.livekit =
    { lib, ... }:

    let
      inherit (lib) mkForce;
    in

    {
      users.groups.livekit = { };
      users.users.livekit = {
        description = "Livekit SFU Service User";
        group = "livekit";
        isSystemUser = true;
      };

      systemd.services.livekit.serviceConfig = {
        DynamicUser = mkForce false;
        User = "livekit";
        Group = "livekit";
      };

      nixpkgs.overlays = [ self.overlays.lk-jwt-service ];

      services.livekit = {
        enable = true;

        settings = {
          port = 7880;
          room.auto_create = false;

          rtc = {
            use_external_ip = true;
            tcp_port = 7881;
            port_range_start = 50100;
            port_range_end = 50200;
          };
        };
      };

      services.lk-jwt-service.enable = true;
      services.lk-jwt-service.port = 8080;
    };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date".cname.rtc.value = "@";
  };

  modules.nixos.serdexmethylpheni-date =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.livekit.enable {
        services.lk-jwt-service.livekitUrl = "wss://rtc.serdexmethylpheni.date";
        systemd.services.lk-jwt-service.environment.LIVEKIT_FULL_ACCESS_HOMESERVERS =
          "serdexmethylpheni.date";
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf (config.services.livekit.enable && (config.domains.serdexmethylpheni-date.enable or false))
          {
            services.caddy.virtualHosts."rtc.serdexmethylpheni.date".extraConfig = ''
              @jwt path /sfu/get* /healthz* /get_token*
              route @jwt {
                reverse_proxy [::1]:${toString config.services.lk-jwt-service.port}
              }

              reverse_proxy [::1]:${toString config.services.livekit.settings.port}
            '';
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
            config.services.livekit.enable
            && (config.domains.serdexmethylpheni-date.enable or false)
            && config.services.caddy.enable
          )
          {
            services.caddy.virtualHosts."rtc.serdexmethylpheni.date".useACMEHost = "serdexmethylpheni.date";
          };
    };

  modules.nixos.nix-secrets =
    { lib, config, ... }:

    let
      inherit (lib) mkMerge mkIf;
    in

    {
      config = mkMerge [
        (mkIf config.services.livekit.enable {
          security.nix-secrets.secrets."livekit/matrix-rtc-key" = { };
          security.nix-secrets.secrets."livekit/matrix-rtc-secret" = { };

          security.nix-secrets.templates."livekit.keys".content = ''
            ${config.security.nix-secrets.secrets."livekit/matrix-rtc-key"}: ${
              config.security.nix-secrets.secrets."livekit/matrix-rtc-secret"
            }
          '';

          services.livekit.keyFile = config.security.nix-secrets.templates."livekit.keys".path;
          services.lk-jwt-service.keyFile = config.security.nix-secrets.templates."livekit.keys".path;
        })
        (mkIf
          (
            config.services.livekit.enable
            && config.services.coturn.enable
            && (config.domains.serdexmethylpheni-date.enable or false)
          )
          {
            systemd.services.livekit.serviceConfig.SupplementaryGroups = [ "turn-secret" ];
            systemd.services.livekit.serviceConfig.ReadOnlyPaths = [
              config.security.nix-secrets.secrets."coturn/auth-secret".path
            ];

            services.livekit.settings.rtc.turn_servers = [
              {
                host = "turn.serdexmethylpheni.date";
                port = 3478;
                protocol = "udp";
                secret_file = config.security.nix-secrets.secrets."coturn/auth-secret".path;
              }
              {
                host = "turn.serdexmethylpheni.date";
                port = 3478;
                protocol = "tcp";
                secret_file = config.security.nix-secrets.secrets."coturn/auth-secret".path;
              }
              {
                host = "turn.serdexmethylpheni.date";
                port = 5349;
                protocol = "tls";
                secret_file = config.security.nix-secrets.secrets."coturn/auth-secret".path;
              }
            ];
          }
        )
      ];
    };

  modules.nixos.networking =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
      cfg = config.services.livekit;
    in

    {
      config = mkIf cfg.enable {
        networking.firewall.allowedTCPPorts = [ cfg.settings.rtc.tcp_port ];
        networking.firewall.allowedUDPPortRanges = [
          {
            from = cfg.settings.rtc.port_range_start;
            to = cfg.settings.rtc.port_range_end;
          }
        ];
      };
    };

  perSystem =
    { pkgs, ... }:

    {
      packages.lk-jwt-service = pkgs.callPackage (
        {
          lib,
          rustPlatform,
          fetchFromGitHub,
          nixosTests,
          pkg-config,
          aws-lc,
          cacert,
        }:

        rustPlatform.buildRustPackage (finalAttrs: {
          pname = "lk-jwt-service";
          version = "0.9.0";

          __structuredAttrs = true;

          src = fetchFromGitHub {
            owner = "element-hq";
            repo = "lk-jwt-service";
            tag = "v${finalAttrs.version}";
            hash = "sha256-4e8mPfpP1JRSvzYSEQQZ15y9vxzviVTskR/MDMczoPA=";
          };

          cargoHash = "sha256-fWaeKuE9nr+yKT8ZInR79LDwwg1VsA2jdN/wdhtgln8=";

          buildInputs = [
            aws-lc
          ];

          nativeBuildInputs = [
            pkg-config
          ];

          # Tests spawn a local webserver
          __darwinAllowLocalNetworking = true;

          checkInputs = [
            cacert
          ];

          passthru.tests = nixosTests.lk-jwt-service;

          meta = {
            changelog = "https://github.com/element-hq/lk-jwt-service/releases/tag/${finalAttrs.src.tag}";
            description = "Minimal service to issue LiveKit JWTs for MatrixRTC";
            homepage = "https://github.com/element-hq/lk-jwt-service";
            license = lib.licenses.agpl3Plus;
            maintainers = with lib.maintainers; [ kilimnik ];
            mainProgram = "lk-jwt-service";
          };
        })
      ) { };
    };

  overlays.lk-jwt-service =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages) lk-jwt-service;
    };
}
