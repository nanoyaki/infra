{ self, config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.jellyfin ];
  };

  modules.nixos.jellyfin = {
    nixpkgs.overlays = [ self.overlays.jellyfin-web ];
    services.jellyfin.enable = true;
  };

  modules.nixos.media =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.jellyfin.enable {
        services.jellyfin.group = "arr";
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
            config.services.jellyfin.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."jellyfin.theless.one".useACMEHost = "theless.one";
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
            config.services.jellyfin.enable
            && config.domains.theless-one.enable
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."jellyfin.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy 127.0.0.1:8096

              import default_error_handler
            '';
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.jellyfin.value = "tailnet";
  };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.jellyfin.enable {
        services.rustic.backups.jellyfin.paths = [ "/var/lib/jellyfin" ];
        services.rustic.backups.jellyfin.exclude = [
          "/var/lib/jellyfin/metadata/library"
          "/var/lib/jellyfin/data/subtitles"
        ];
      };
    };

  modules.nixos.arc-b580 =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.jellyfin.enable {
        nixpkgs.overlays = [ self.overlays.jellyfin-ffmpeg-intel ];

        users.users.${config.services.jellyfin.user}.extraGroups = [
          "video"
          "render"
        ];

        nixpkgs.allowUnfreePkgNames = [ "jellyfin-ffmpeg" ];

        services.jellyfin.hardwareAcceleration = {
          enable = true;
          device = "/dev/dri/renderD128";
          type = "qsv";
        };
      };
    };

  perSystem =
    { lib, pkgs, ... }:

    {
      packages.jellyfin-ffmpeg-intel = pkgs.jellyfin-ffmpeg.override {
        ffmpeg_8-full = pkgs.ffmpeg_8-full.override {
          withMfx = false; # Older media driver
          withVpl = true; # New driver for Arc GPUs
          withUnfree = true;
        };
      };

      packages.jellyfin-web = pkgs.jellyfin-web.overrideAttrs (prevAttrs: {
        postPatch = lib.concatLines [
          (prevAttrs.postPatch or "")
          ''
            sed -i 's/elem\.target = [^;]*/elem.target = "_self"/' \
              src/apps/legacy/controllers/session/login/index.js
          ''
        ];

        postInstall = lib.concatLines [
          (prevAttrs.postInstall or "")
          ''
            install -m600 $out/share/jellyfin-web/main.jellyfin.bundle.js \
              main.jellyfin.bundle.js
            sed -i 's/enableBackdrops:function(){return [^}]*}/enableBackdrops:function(){return E}/' \
              main.jellyfin.bundle.js
            install -m444 main.jellyfin.bundle.js \
              $out/share/jellyfin-web/main.jellyfin.bundle.js

            install -m600 $out/share/jellyfin-web/index.html \
              index.html
            sed -i 's#</body>#<script plugin="InPlayerEpisodePreview" version="2.4.0.3" src="/InPlayerPreview/ClientScript" async></script></body>#' \
              index.html
            install -m444 index.html \
              $out/share/jellyfin-web/index.html
          ''
        ];
      });
    };

  overlays.jellyfin-ffmpeg-intel =
    _final: _prev:
    { config, ... }:

    {
      jellyfin-ffmpeg = config.packages.jellyfin-ffmpeg-intel;
    };

  overlays.jellyfin-web =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages) jellyfin-web;
    };
}
