{ inputs, config, ... }:

{
  flake-file.inputs.valheim-server.url = "github:hamburger1984/valheim-server-flake";

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.valheim ];

    services.valheim.worldName = "pre-v1";
    # Turn off the server for a few weeks
    systemd.services.valheim.enable = false;
  };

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
      config = optionalAttrs (options ? services.valheim.enable) (
        mkIf config.services.valheim.enable {
          sops.secrets."valheim/password".sopsFile = ./secrets.yaml;
          sops.templates."valheim.env".file = (pkgs.formats.keyValue { }).generate "valheim.env.template" {
            VH_SERVER_PASSWORD = config.sops.placeholder."valheim/password";
          };

          services.valheim.passwordEnvFile = config.sops.templates."valheim.env".path;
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
