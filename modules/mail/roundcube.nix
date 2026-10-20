{
  self,
  config,
  ...
}:

{
  modules.nixos.mail = {
    imports = [ config.modules.nixos.roundcube ];
  };

  modules.nixos.roundcube =
    { pkgs, ... }:

    {
      services.roundcube = {
        enable = true;
        configureNginx = false;

        plugins = [ "managesieve" ];
        dicts = with pkgs.aspellDicts; [
          en
          de
        ];

        extraConfig = ''
          $config['log_logins'] = true;

          $config['smtp_user'] = "%u";
          $config['smtp_pass'] = "%p";

          $config['managesieve_port'] = 4190;
          $config['managesieve_usetls'] = true;
        '';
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
      inherit (lib) optionalAttrs mkIf mkMerge;
    in

    {
      config = mkIf config.services.roundcube.enable (mkMerge [
        {
          services.phpfpm.pools.roundcube.settings."listen.owner" = "caddy";
          services.phpfpm.pools.roundcube.settings."listen.group" = "caddy";

          services.caddy.extraConfig = ''
            (roundcube) {
              handle {
                root * ${config.services.roundcube.package}/public_html

                encode zstd gzip
                file_server

                php_fastcgi unix/${config.services.phpfpm.pools.roundcube.socket} {
                  root ${config.services.roundcube.package}/public_html
                  resolve_root_symlink
                  capture_stderr
                }
              }

              import default_error_handler
            }
          '';
        }
        (optionalAttrs (options ? domains.nanoyaki-space.enable) (
          mkIf config.domains.nanoyaki-space.enable {
            services.caddy.virtualHosts."mail.nanoyaki.space".extraConfig = ''
              import roundcube
            '';
          }
        ))
        (optionalAttrs (options ? domains.aslija-com.enable) (
          mkIf config.domains.aslija-com.enable {
            services.caddy.virtualHosts."mail.aslija.com".extraConfig = ''
              import roundcube
            '';
          }
        ))
        (optionalAttrs (options ? domains.theless-one.enable) (
          mkIf config.domains.theless-one.enable {
            services.caddy.virtualHosts."mail.theless.one".extraConfig = ''
              import roundcube
            '';
          }
        ))
      ]);
    };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        services.roundcube.hostName = "mail.nanoyaki.space";
        services.roundcube.extraConfig = ''
          $config['imap_host'] = "ssl://mail.nanoyaki.space";
          $config['smtp_host'] = "ssl://mail.nanoyaki.space";

          $config['managesieve_host'] = "tls://mail.nanoyaki.space";
        '';
      };
    };

  modules.nixos.mailserver =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        services.roundcube.maxAttachmentSize = config.mailserver.messageSizeLimit / 1024 / 1024;
      };
    };

  modules.nixos.fail2ban =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.roundcube.enable {
        nixpkgs.overlays = [ self.overlays.fail2ban ];

        services.fail2ban.jails.roundcube.enabled = true;
        services.fail2ban.jails.roundcube.settings = {
          filter = "roundcube-auth";
          action = "nftables-allports";
        };
      };
    };

  perSystem =
    { pkgs, ... }:

    {
      packages.fail2ban = pkgs.fail2ban.overrideAttrs {
        patches = [ ./roundcube.patch ];
      };
    };

  overlays.fail2ban =
    { config, ... }:

    {
      inherit (config.packages) fail2ban;
    };
}
