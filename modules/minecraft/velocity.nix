{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.velocity ];

    services.minecraft-servers.servers.velocity = {
      jvmOpts = [
        "-Dvelocity.max-plugin-message-payload-size=1624985"
        "-Dvelocity.max-known-packs=196"
      ];

      files."velocity.toml".value = {
        forced-hosts = {
          "theless.one" = [ "smp" ];
          "smp.theless.one" = [ "smp" ];
          "chloe.theless.one" = [ "chloe" ];
        };

        servers = {
          smp = "100.64.0.2:30050";
          chloe = "100.64.0.2:30056";
          try = [
            "smp"
            "chloe"
          ];
        };

        advanced.connection-timeout = 60000;
        advanced.read-timeout = 60000;
      };
    };
  };

  configurations.dns."theless.one" = {
    domains."theless.one".srv = [
      {
        service = "minecraft";
        protocol = "tcp";
        port = 25565;
        target = "de01.theless.one.";
      }
      {
        subdomain = "smp";
        service = "minecraft";
        protocol = "tcp";
        port = 25565;
        target = "de01.theless.one.";
      }
      {
        subdomain = "chloe";
        service = "minecraft";
        protocol = "tcp";
        port = 25565;
        target = "de01.theless.one.";
      }
    ];
  };

  modules.nixos.velocity =
    { pkgs, ... }:

    {
      networking.firewall.allowedTCPPorts = [ 25565 ];

      services.minecraft-servers.servers.velocity = {
        enable = true;
        autoStart = true;
        stopCommand = "end";

        managementSystem.tmux.enable = false;
        managementSystem.systemd-socket.enable = true;

        package = pkgs.velocityServers.velocity.override { jre_headless = pkgs.zulu25; };
        jvmOpts = [
          "-Xms512M"
          "-Xmx512M"
        ];

        files."velocity.toml" = {
          format = pkgs.formats.toml { };
          value = {
            config-version = "2.9";
            bind = "0.0.0.0:25565";
            motd =
              "<#dce0e8>T</#dce0e8><#8caaee>h</#8caaee><#dce0e8>e</#dce0e8>"
              + "<#8caaee>l</#8caaee><#dce0e8>e</#dce0e8><#8caaee>s</#8caaee><#dce0e8>s</#dce0e8>"
              + "<#8caaee>.</#8caaee><#dce0e8>o</#dce0e8><#8caaee>n</#8caaee><#dce0e8>e</#dce0e8>"
              + " <#8caaee>❄</#8caaee>";
            show-max-players = 50;
            online-mode = true;
            force-key-authentication = true;
            player-info-forwarding-mode = "MODERN";
            forwarding-secret-file = "forwarding.secret";
            kick-existing-players = true;
            sample-players-in-ping = true;
            enable-player-address-logging = false;

            ping-passthrough = {
              version = true;
              players = true;
              description = true;
              favicon = true;
              modinfo = true;
            };

            query.enabled = false;
            advanced.tcp-fast-open = true;
          };
        };

        files."forwarding.secret" = pkgs.writeText "forwarding.secret" "@PROXY_SECRET@";
        files."server-icon.png" = "${pkgs.thelessone-minecraft-logomark}/icon.png";
      };
    };

  modules.nixos.sops =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = lib.optionalAttrs (options ? services.minecraft-servers.servers.velocity) (
        mkIf (config.services.minecraft-servers.servers.velocity.enable or false) {
          sops.secrets."minecraft/velocity".sopsFile = ./secrets.yaml;

          services.minecraft-servers.secrets = {
            PROXY_SECRET = config.sops.placeholder."minecraft/velocity";
          };
        }
      );
    };
}
