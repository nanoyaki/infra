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

              hostname = "mail.%EMAILDOMAIN%";
              port = 993;
              socketType = "SSL";
              username = "%EMAILADDRESS%";
              authentication = "password-cleartext";
            };

            outgoingServer = {
              "@type" = "smtp";

              hostname = "mail.%EMAILDOMAIN%";
              port = 465;
              socketType = "SSL";
              username = "%EMAILADDRESS%";
              authentication = "password-cleartext";
            };

            addressBook = {
              "@type" = "carddav";

              username = "%EMAILADDRESS%";
              authentication = "http-basic";
              serverURL = "https://dav.theless.one";
            };

            calendar = {
              "@type" = "caldav";

              username = "%EMAILADDRESS%";
              authentication = "http-basic";
              serverURL = "https://dav.theless.one";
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
        mkMerge
        mkIf
        mkOrder
        ;
    in

    {
      config = optionalAttrs (options ? services.thunderbird-autoconfig.enable) (
        mkIf config.services.thunderbird-autoconfig.enable (mkMerge [
          {
            services.caddy.extraConfig = ''
              (thunderbird_autoconfig) {
                @thunderbird {
                  method GET
                  path /mail/config-v1.1.xml
                }

                handle @thunderbird {
                  try_files ${
                    ((pkgs.formats.xml { }).generate "config-v1.1.xml" config.services.thunderbird-autoconfig.settings)
                    .outPath
                  }
                }
              }
            '';
          }
          (optionalAttrs (options ? domains.theless-one.enable) (
            mkIf config.domains.theless-one.enable {
              services.caddy.virtualHosts."mail.theless.one".extraConfig = mkOrder 500 ''
                import thunderbird_autoconfig
              '';
            }
          ))
          (optionalAttrs (options ? domains.nanoyaki-space.enable) (
            mkIf config.domains.nanoyaki-space.enable {
              services.caddy.virtualHosts."mail.nanoyaki.space".extraConfig = mkOrder 500 ''
                import thunderbird_autoconfig
              '';
            }
          ))
          (optionalAttrs (options ? domains.aslija-com.enable) (
            mkIf config.domains.aslija-com.enable {
              services.caddy.virtualHosts."mail.aslija.com".extraConfig = mkOrder 500 ''
                import thunderbird_autoconfig
              '';
            }
          ))
        ])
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
