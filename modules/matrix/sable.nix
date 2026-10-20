{ config, ... }:

{
  modules.nixos.matrix = {
    imports = [ config.modules.nixos.sable ];
  };

  modules.nixos.sable =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib)
        types
        mkEnableOption
        mkOption
        literalExpression
        mkIf
        ;

      format = pkgs.formats.json { };
      cfg = config.services.sable;
    in

    {
      options.services.sable = {
        enable = mkEnableOption "sable, a web-client for matrix" // {
          default = true;
        };

        settings = mkOption {
          type = types.submodule {
            freeformType = format.type;

            options = {
              defaultHomeserver = mkOption {
                type = types.ints.between 0 (builtins.length cfg.settings.homeserverList);
                default = 0;
                example = literalExpression "1";
                description = ''
                  The index of the default homeserver in {option}`services.sable.settings.homeserverList`
                '';
              };

              homeserverList = mkOption {
                type = types.listOf types.str;
                default = [ ];
                example = literalExpression ''[ "sable.moe" "matrix.org" ]'';
                description = ''
                  A list of homeservers to advertise before logging in
                '';
              };

              allowCustomHomeservers = mkOption {
                type = types.bool;
                default = false;
                description = ''
                  Whether to allow accessing homeservers not listed in {option}`services.sable.settings.homeserverList`
                '';
              };

              featuredCommunities = {
                openAsDefault = mkEnableOption "opening featured communities by default";

                spaces = mkOption {
                  type = types.listOf types.str;
                  default = [ ];
                  description = ''
                    Featured spaces to advertise
                  '';
                };

                rooms = mkOption {
                  type = types.listOf types.str;
                  default = [ ];
                  description = ''
                    Featured spaces to advertise
                  '';
                };

                servers = mkOption {
                  type = types.listOf types.str;
                  default = [ ];
                };
              };
            };
          };
          default = { };
        };
      };

      config = mkIf config.services.sable.enable {
        services.sable.settings = {
          allowCustomHomeservers = false;
          defaultHomeserver = 0;
          featuredCommunities.servers = [
            "unredacted.org"
            "4d2.org"
          ];
        };
      };
    };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date".cname.web.value = "@";
  };

  modules.nixos.continuwuity =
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
        optionalAttrs ((options ? domains.serdexmethylpheni-date) && (options ? services.sable.enable))
          (
            mkIf (config.services.sable.enable && config.domains.serdexmethylpheni-date.enable) {
              services.sable.settings.homeserverList = [
                config.services.matrix-continuwuity.settings.global.server_name
              ];
            }
          );
    };

  modules.nixos.serdexmethylpheni-date =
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
      config = optionalAttrs (options ? services.sable.enable) (
        mkIf (config.services.sable.enable && config.domains.serdexmethylpheni-date.enable) {
          services.sable.settings.featuredCommunities.rooms = [ "#general:serdexmethylpheni.date" ];
        }
      );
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
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config =
        optionalAttrs
          ((options ? domains.serdexmethylpheni-date.enable) && (options ? services.sable.enable))
          (
            mkIf (config.services.sable.enable && config.domains.serdexmethylpheni-date.enable) {
              services.caddy.virtualHosts."web.serdexmethylpheni.date".extraConfig = ''
                root * ${pkgs.sable.override { conf = config.services.sable.settings; }}
                encode zstd gzip
                file_server {
                  precompressed br
                }
                try_files {path} /index.html
              '';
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
        optionalAttrs ((options ? domains.serdexmethylpheni-date) && (options ? services.sable.enable))
          (
            mkIf
              (
                config.services.sable.enable
                && config.services.caddy.enable
                && config.domains.serdexmethylpheni-date.enable
              )
              {
                services.caddy.virtualHosts."web.serdexmethylpheni.date".useACMEHost = "serdexmethylpheni.date";
              }
          );
    };
}
