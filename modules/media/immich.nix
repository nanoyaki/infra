{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.immich ];
  };

  modules.nixos.immich =
    { config, ... }:

    {
      services.immich.enable = true;
      services.immich.port = 8006;

      services.immich-public-proxy = {
        enable = true;
        immichUrl = "http://localhost:${toString config.services.immich.port}";
        port = 8007;
        settings.allowDownloadAll = 1;
      };
    };

  modules.nixos.arc-b580 =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.immich.enable {
        services.immich.accelerationDevices = [ "/dev/dri/renderD128" ];
        users.users.${config.services.immich.user}.extraGroups = [
          "video"
          "render"
        ];

        nixpkgs.allowUnfreePkgNames = [ "jellyfin-ffmpeg" ];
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
      config = optionalAttrs (options ? domains.theless-one.enable) (
        mkIf
          (
            config.services.immich.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."immich.theless.one".useACMEHost = "theless.one";
            services.caddy.virtualHosts."images.theless.one".useACMEHost = "theless.one";
          }
      );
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
      config = optionalAttrs (options ? domains.theless-one.enable) (
        mkIf
          (
            config.services.immich.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."immich.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy 127.0.0.1:${toString config.services.immich.port}

              import default_error_handler
            '';

            services.caddy.virtualHosts."images.theless.one".extraConfig = ''
              reverse_proxy 127.0.0.1:${toString config.services.immich-public-proxy.port}

              import default_error_handler
            '';
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.immich.value = "tailnet";
  };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.immich.enable {
        services.rustic.backups.immich.paths = [ "/var/lib/immich" ];
      };
    };
}
