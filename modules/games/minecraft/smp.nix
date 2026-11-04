{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.minecraft-smp ];
  };

  modules.nixos.minecraft-smp =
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
      config = optionalAttrs (options ? services.minecraft-servers.enable) (
        mkIf config.services.minecraft-servers.enable (
          let
            inherit (config.services.minecraft-servers.managementSystem.systemd-socket) stdinSocket;
          in

          {
            services.minecraft-servers.servers.smp = {
              enable = true;
              autoStart = true;
              package = pkgs.fabricServers.fabric-26_3.override { jre_headless = pkgs.zulu27; };

              managementSystem.tmux.enable = false;
              managementSystem.systemd-socket.enable = true;

              extraStopPre = ''
                echo "say Server restart in 10 seconds" > ${stdinSocket.path "smp"}
                sleep 10
              '';

              jvmOpts = [
                "-Xms16G"
                "-Xmx16G"
                "-XX:+UseZGC"
                "-XX:AllocatePrefetchStyle=1"
                "-XX:-ZProactive"
                "-XX:+UnlockExperimentalVMOptions"
                "-XX:+UnlockDiagnosticVMOptions"
                "-XX:+AlwaysActAsServerClassMachine"
                "-XX:+AlwaysPreTouch"
                "-XX:+DisableExplicitGC"
                "-XX:+UseNUMA"
                "-XX:ReservedCodeCacheSize=400M"
                "-XX:NonNMethodCodeHeapSize=12M"
                "-XX:ProfiledCodeHeapSize=194M"
                "-XX:NonProfiledCodeHeapSize=194M"
                "-XX:-DontCompileHugeMethods"
                "-XX:MaxNodeLimit=240000"
                "-XX:NodeLimitFudgeFactor=8000"
                "-XX:+UseVectorCmov"
                "-XX:+PerfDisableSharedMem"
                "-XX:+UseFastUnorderedTimeStamps"
                "-XX:+UseCriticalJavaThreadPriority"
                "-XX:ThreadPriorityPolicy=1"
                "-XX:AllocatePrefetchStyle=3"
              ];

              serverProperties = {
                server-port = 30050;
                server-ip = "0.0.0.0";
                white-list = true;

                spawn-protection = 0;
                view-distance = 12;
                simulation-distance = 12;

                gamemode = "survival";
                difficulty = "normal";
                initial-enabled-packs = "vanilla";
              };

              operators.nanoyaki = "433b63b5-5f77-4a9f-b834-8463d520500c";

              gamerules = {
                # SMP improvements
                locator_bar = false;
                players_sleeping_percentage = 33;

                # Disable movement checks due
                # to server upload speed limits
                elytra_movement_check = false;
                player_movement_check = false;
              };

              mods = pkgs.modpacks.smp.modPackages;
              datapacks = pkgs.modpacks.smp.datapackPackages;

              files = {
                "server-icon.png" = "${pkgs.thelessone-minecraft-logomark}/icon.png";

                "config/discord-mc-chat.json" = {
                  format = pkgs.formats.json { };
                  value.generic = {
                    language = "en_us";
                    botToken = "@DISCORDMCCHAT_BOT_TOKEN@";
                    channelId = "1395405287984201738";
                    adminsIds = [
                      "1063583541641871440"
                      "222458973876387841"
                    ];

                    avatarApi = "https://visage.surgeplay.com/bust/{player_uuid}.png";
                    broadcastPlayerCommandExecution = false;
                    broadcastSlashCommandExecution = false;
                    whitelistRequiresAdmin = false;
                    announceHighMspt = false;
                    excludedCommands = [ ".*" ];
                  };
                };

                "config/FabricProxy-Lite.toml" = {
                  format = pkgs.formats.toml { };
                  value = {
                    hackOnlineMode = true;
                    hackMessageChain = true;
                    disconnectMessage = "Please connect through the proxy.";
                    secret = "@PROXY_SECRET@";
                  };
                };

                "config/expresscarts/config.json" = {
                  format = pkgs.formats.json { };
                  value = {
                    maxMinecartSpeed = 40;
                    waterSpeedMultiplier = 0.5;
                    brakingEnabled = true;
                    brakeSlowdown = 0.8;
                    fastUnpoweredSlowdown = true;
                    loadChunks = false;
                    fallDamageMultiplier = 1.0;
                    blockSpeedMultipliers = { };
                  };
                };
              };

              symlinks = {
                "config/ledger.toml" = {
                  format = pkgs.formats.toml { };
                  value = {
                    search.timeZone = config.time.timeZone;
                    # Allow clients to give us data
                    networking.networking = true;
                  };
                };

                "config/bluemap/core.conf" = {
                  format = pkgs.formats.hocon { };
                  value = {
                    accept-download = true;
                    scan-for-mod-resources = true;
                    data = "bluemap";
                    render-thread-count = 12;
                    metrics = false;
                    log.file = "logs/bluemap.log";
                    log.append = true;
                  };
                };

                "config/bluemap/plugin.conf" = {
                  format = pkgs.formats.hocon { };
                  value = {
                    live-player-markers = true;
                    hidden-game-modes = [ "spectator" ];
                    hide-vanished = true;
                    hide-invisible = true;
                    hide-sneaking = true;
                    hide-below-sky-light = 0;
                    hide-below-block-light = 0;
                    hide-different-world = false;
                    skin-download = true;
                    player-render-limit = -1;
                    full-update-interval = 720;
                  };
                };

                "config/bluemap/webapp.conf" = {
                  format = pkgs.formats.hocon { };
                  value = {
                    enabled = true;
                    webroot = "bluemap/web";
                    update-settings-file = true;
                    use-cookies = true;
                    enable-free-flight = true;
                    default-to-flat-view = false;
                    min-zoom-distance = 5;
                    max-zoom-distance = 100000;
                    resolution-default = 1;

                    hires-slider-max = 500;
                    hires-slider-default = 100;
                    hires-slider-min = 0;

                    lowres-slider-max = 7000;
                    lowres-slider-default = 2000;
                    lowres-slider-min = 500;

                    scripts = [ ];
                    styles = [ ];
                  };
                };

                "config/bluemap/webserver.conf" = {
                  format = pkgs.formats.hocon { };
                  value = {
                    enabled = true;
                    webroot = "bluemap/web";
                    port = 8015;

                    log = {
                      file = "logs/bluemap.log";
                      append = true;
                      format = "%1$s \"%3$s %4$s %5$s\" %6$s %7$s";
                    };
                  };
                };
              };
            };
          }
        )
      );
    };

  modules.nixos.tailscale =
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
      config = optionalAttrs (options ? services.minecraft-servers.enable) (
        mkIf
          (
            (config.services.minecraft-servers.enable or false)
            && (config.services.minecraft-servers.servers.smp.enable or false)
            && config.services.tailscale.enable
          )
          {
            networking.firewall.interfaces.tailscale0 =
              let
                inherit (config.services.minecraft-servers.servers.smp.serverProperties) server-port;
              in

              {
                allowedTCPPorts = [ server-port ];
                allowedUDPPorts = [ server-port ];
              };
          }
      );
    };

  configurations.modpack.smp = {
    version = "26.3";
    loader = "fabric";

    mods = {
      # libraries
      architectury-api.version = "latest";
      cloth-config.version = "latest";
      yacl.version = "latest";
      fabric-api.version = "0.165.2+26.3";
      fabric-language-kotlin.version = "latest";
      balm.version = "latest";
      cicada.version = "latest";

      # velocity
      fabricproxy-lite.version = "latest";
      simple-voice-chat.version = "latest";

      # optimization
      vmp-fabric.version = "latest";
      lithium.version = "latest";
      scalablelux.version = "latest";
      krypton.version = "latest";
      c2me-fabric.version = "latest";
      ferrite-core.version = "latest";

      # qol
      no-chat-reports.version = "latest";
      image2map.version = "latest";
      bluemap.version = "latest";
      bluemap-sign-markers.version = "latest";
      discord-mc-chat.version = "latest";
      netherportalfix.version = "latest";
      express-carts.version = "latest";
      rei.version = "latest";

      # admin
      player-roles.version = "latest";
      ledger.version = "latest";
      invview.version = "latest";
    };

    datapacks = {
      dungeons-and-taverns.version = "latest";
      mini-blocks-datapack.version = "latest";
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
    ];
  };
}
