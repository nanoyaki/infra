{ config, ... }:

{
  configurations.nixos.sumire =
    { config, ... }:

    let
      uid = toString config.users.users.turnserver.uid;
      coturn = "${toString config.services.coturn.min-port}-${toString config.services.coturn.max-port}";
      livekit = "${toString config.services.livekit.settings.rtc.port_range_start}-${toString config.services.livekit.settings.rtc.port_range_end}";
    in

    {
      services.coturn.listening-ips = [
        "5.175.180.4"
        "2a0f:6284:4300:101::110d"
      ];

      services.coturn.extraConfig = ''
        # special case the turn server itself so that client->TURN->TURN->client flows work
        allowed-peer-ip=5.175.180.4
        allowed-peer-ip=2a0f:6284:4300:101::110d
      '';

      networking.nftables.tables.coturn-egress.family = "inet";
      networking.nftables.tables.coturn-egress.content = ''
        chain output {
          type filter hook output priority filter; policy accept;
          meta skuid ${uid} ct direction original ip daddr 5.175.180.4 udp dport != { ${livekit}, ${coturn} } drop
          meta skuid ${uid} ct direction original ip6 daddr 2a0f:6284:4300:101::110d udp dport != { ${livekit}, ${coturn} } drop
        }
      '';
    };

  modules.nixos.matrix = {
    imports = [ config.modules.nixos.coturn ];
  };

  modules.nixos.coturn = _: {
    services.coturn = {
      enable = true;
      no-cli = true;

      listening-port = 3478;
      tls-listening-port = 5349;
      min-port = 50201;
      max-port = 51200;

      extraConfig = ''
        denied-peer-ip=10.0.0.0-10.255.255.255
        denied-peer-ip=192.168.0.0-192.168.255.255
        denied-peer-ip=172.16.0.0-172.31.255.255

        no-multicast-peers
        denied-peer-ip=0.0.0.0-0.255.255.255
        denied-peer-ip=100.64.0.0-100.127.255.255
        denied-peer-ip=127.0.0.0-127.255.255.255
        denied-peer-ip=169.254.0.0-169.254.255.255
        denied-peer-ip=192.0.0.0-192.0.0.255
        denied-peer-ip=192.0.2.0-192.0.2.255
        denied-peer-ip=192.88.99.0-192.88.99.255
        denied-peer-ip=198.18.0.0-198.19.255.255
        denied-peer-ip=198.51.100.0-198.51.100.255
        denied-peer-ip=203.0.113.0-203.0.113.255
        denied-peer-ip=240.0.0.0-255.255.255.255
        denied-peer-ip=::1
        denied-peer-ip=64:ff9b::-64:ff9b::ffff:ffff
        denied-peer-ip=::ffff:0.0.0.0-::ffff:255.255.255.255
        denied-peer-ip=100::-100::ffff:ffff:ffff:ffff
        denied-peer-ip=2001::-2001:1ff:ffff:ffff:ffff:ffff:ffff:ffff
        denied-peer-ip=2002::-2002:ffff:ffff:ffff:ffff:ffff:ffff:ffff
        denied-peer-ip=fc00::-fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff
        denied-peer-ip=fe80::-febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff

        user-quota=12
        total-quota=1200

        syslog
      '';
    };
  };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date".cname.turn.value = "@";
  };

  modules.nixos.serdexmethylpheni-date =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.coturn.enable {
        services.coturn.realm = "turn.serdexmethylpheni.date";
      };
    };

  modules.nixos.nix-secrets =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.coturn.enable {
        users.groups.turn-secret = { };
        systemd.services.coturn.serviceConfig.SupplementaryGroups = [
          "turn-secret"
        ];

        security.nix-secrets.secrets."coturn/auth-secret" = {
          owner = "turnserver";
          group = "turn-secret";
          mode = "440";
        };

        services.coturn.static-auth-secret-file =
          config.security.nix-secrets.secrets."coturn/auth-secret".path;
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
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
        mkIf (config.services.coturn.enable && config.domains.serdexmethylpheni-date.enable) {
          systemd.services.coturn.serviceConfig.SupplementaryGroups = [
            config.security.acme.certs."serdexmethylpheni.date".group
          ];

          security.acme.certs."serdexmethylpheni.date".reloadServices = [ "coturn.service" ];
          services.coturn.cert = "${config.security.acme.certs."serdexmethylpheni.date".directory}/full.pem";
          services.coturn.pkey = "${config.security.acme.certs."serdexmethylpheni.date".directory}/key.pem";
        }
      );
    };

  modules.nixos.networking =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
      cfg = config.services.coturn;
    in

    {
      config = mkIf cfg.enable {
        networking.firewall = with cfg; {
          allowedUDPPorts = [ tls-listening-port ];
          allowedTCPPorts = [ tls-listening-port ];
          allowedUDPPortRanges = [
            {
              from = min-port;
              to = max-port;
            }
          ];
        };
      };
    };
}
