{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.minecraft-chloe ];
  };

  modules.nixos.minecraft-chloe =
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
            services.minecraft-servers.servers.chloe = {
              enable = true;
              autoStart = true;
              package = pkgs.neoforgeServers.neoforge-1_21_1.override { jre_headless = pkgs.zulu25; };
              managementSystem = {
                tmux.enable = false;
                systemd-socket.enable = true;
              };

              extraStopPre = ''
                echo "say Server restart in 10 seconds" > ${stdinSocket.path "chloe"}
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
                "-XX:NmethodSweepActivity=1"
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
                "-Dowo.handshake.disable=true"
              ];

              serverProperties = {
                server-ip = "0.0.0.0";
                server-port = 30056;
                white-list = true;

                spawn-protection = 0;
                view-distance = 12;
                simulation-distance = 12;

                gamemode = "survival";
                difficulty = "hard";
              };

              operators.nanoyaki = "433b63b5-5f77-4a9f-b834-8463d520500c";

              gamerules = {
                # SMP improvements
                playersSleepingPercentage = 33;
                # Disable movement checks due
                # to server upload speed limits
                disableElytraMovementCheck = true;
              };

              mods = pkgs.modpacks.chloe.modPackages ++ [
                (pkgs.fetchurl {
                  # Community edition fixes some stuff apparently
                  url = "https://github.com/Metallurgists-of-Create/Create-TFMG-CE/releases/download/v1.2.4b/tfmg-1.21.1-1.2.4b-community.jar";
                  hash = "sha256-AaIKNdsBBq/80qqjGHKOG9HM7fU5eIvdwL5zh8EPdBo=";
                })
              ];

              files = {
                "server-icon.png" = "${pkgs.thelessone-minecraft-logomark}/icon.png";

                "config/neovelocity-common.toml" = {
                  format = pkgs.formats.toml { };
                  value = {
                    forwarding.forwarding-secret = "@PROXY_SECRET@";
                    forwarding.forwarding-secret-type = "IN_LINE";

                    compatibility.login-custom-packet-catchall = true;
                  };
                };

                "config/packetfixer.properties" = {
                  format = pkgs.formats.javaProperties { };
                  value.readTimeout = "60";
                  value.loginTimeout = "60";
                };
              };

              symlinks = {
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
                    port = 8036;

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
            && (config.services.minecraft-servers.servers.chloe.enable or false)
            && config.services.tailscale.enable
          )
          {
            networking.firewall.interfaces.tailscale0 =
              let
                inherit (config.services.minecraft-servers.servers.chloe.serverProperties) server-port;
              in

              {
                allowedTCPPorts = [ server-port ];
                allowedUDPPorts = [ server-port ];
              };
          }
      );
    };

  modules.nixos.nix =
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
            && (config.services.minecraft-servers.servers.chloe.enable or false)
          )
          {
            nixpkgs.allowUnfreePkgNames = [ "neoforge" ];
          }
      );
    };

  configurations.modpack.chloe = {
    version = "1.21.1";
    loader = "neoforge";

    mods = {
      addonslib.version = "1.21.1-1.14";
      ae2.version = "19.2.17";
      ae2-import-export-card.version = "1.21.1-1.5.0";
      aerocopycats = {
        id = "wjpmYU1u";
        version = "1.1.0";
      };
      aeroengine.version = "1.3.0";
      almostunified.version = "1.21.1-1.4.2+neoforge";
      architectury-api.version = "13.0.11+neoforge";
      athena-ctm.version = "4.0.6";
      azimuth-api.version = "1.4.7";
      bellsandwhistles.version = "v0.4.7-1.21.1";
      better-library.version = "1.0.111";
      betterdays.version = "1.21.1-3.3.6.3-NEOFORGE";
      biomes-o-plenty.version = "21.1.0.14";
      bountiful-blocks.version = "1.21-0.9.9";
      cc-tweaked.version = "1.120.2";
      chipped.version = "4.0.2";
      cloth-config.version = "15.0.140+neoforge";
      comforts.version = "9.0.5+1.21.1";
      copycats.version = "3.0.8+mc.1.21.1-neoforge";
      create.version = "6.0.10+mc1.21.1";
      create-aeronautics.version = "1.3.1+mc1.21.1";
      create-aeronautics-lift-patch.version = "1.0.0";
      create-aeronautics-transmission-linkage.version = "0.2.7";
      create-aeroworks.version = "1.5.0+mc1.21.1";
      create-better-villagers.version = "1.3.2";
      create-big-cannons.version = "5.11.7";
      create-bits-n-bobs.version = "2.2.7";
      create-bits-n-dyes.version = "1.1.2";
      create-central-kitchen.version = "2.6.0";
      create-cobblestone.version = "1.4.12+neoforge-1.21.1-144";
      create-compatible-storage.version = "2.13.0-mc1.21.1-neoforge";
      create-connected.version = "1.3.2-mc1.21.1";
      create-deco.version = "2.1.3";
      create-design-n-decor.version = "2.2b";
      create-diesel-generators.version = "1.21.1-1.3.15";
      create-dragons-plus.version = "1.11.7b";
      create-dreams-and-desires.version = "2.3a-BETA";
      create-encased.version = "1.21.1-1.9.0-ht3";
      create-enchantment-industry.version = "2.5.3";
      create-factory.version = "0.7b-1.21.1";
      create-food.version = "2.7.1";
      create-garnished.version = "2.1.9.2+1.21.1-neoforged";
      create-goggles.version = "6.1.1";
      create-let-the-adventure-begin.version = "4.1.0";
      create-misc-and-things.version = "4.1.1";
      create-new-age.version = "1.2.0+mc1.21.1";
      create-ore-excavation.version = "1.21.1-1.6.8";
      create-propulsion-simulated.version = "1.1.5";
      create-railways-navigator.version = "1.21.1-beta-0.9.1-C6";
      create-sifting.version = "1.21.1-2.3.0";
      create-steam-n-rails = {
        id = "create-steam-n-rails-1.21.1";
        version = "0.3.0-beta.2+neoforge-mc1.21.1";
      };
      create-trading-floor.version = "3.0.16";
      create-transmission = {
        id = "create-transmission!";
        version = "1.2.2+neoforge-create6-1.21.1";
      };
      create-ultimate-factory.version = "1.9.0";
      createaddition.version = "neoforge-1.21.1-1.7.0";
      createnuclear.version = "1.3.2-beta.3";
      critters-and-companions.version = "2.7.0";
      curios.version = "9.5.1+1.21.1";
      delight-lib.version = "26.05.18-1.21-neoforge";
      delightful-creators.version = "1.2.1";
      dragonlib.version = "1.21.1-beta-3.0.28";
      dungeons-and-taverns.version = "v4.4.4+mod";
      enchanted-vertical-slabs.version = "2.3.2";
      escalated.version = "1.3.2";
      every-compat.version = "1.21-2.11.50";
      extended-ae.version = "1.21-2.2.35-neoforge";
      extendedae-plus.version = "1.6.1";
      farmers-delight.version = "1.21.1-1.3.3";
      farmers-knives.version = "1.21.1-4.2.0";
      forgified-fabric-api.version = "0.116.15+2.3.5+1.21.1";
      geckolib.version = "4.9.2";
      glitchcore.version = "2.1.0.2";
      glodium.version = "1.21-2.2-neoforge";
      gravestone-mod.version = "neoforge-1.21.1-1.0.40";
      guideme.version = "21.1.17";
      immersive-melodies.version = "0.7.1+1.21.1";
      interiors.version = "0.6.1";
      kotlin-for-forge.version = "5.12.0";
      lets-do-brewery-farmcharm-compat.version = "2.1.9";
      lets-do-farm-charm.version = "1.1.23";
      lets-do-furniture.version = "1.1.4";
      lets-do-herbalbrews.version = "1.1.3";
      lets-do-vinery.version = "1.5.3";
      lets-do-wildernature.version = "1.1.5";
      lithostitched.version = "1.8.0+beta4-neoforge-21.1";
      macaws-doors.version = "1.1.5";
      macaws-quark.version = "1.21.1-1.6.1";
      mafglib.version = "0.4.3+mc1.21.1";
      mechanicals-lib.version = "1.21.1-1.1.6";
      mega.version = "4.11.0";
      merequester.version = "1.21.1-1.4.3+neoforge";
      mod-primal.version = "1.1.6";
      moonlight.version = "1.21.1-3.5.0";
      more-delight.version = "26.05.20a-1.21-neoforge";
      nullscape.version = "1.2.14";
      numismatics.version = "1.0.20+neoforge-mc1.21.1";
      platform.version = "1.3.3";
      polymorph.version = "1.1.0+1.21.1";
      quark.version = "4.1-482";
      rechiseled.version = "1.2.5-neoforge-mc1.21";
      rechiseled-create.version = "1.1.1-neoforge-mc1.21";
      reconnectible-chains.version = "2.3.2-1.21.1-neoforge";
      resourceful-lib.version = "3.0.12";
      ribbits.version = "4.1.6";
      rpl.version = "2.1.2";
      sable.version = "2.0.5+mc1.21.1";
      serene-seasons.version = "10.1.0.3";
      slice-and-dice.version = "4.3.3";
      sophisticated-backpacks.version = "1.21.1-3.25.78.2107";
      sophisticated-backpacks-create-integration.version = "1.21.1-0.1.8.134";
      sophisticated-core.version = "1.21.1-1.4.90.2299";
      stone-zone.version = "1.21-2.11.17-neoforge";
      storage-drawers-create-compat.version = "1.0.1+mod";
      storagedrawers.version = "1.21.1-13.11.4";
      strut-your-stuff.version = "1.3.0";
      supermartijn642s-config-lib.version = "1.1.8-neoforge-mc1.21";
      supermartijn642s-core-lib.version = "1.1.24-neoforge-mc1.21";
      supplementaries.version = "1.21.1-3.9.3";
      tectonic.version = "3.0.26-neoforge-21.1";
      terrablender.version = "4.1.0.8";
      terralith.version = "2.6.2";
      tide.version = "2.1.1";
      twigs.version = "1.21.1-3.1.2";
      underground-village = {
        id = "underground-village%2C-stoneholm";
        version = "2.0";
      };
      vanillabackport.version = "1.1.7.10";
      yacl.version = "3.8.2+1.21.1-neoforge";
      yungs-api.version = "1.21.1-NeoForge-5.1.8";
      zeta.version = "1.1-40";
      jade.version = "15.10.6+neoforge";

      # Server stuff
      bluemap.version = "5.7-neoforge";
      neovelocity.version = "1.2.6";
      krypton-fnp.version = "0.2.28.1-1.21.1";
      ferrite-core.version = "7.0.3-neoforge";
      lithium.version = "mc1.21.1-0.15.4-neoforge";
      modernfix.version = "5.27.20+mc1.21.1";
      packet-fixer.version = "3.3.1";
      servercore.version = "1.5.19+1.21.1";
    };
  };
}
