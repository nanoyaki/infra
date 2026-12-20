{ inputs, config, ... }:

{
  flake-file.inputs.nix-forge.url = "github:snylonue/nix-forge";

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.deceased-craft ];
  };

  modules.nixos.deceased-craft =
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

            modpack = pkgs.fetchzip {
              url = "https://mediafilez.forgecdn.net/files/8448/977/DeceasedCraft_Server_Beta_5.10.17.zip";
              hash = "sha256-sRhdWugpn0XTiOMXDuPwA7ihRqg4CMrReQ/RfIMIFzk=";
              stripRoot = false;
            };
          in

          {
            services.minecraft-servers.servers.deceased-craft = {
              enable = true;
              autoStart = true;
              package = pkgs.forgeServers.forge-1_20_1.override { jre_headless = pkgs.zulu21; };
              managementSystem = {
                tmux.enable = false;
                systemd-socket.enable = true;
              };

              extraStopPre = ''
                echo "say Server restart in 10 seconds" > ${stdinSocket.path "deceased-craft"}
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
                server-ip = "0.0.0.0";
                server-port = 25567;
                white-list = true;

                spawn-protection = 0;
                view-distance = 12;
                simulation-distance = 12;

                allow-flight = true;
                allow-nether = false;
                enable-command-block = true;
                generate-structures = false;
                max-tick-time = -1;
                difficulty = "normal";
              };

              operators.nanoyaki = "433b63b5-5f77-4a9f-b834-8463d520500c";

              gamerules = {
                # SMP improvements
                playersSleepingPercentage = 33;
                # Disable movement checks due
                # to server upload speed limits
                disableElytraMovementCheck = true;
              };

              files = {
                "server-icon.png" = "${pkgs.thelessone-minecraft-logomark}/icon.png";

                config = "${modpack}/config";
                defaultconfigs = "${modpack}/defaultconfigs";
                kubejs = "${modpack}/kubejs";
                tacz = "${modpack}/tacz";
                customnpcs = "${modpack}/customnpcs";
              };

              symlinks.mods = "${modpack}/mods";
            };
          }
        )
      );
    };

  modules.nixos.networking =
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
            config.services.minecraft-servers.enable
            && (config.services.minecraft-servers.servers.deceased-craft.enable or false)
          )
          (
            let
              inherit (config.services.minecraft-servers.servers.deceased-craft.serverProperties) server-port;
            in

            {
              networking.firewall.allowedTCPPorts = [ server-port ];
              networking.firewall.allowedUDPPorts = [
                server-port
                24454
              ];
            }
          )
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
            && (config.services.minecraft-servers.servers.deceased-craft.enable or false)
          )
          {
            nixpkgs.overlays = [ inputs.nix-forge.overlays.forge-servers ];
            nixpkgs.allowUnfreePkgNames = [ "forge" ];
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".srv = [
      {
        subdomain = "zombie";
        service = "minecraft";
        protocol = "tcp";
        port = 25567;
        target = "at01.theless.one.";
      }
    ];
  };
}
