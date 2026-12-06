{
  inputs,
  # config,
  ...
}:

{
  flake-file.inputs = {
    media-manager.url = "github:maxdorninger/MediaManager";
    media-manager.flake = false;

    mediamanager-nix.url = "github:strangeglyph/mediamanager-nix";
  };

  # configurations.nixos.thelessone =
  #   let
  #     flakeCfg = config;
  #   in
  #
  #   { config, ... }:
  #
  #   let
  #     inherit (config.services.media-manager) dataDir;
  #   in
  #
  #   {
  #     imports = [ flakeCfg.modules.nixos.media-manager ];
  #
  #     services.media-manager.dataDir = "/mnt/raid/media-manager";
  #     services.media-manager.settings = {
  #       misc.image_directory = "${dataDir}/images";
  #       misc.tv_directory = "${dataDir}/tv";
  #       misc.movie_directory = "${dataDir}/movie";
  #       misc.torrent_directory = "${dataDir}/download/complete";
  #
  #       misc.tv_libraries = [
  #         {
  #           name = "Shows";
  #           path = "${dataDir}/tv/regular";
  #         }
  #         {
  #           name = "Anime";
  #           path = "${dataDir}/tv/anime";
  #         }
  #       ];
  #
  #       misc.movie_libraries = [
  #         {
  #           name = "Movies";
  #           path = "${dataDir}/movie/regular";
  #         }
  #         {
  #           name = "Anime Movies";
  #           path = "${dataDir}/movie/anime";
  #         }
  #       ];
  #     };
  #   };

  modules.nixos.media-manager = {
    imports = [ inputs.mediamanager-nix.nixosModules.default ];

    services.media-manager = {
      enable = true;
      postgres.enable = true;
      port = 8092;

      settings = {
        misc.cors_urls = [ "http://127.0.0.1:8092" ];

        auth = {
          email_password_resets = false;
          registration_enabled = true;

          admin_emails = [ "contact@nanoyaki.space" ];

          openid_connect = {
            enabled = true;
            client_id = "e44d4e82-d823-459b-9277-3e8ec75c1c78";
            configuration_endpoint = "https://id.theless.one/.well-known/openid-configuration";
            name = "Pocket ID";
          };
        };

        metadata.tvdb.tvdb_relay_url = "https://metadata-relay.dorninger.co/tvdb";
        metadata.tmdb = {
          tmdb_relay_url = "https://metadata-relay.dorninger.co/tmdb";
          primary_languages = [
            "en"
            "de"
          ];
          default_language = "en";
        };

        indexers = {
          title_scoring_rules = [
            {
              name = "prefer_h265";
              keywords = [
                "h265"
                "hevc"
                "x265"
                "h.265"
                "x.265"
              ];
              score_modifier = 100;
              negate = false;
            }
            {
              name = "avoid_cam";
              keywords = [
                "cam"
                "camrip"
                "bdscr"
                "ddc"
                "dvdscreener"
                "dvdscr"
                "hdcam"
                "hdtc"
                "hdts"
                "scr"
                "screener"
                "telesync"
                "ts"
                "webscreener"
                "tc"
                "telecine"
                "tvrip"
              ];
              score_modifier = -10000;
              negate = false;
            }
          ];

          indexer_flag_scoring_rules = [
            {
              name = "reject_nuked";
              flags = [ "nuked" ];
              score_modifier = -10000;
              negate = false;
            }
          ];

          scoring_rule_sets = [
            {
              name = "default";
              libraries = [
                "ALL_TV"
                "ALL_MOVIES"
              ];
              rule_names = [
                "prefer_h265"
                "avoid_cam"
                "reject_nuked"
              ];
            }
          ];
        };
      };
    };
  };

  modules.nixos.rustic =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.rustic.backups.media-manager.paths = [ "/var/lib/media-manager" ];
        }
      );
    };

  modules.nixos.transmission =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.settings.torrents.transmission = {
            enabled = true;
            https_enabled = false;
            host = if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1";
            port = config.services.transmission.settings.rpc-port;
            path = "/transmission/rpc";
          };
        }
      );
    };

  modules.nixos.prowlarr =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.settings.indexers.prowlarr = {
            enabled = true;
            url = "http://${
              if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
            }:${toString config.services.prowlarr.settings.server.port}";
            timeout_seconds = 60;
          };
        }
      );
    };

  modules.nixos.sabnzbd =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.settings.torrents.sabnzbd = {
            enabled = true;
            host = "http://${if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"}";
            port = config.services.sabnzbd.settings.misc.port;
            base_path = "/api";
          };
        }
      );
    };

  modules.nixos.vpn-confinement =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.host = "192.168.15.1";
          services.media-manager.settings.misc.cors_urls = [ "http://192.168.15.1:8092" ];

          systemd.services.media-manager.vpnConfinement = {
            enable = true;
            vpnNamespace = "wg";
          };

          vpnNamespaces.wg.portMappings = [
            {
              from = config.services.media-manager.port;
              to = config.services.media-manager.port;
            }
          ];
        }
      );
    };

  modules.nixos.media =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.group = "arr";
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
      config =
        optionalAttrs ((options ? services.media-manager.enable) && (options ? domains.theless-one.enable))
          (
            mkIf
              (
                config.services.media-manager.enable
                && config.domains.theless-one.enable
                && config.services.tailscale.enable
              )
              {
                services.caddy.virtualHosts."media.theless.one".useACMEHost = "theless.one";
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
      config =
        optionalAttrs ((options ? services.media-manager.enable) && (options ? domains.theless-one.enable))
          (
            mkIf
              (
                config.services.media-manager.enable
                && config.domains.theless-one.enable
                && config.services.tailscale.enable
              )
              {
                services.caddy.virtualHosts."media.theless.one".extraConfig = ''
                  import tailnet

                  reverse_proxy ${
                    if (options ? vpnNamespaces) then "192.168.15.1" else "127.0.0.1"
                  }:${toString config.services.media-manager.port}

                  import default_error_handler
                '';
              }
          );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.media.value = "tailnet";
  };

  modules.nixos.theless-one =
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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          services.media-manager.settings = {
            misc.frontend_url = "https://media.theless.one";
            misc.cors_urls = [ "https://media.theless.one" ];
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
      inherit (lib)
        mkOption
        types
        optionalAttrs
        mkIf
        mkMerge
        ;
    in

    {
      options.services.media-manager.secrets = mkOption {
        type = types.attrsOf types.str;
        default = { };
      };

      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable (mkMerge [
          {
            security.nix-secrets.secrets."media-manager/oidc-secret" = { };
            services.media-manager.secrets.MEDIAMANAGER_AUTH__OPENID_CONNECT__CLIENT_SECRET =
              toString
                config.security.nix-secrets.secrets."media-manager/oidc-secret";

            security.nix-secrets.templates."media-manager.env".content =
              (pkgs.formats.keyValue { }).generate "media-manager.env.tpl"
                config.services.media-manager.secrets;

            services.media-manager.environmentFile =
              config.security.nix-secrets.templates."media-manager.env".path;
          }
          (mkIf config.services.transmission.enable {
            services.media-manager.secrets.MEDIAMANAGER_TORRENTS__TRANSMISSION__USERNAME =
              toString
                config.security.nix-secrets.secrets."transmission/username";
            services.media-manager.secrets.MEDIAMANAGER_TORRENTS__TRANSMISSION__PASSWORD =
              toString
                config.security.nix-secrets.secrets."transmission/password";
          })
          (mkIf config.services.sabnzbd.enable {
            services.media-manager.secrets.MEDIAMANAGER_TORRENTS__SABNZBD__API_KEY =
              toString
                config.security.nix-secrets.secrets."sabnzbd/api-key";
          })
          (mkIf config.services.prowlarr.enable {
            security.nix-secrets.secrets."media-manager/prowlarr" = { };
            services.media-manager.secrets.MEDIAMANAGER_INDEXERS__PROWLARR__API_KEY =
              toString
                config.security.nix-secrets.secrets."media-manager/prowlarr";
          })
        ])
      );
    };
}
