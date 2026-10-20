{ self, ... }:

{
  modules.dns.dnscontrol =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (self.lib.dnscontrol)
        mkEntry
        mkDomainValues
        mkProvider
        mkRegistrar
        mkCredsJson
        ;

      inherit (lib)
        mkOption
        types
        concatLines
        mapAttrsToList
        ;
    in

    {
      options = {
        domains = mkOption {
          type = types.attrsOf (
            types.submodule {
              options.provider = mkOption {
                type = types.str;
              };

              options.registrar = mkOption {
                type = types.str;
              };
            }
          );
        };

        credentials = mkOption {
          type = types.attrsOf (
            types.submodule {
              freeformType =
                with types;

                attrsOf (oneOf [
                  int
                  str
                  float
                  bool
                ]);

              options.type = mkOption {
                type = types.enum [ "porkbun" ];
                default = "porkbun";
              };
            }
          );
          default = { };
          example = lib.literalExpression ''
            {
              provider_id = {
                type = "porkbun";
                api_key = "EVNIRONMENT_VARIABLE_XYZ_1";
                secret_key = "SECRET_API_KEY_PROVIDER_1";
              };

              registrar_id = {
                type = "porkbun";
                api_key = "EVNIRONMENT_VARIABLE_XYZ_2";
                secret_key = "SECRET_API_KEY_PROVIDER_2";
              };
            }
          '';
        };

        extraConfig = mkOption {
          type = types.lines;
          default = "";
        };

        outputs = {
          configFile = mkOption {
            type = types.path;
            default = pkgs.writeText "dnsconfig.js" ''
              ${concatLines (
                (mkDomainValues config.domains "provider" mkProvider)
                ++ (mkDomainValues config.domains "registrar" mkRegistrar)
                ++ (mapAttrsToList mkEntry config.domains)
              )}
              ${config.extraConfig}
            '';
            readOnly = true;
          };

          credentialsFile = mkOption {
            type = types.path;
            default = pkgs.writeText "creds.json" (mkCredsJson config.credentials);
          };
        };
      };

      config.outputs.package = pkgs.symlinkJoin {
        inherit (pkgs.dnscontrol) pname version;
        nativeBuildInputs = [ pkgs.makeWrapper ];
        paths = [ pkgs.dnscontrol ];
        postBuild = ''
          makeWrapper $out/bin/dnscontrol $out/bin/dnspush \
            --add-flag 'push' \
            --add-flag '--config=${config.outputs.configFile.outPath}' \
            --add-flag '--creds=${config.outputs.credentialsFile.outPath}'

          makeWrapper $out/bin/dnscontrol $out/bin/dnsdiff \
            --add-flag 'preview' \
            --add-flag '--config=${config.outputs.configFile.outPath}' \
            --add-flag '--creds=${config.outputs.credentialsFile.outPath}'
        '';

        meta.mainProgram = "dnsdiff";
      };
    };
}
