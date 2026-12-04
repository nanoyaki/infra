{ config, ... }:

{
  modules.nixos.mail = {
    imports = [ config.modules.nixos.thunderbird-autoconfig ];
  };

  modules.nixos.thunderbird-autoconfig =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkEnableOption mkOption mkIf;

      format = pkgs.formats.xml { };
      cfg = config.services.thunderbird-autoconfig;
    in

    {
      options.services.thunderbird-autoconfig = {
        enable = mkEnableOption "thunderbird autoconfig" // {
          default = true;
        };

        settings = mkOption {
          inherit (format) type;
          default = { };
        };
      };

      config = mkIf cfg.enable {
        services.thunderbird-autoconfig.settings = {
          clientConfig."@version" = "1.1";
          clientConfig.emailProvider = {
            incomingServer = {
              "@type" = "imap";

              port = 993;
              socketType = "SSL";
              username = "%EMAILADDRESS%";
              authentication = "password-cleartext";
            };

            outgoingServer = {
              "@type" = "smtp";

              port = 465;
              socketType = "SSL";
              username = "%EMAILADDRESS%";
              authentication = "password-cleartext";
            };

            addressBook = {
              "@type" = "carddav";

              username = "%EMAILADDRESS%";
              authentication = "http-basic";
              serverURL = "https://dav.nanoyaki.space";
            };

            calendar = {
              "@type" = "caldav";

              username = "%EMAILADDRESS%";
              authentication = "http-basic";
              serverURL = "https://dav.nanoyaki.space";
            };
          };
        };
      };
    };

  modules.nixos.caddy =
    {
      lib,
      pkgs,
      options,
      config,
      ...
    }:

    let
      inherit (lib)
        optionalAttrs
        mkIf
        mkOrder
        concatMapStringsSep
        ;
    in

    {
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf
          ((config.domains.nanoyaki-space.enable or false) && config.services.thunderbird-autoconfig.enable)
          (
            let
              settingsFile =
                (pkgs.formats.xml { }).generate "config-v1.1.xml"
                  config.services.thunderbird-autoconfig.settings;

              endpoints = [
                "mail/config-v1.1.xml"
                ".well-known/autoconfig/mail/config-v1.1.xml"
                ".well-known/mail-v1.xml"
              ];

              root = pkgs.linkFarm "thunderbird-autoconfig" (
                map (name: {
                  inherit name;
                  path = settingsFile;
                }) endpoints
              );
            in
            {
              services.caddy.virtualHosts."mail.nanoyaki.space".extraConfig = mkOrder 500 ''
                @thunderbird path ${concatMapStringsSep " " (e: "/${e}") endpoints}
                handle @thunderbird {
                  root * ${root}
                  file_server
                }
              '';
            }
          )
      );
    };

  modules.nixos.nanoyaki-space =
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
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf config.services.thunderbird-autoconfig.enable {
          services.thunderbird-autoconfig.settings.clientConfig.emailProvider = {
            "@id" = "nanoyaki.space";

            domain = [ "nanoyaki.space" ];

            displayName = "Nanoyaki.Space Mail";
            displayShortName = "Nanoyaki.Space";

            incomingServer.hostname = "mail.nanoyaki.space";
            outgoingServer.hostname = "mail.nanoyaki.space";
          };
        }
      );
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
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf config.services.thunderbird-autoconfig.enable {
          services.thunderbird-autoconfig.settings.clientConfig.emailProvider.domain = [ "theless.one" ];
        }
      );
    };

  modules.nixos.aslija-com =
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
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf config.services.thunderbird-autoconfig.enable {
          services.thunderbird-autoconfig.settings.clientConfig.emailProvider.domain = [ "aslija.com" ];
        }
      );
    };

  modules.nixos.hanakretzer-de =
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
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf config.services.thunderbird-autoconfig.enable {
          services.thunderbird-autoconfig.settings.clientConfig.emailProvider.domain = [ "hanakretzer.de" ];
        }
      );
    };
}
