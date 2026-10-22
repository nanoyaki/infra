{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.headscale ];
  };

  modules.nixos.headscale =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkOption;

      format = pkgs.formats.json { };
      cfg = config.services.headscale;
    in

    {
      options.services.headscale.policySettings = mkOption {
        type = format.type;
        default = { };
      };

      config.services.headscale = {
        enable = true;

        address = "127.0.0.1";
        port = 8001;

        policySettings = {
          grants = [
            {
              src = [ "autogroup:member" ];
              dst = [ "autogroup:self" ];
              ip = [ "*" ];
            }
            {
              src = [ "autogroup:member" ];
              dst = [ "tag:server" ];
              ip = [
                "443"
                "80"
                "53"
                "25565"
              ];
            }
            {
              src = [ "tag:server" ];
              dst = [ "tag:server" ];
              ip = [
                "30050"
                "30056"
              ];
            }
            {
              src = [
                "contact@nanoyaki.space"
                "tag:hana"
              ];
              dst = [ "tag:hana" ];
              ip = [ "*" ];
            }
            {
              src = [ "contact@nanoyaki.space" ];
              dst = [ "tag:server" ];
              ip = [ "22" ];
            }
            {
              src = [
                "contact@nanoyaki.space"
                "tag:hana"
              ];
              dst = [ "autogroup:internet" ];
              via = [ "tag:exit" ];
              ip = [ "*" ];
            }
          ];

          tagOwners = {
            "tag:exit" = [ ];
            "tag:server" = [ ];
            "tag:hana" = [ "contact@nanoyaki.space" ];
          };

          autoApprovers.exitNode = [ "tag:exit" ];

          nodeAttrs = [
            {
              target = [ "*" ];
              attr = [ "magicdns-aaaa" ];
            }
          ];
        };

        settings = {
          server_url = "https://headscale.nanoyaki.space";

          prefixes.v4 = "100.64.0.0/10";
          prefixes.v6 = "fd7a:115c:a1e0::/48";

          policy.path = (format.generate "policy.json" cfg.policySettings).outPath;

          dns.magic_dns = false;
          dns.override_local_dns = false;
        };
      };
    };

  modules.nixos.sops =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.headscale.enable && config.services.kanidm.server.enable) {
        # First defined in kanidm.nix
        sops.secrets."kanidm/headscale".owner = config.services.headscale.user;

        services.headscale.settings.node.expiry = 0;
        services.headscale.settings.oidc = {
          issuer = "https://id.theless.one/oauth2/openid/headscale/.well-known/openid-configuration";
          client_id = "headscale";
          client_secret_path = config.sops.secrets."kanidm/headscale".path;
          pkce.enabled = true;
          pkce.method = "S256";

          scope = [
            "openid"
            "profile"
            "email"
            "groups"
          ];
        };
      };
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
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.headscale.enable) {
          services.caddy.virtualHosts."headscale.nanoyaki.space" = {
            listenAddresses = [
              "0.0.0.0"
              "::"
            ];

            extraConfig = ''
              reverse_proxy 127.0.0.1:${toString config.services.headscale.port}

              import default_error_handler
            '';
          };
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
      inherit (lib) mkIf optionalAttrs;
    in

    {
      config = optionalAttrs (options ? domains.nanoyaki-space.enable) (
        mkIf (config.domains.nanoyaki-space.enable && config.services.headscale.enable) {
          services.caddy.virtualHosts."headscale.nanoyaki.space".useACMEHost = "nanoyaki.space";
        }
      );
    };
}
