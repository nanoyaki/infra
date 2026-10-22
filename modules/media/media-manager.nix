{ inputs, config, ... }:

{
  flake-file.inputs.mediamanager-nix.url = "github:strangeglyph/mediamanager-nix";

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.media-manager ];

    services.media-manager.settings = {
      misc.tv_libraries = [
        {
          name = "Shows";
          path = "/mnt/raid/arr-stack/libraries/shows";
        }
        {
          name = "Anime";
          path = "/mnt/raid/arr-stack/libraries/anime/shows";
        }
      ];

      misc.movie_libraries = [
        {
          name = "Movies";
          path = "/mnt/raid/arr-stack/libraries/movies";
        }
        {
          name = "Anime";
          path = "/mnt/raid/arr-stack/libraries/anime/movies";
        }
      ];
    };
  };

  modules.nixos.media-manager =
    { config, ... }:

    let
      cfg = config.services.media-manager;
    in

    {
      imports = [ inputs.mediamanager-nix.nixosModules.default ];

      systemd.tmpfiles.settings."10-mediamanager" = {
        "${cfg.dataDir}/movies".d = { inherit (cfg) user; };
        "${cfg.dataDir}/shows".d = { inherit (cfg) user; };
        "${cfg.dataDir}/images".d = { inherit (cfg) user; };
        "${cfg.dataDir}/torrents".d = { inherit (cfg) user; };
      };

      services.media-manager = {
        enable = true;
        postgres.enable = true;
        port = 8092;
        dataDir = "/var/lib/media-manager";

        settings = {
          auth = {
            email_password_resets = false;
            registration_enabled = true;

            admin_emails = [ "contact@nanoyaki.space" ];

            openid_connect = {
              enabled = true;
              client_id = "media-manager";
              configuration_endpoint = "https://id.theless.one/oauth2/openid/media-manager/.well-known/openid-configuration";
              name = "Kanidm";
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
        };
      };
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

                  reverse_proxy 127.0.0.1:${toString config.services.media-manager.port}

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
      config = optionalAttrs (options ? services.media-manager.enable) (
        mkIf config.services.media-manager.enable {
          sops.secrets."kanidm/media-manager".sopsFile = ../web/openid/secrets.yaml;
          sops.templates."media-manager.env".file = (pkgs.formats.keyValue { }) "media-manager.env.tpl" {
            MEDIAMANAGER_AUTH__OPENID_CONNECT__CLIENT_SECRET = config.sops.placeholder."kanidm/media-manager";
          };

          services.media-manager.environmentFile = config.sops.templates."media-manager.env".path;
        }
      );
    };
}
