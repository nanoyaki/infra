{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.kanidm ];
  };

  modules.nixos.kanidm =
    { pkgs, config, ... }:

    {
      services.kanidm = {
        package = pkgs.kanidm_1_11.withSecretProvisioning;

        server.enable = true;
        server.settings = {
          origin = "https://id.theless.one";
          domain = "id.theless.one";
          bindaddress = "127.0.0.1:8443";
          ldapbindaddress = "127.0.0.1:3636";
          http_client_address_info.x-forward-for = [
            "127.0.0.1"
            "127.0.0.0/8"
          ];
        };

        provision = {
          instanceUrl = "https://127.0.0.1:8443";
          acceptInvalidCerts = true;
          enable = true;
          autoRemove = true;

          groups = {
            # default group for all users
            users.members = builtins.attrNames config.services.kanidm.provision.persons;
            infrastructure.members = [ "nano" ];

            media_users.members = [ "nano" ];
            forgejo_users.members = [ "nano" ];
          };

          persons = {
            nano.displayName = "nano";
            nano.mailAddresses = [ "contact@nanoyaki.space" ];
          };

          systems.oauth2 = {
            media-manager = {
              displayName = "Media Manager";
              originUrl = "https://media.theless.one/api/v1/auth/oauth/callback";
              imageFile = ../../media/media-manager.svg;
              originLanding = "https://media.theless.one";
              public = true;

              scopeMaps.media_users = [
                "openid"
                "email"
                "profile"
                "groups"
              ];
            };

            forgejo = {
              displayName = "Git";
              originUrl = "https://git.theless.one/user/oauth2/Kanidm/callback";
              imageFile = ../forgejo.svg;
              originLanding = "https://git.theless.one";
              public = true;

              scopeMaps.forgejo_users = [
                "openid"
                "email"
                "profile"
                "groups"
              ];
            };
          };
        };
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.kanidm.server.enable {
        services.caddy.virtualHosts."id.theless.one" = {
          listenAddresses = [
            "0.0.0.0"
            "::"
          ];

          extraConfig = ''
            import default_error_handler

            # Serve ACME challenges from filesystem (for NixOS ACME service)
            handle /.well-known/acme-challenge/* {
              root * /var/lib/acme/acme-challenge
              file_server
            }

            # Reverse proxy everything else to kanidm (HTTPS with self-signed cert on localhost)
            reverse_proxy https://127.0.0.1:8443 {
              header_up X-Real-IP {remote_host}
              header_up X-Forwarded-For {remote_host}
              header_up X-Forwarded-Proto {scheme}
              transport http {
                tls_server_name id.theless.one
                tls_insecure_skip_verify
              }
            }
          '';
        };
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
            config.services.caddy.enable
            && config.services.kanidm.server.enable
            && config.domains.theless-one.enable
          )
          {
            systemd.services.kanidm.serviceConfig.SupplementaryGroups = [ config.security.acme.defaults.group ];

            services.kanidm.server.settings.tls_chain = "/var/lib/acme/theless.one/fullchain.pem";
            services.kanidm.server.settings.tls_key = "/var/lib/acme/theless.one/key.pem";

            services.caddy.virtualHosts."id.theless.one".useACMEHost = "theless.one";

            security.acme.certs."theless.one".reloadServices = config.security.acme.defaults.reloadServices ++ [
              "kanidm.service"
            ];
          }
      );
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.id.value = "de01";
  };

  modules.nixos.headscale =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.kanidm.server.enable {
        services.kanidm.provision.groups.headscale_users.members = [ "nano" ];

        services.kanidm.provision.systems.oauth2.headscale = {
          displayName = "Headscale VPN Authority";
          originUrl = "https://headscale.nanoyaki.space/oidc/callback";
          imageFile = ../../vpn/headscale.svg;
          originLanding = "https://headscale.nanoyaki.space";

          scopeMaps.headscale_users = [
            "openid"
            "email"
            "profile"
            "groups"
          ];
        };
      };
    };

  modules.nixos.sops =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkMerge mkIf;
    in

    {
      config = mkIf config.services.kanidm.server.enable (mkMerge [
        {
          sops.secrets."kanidm/admin".sopsFile = ./secrets.yaml;
          sops.secrets."kanidm/idm-admin".sopsFile = ./secrets.yaml;

          services.kanidm.provision = {
            adminPasswordFile = config.sops.secrets."kanidm/admin".path;
            idmAdminPasswordFile = config.sops.secrets."kanidm/idm-admin".path;
          };

          # Media manager
          sops.secrets."kanidm/media-manager".sopsFile = ./secrets.yaml;
          services.kanidm.provision.systems.oauth2.media-manager.basicSecretFile =
            config.sops.secrets."kanidm/media-manager".path;

          sops.secrets."kanidm/headscale".sopsFile = ./secrets.yaml;
          services.kanidm.provision.systems.oauth2.headscale.basicSecretFile =
            config.sops.secrets."kanidm/headscale".path;

          sops.secrets."forgejo/oidc-secret".sopsFile = ../secrets.yaml;
          services.kanidm.provision.systems.oauth2.forgejo.basicSecretFile =
            config.sops.secrets."forgejo/oidc-secret".path;
        }
      ]);
    };
}
