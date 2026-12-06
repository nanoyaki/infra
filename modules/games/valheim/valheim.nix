{
  inputs,
  # config,
  ...
}:

{
  flake-file.inputs.valheim-server.url = "github:hamburger1984/valheim-server-flake";

  # configurations.nixos.thelessone = {
  #   imports = [ config.modules.nixos.valheim ];

  #   services.valheim.worldName = "pre-v1";
  # };

  modules.nixos.valheim = {
    imports = [ inputs.valheim-server.nixosModules.default ];

    services.valheim = {
      enable = true;
      openFirewall = true;

      noGraphics = true;
      public = true;
      serverName = "LSQ Gaming";
      adminList = [ "76561198294979887" ];
    };

    nixpkgs.allowUnfreePkgNames = [
      "steamworks-sdk-redist"
      "valheim-server"
    ];
  };

  configurations.dns."theless.one" = {
    domains."theless.one".srv = [
      {
        service = "valheim";
        protocol = "tcp";
        subdomain = "valheim";
        port = 2456;
        target = "at01.theless.one.";
      }
    ];
  };

  modules.nixos.hardening =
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
      config = optionalAttrs (options ? services.valheim.enable) (
        mkIf config.services.valheim.enable {
          systemd.services.valheim.serviceConfig = {
            CapabilityBoundingSet = "";
            SystemCallFilter = [
              "@system-service"
              "@mount"
              "unshare"
              "setns"
              "pivot_root"
              "capset"
            ];
            ReadWritePaths = [ "/var/lib/valheim" ];
            NoNewPrivileges = true;
            ProtectClock = true;
            RestrictSUIDSGID = true;
            LockPersonality = true;
            RestrictRealtime = true;
            RestrictAddressFamilies = [
              "AF_INET"
              "AF_INET6"
            ];
            # Mono...
            # MemoryDenyWriteExecute = true;
            ProtectHostname = true;
            ProtectSystem = "strict";
            PrivateTmp = true;
            ProtectHome = true;
            PrivateDevices = true;
            ProtectControlGroups = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectProc = "invisible";
          };
        }
      );
    };

  modules.nixos.nix-secrets =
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
      config = optionalAttrs (options ? services.valheim.enable) (
        mkIf config.services.valheim.enable {
          security.nix-secrets.secrets."valheim/password" = { };
          security.nix-secrets.templates."valheim.env".content =
            (pkgs.formats.keyValue { }).generate "valheim.env.template"
              {
                VH_SERVER_PASSWORD = toString config.security.nix-secrets.secrets."valheim/password";
              };

          services.valheim.passwordEnvFile = config.security.nix-secrets.templates."valheim.env".path;
        }
      );
    };

  modules.nixos.rustic =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.valheim.enable or false) {
        services.rustic.backups.valheim.paths = [
          "/var/lib/valheim/.config/unity3d/IronGate/Valheim/worlds_local"
        ];
      };
    };
}
