{ config, ... }:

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
      config = optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
        mkIf (config.services.livekit.enable && config.domains.serdexmethylpheni-date.enable) {
          services.caddy.virtualHosts."rtc.serdexmethylpheni.date".extraConfig = ''
            @jwt path /sfu/get* /healthz* /get_token*
            route @jwt {
              reverse_proxy [::1]:${toString config.services.lk-jwt-service.port}
            }

            reverse_proxy [::1]:${toString config.services.livekit.settings.port}
          '';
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
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
        mkIf
          (
            config.services.livekit.enable
            && config.domains.serdexmethylpheni-date.enable
            && config.services.caddy.enable
          )
          {
            services.caddy.virtualHosts."rtc.serdexmethylpheni.date".useACMEHost = "serdexmethylpheni.date";
          }
      );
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
      inherit (lib) mkMerge mkIf optionalAttrs;
    in

    {
      config = mkMerge [
        (mkIf config.services.livekit.enable {
          sops.secrets."livekit/matrix-rtc-key".sopsFile = ./secrets.yaml;
          sops.secrets."livekit/matrix-rtc-secret".sopsFile = ./secrets.yaml;

          sops.templates."livekit.keys".file = (pkgs.formats.yaml { }).generate "livekit.keys.tpl" {
            ${config.sops.placeholder."livekit/matrix-rtc-key"} =
              config.sops.placeholder."livekit/matrix-rtc-secret";
          };

          services.livekit.keyFile = config.sops.templates."livekit.keys".path;
          services.lk-jwt-service.keyFile = config.sops.templates."livekit.keys".path;
        })
        (optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
          mkIf
            (
              config.services.livekit.enable
              && config.services.coturn.enable
              && config.domains.serdexmethylpheni-date.enable
            )
            {
              systemd.services.livekit.serviceConfig.SupplementaryGroups = [ "turn-secret" ];
              systemd.services.livekit.serviceConfig.ReadOnlyPaths = [
                config.sops.secrets."coturn/auth-secret".path
              ];

              services.livekit.settings.rtc.turn_servers = [
                {
                  host = "turn.serdexmethylpheni.date";
                  port = 3478;
                  protocol = "udp";
                  secret_file = config.sops.secrets."coturn/auth-secret".path;
                }
                {
                  host = "turn.serdexmethylpheni.date";
                  port = 3478;
                  protocol = "tcp";
                  secret_file = config.sops.secrets."coturn/auth-secret".path;
                }
                {
                  host = "turn.serdexmethylpheni.date";
                  port = 5349;
                  protocol = "tls";
                  secret_file = config.sops.secrets."coturn/auth-secret".path;
                }
              ];
            }
        ))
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
}
