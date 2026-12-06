{
  inputs,
  self,
  config,
  ...
}:

{
  flake-file.inputs.nix-minecraft.url = "github:Infinidoge/nix-minecraft";

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.minecraft ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.minecraft ];

    services.minecraft-servers.dataDir = "/srv/minecraft";
  };

  modules.nixos.minecraft =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib)
        mkOption
        types
        optional
        mkDefault
        mkIf
        getName
        splitString
        ;

      inherit (builtins) isList elemAt;

      minecraftUUID =
        types.strMatching "([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}|[0-9a-f]{32})"
        // {
          description = "Minecraft UUID";
        };

      cfg = config.services.minecraft-servers;
    in

    {
      imports = [ inputs.nix-minecraft.nixosModules.minecraft-servers ];

      options.services.minecraft-servers = {
        # Global options, just taken from the
        # server-specific ones specified upstream
        bannedPlayers = mkOption {
          type = types.attrsOf (
            types.coercedTo minecraftUUID (v: { uuid = v; }) (
              types.submodule {
                options = {
                  uuid = mkOption {
                    type = minecraftUUID;
                    description = "The banned player's UUID";
                    example = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx";
                  };
                  created = mkOption {
                    type = lib.types.nullOr lib.types.str;
                    description = "The date of the ban";
                    default = null;
                    example = "2025-12-01 09:00:00 -0500";
                  };
                  source = mkOption {
                    type = lib.types.nullOr lib.types.str;
                    description = "The source of the ban";
                    default = null;
                    example = "Server";
                  };
                  expires = mkOption {
                    type = lib.types.nullOr lib.types.str;
                    description = "When the ban expires, if ever";
                    default = null;
                    example = "forever";
                  };
                  reason = mkOption {
                    type = lib.types.nullOr lib.types.str;
                    description = "The reason for the ban, if any.";
                    default = null;
                    example = "Banned by an operator.";
                  };
                };
              }
            )
          );
          default = { };
        };

        whitelist = mkOption {
          type = types.attrsOf minecraftUUID;
          default = { };
        };

        servers = mkOption {
          type = types.attrsOf (
            types.submodule (
              { name, config, ... }:

              {
                options = {
                  mods = mkOption {
                    type = with types; either (listOf package) package;
                    default = [ ];
                    description = ''
                      Mods to install to the server
                    '';
                  };

                  datapacks = mkOption {
                    type = with types; either (listOf package) package;
                    default = [ ];
                    description = ''
                      Datapacks to install to the world of the server
                    '';
                  };

                  gamerules = mkOption {
                    type = with types; attrsOf (either bool int);
                    default = { };
                    description = ''
                      Game rules to set on the server
                    '';
                    apply =
                      gamerules:

                      if gamerules != { } then
                        pkgs.mkGamerules {
                          inherit gamerules;
                          version =
                            config.package.passthru.gameVersion or (elemAt (splitString "-" config.package.version) 0);
                        }
                      else
                        null;
                  };
                };

                config = {
                  symlinks = mkIf (config.mods != [ ]) {
                    mods =
                      if isList config.mods then
                        pkgs.linkFarmFromDrvs "minecraft-server-${name}-mods" config.mods
                      else
                        config.mods;
                  };

                  files = mkIf (config.datapacks != [ ] || config.gamerules != { }) {
                    "${config.serverProperties.level-name or "world"}/datapacks" =
                      if isList config.datapacks then
                        pkgs.linkFarmFromDrvs "datapacks" (
                          config.datapacks ++ optional (config.gamerules != null) config.gamerules
                        )
                      else if config.gamerules != null then
                        pkgs.symlinkJoin {
                          name = "minecraft-server-${name}-datapacks";
                          paths = [ config.datapacks ];
                          postBuild = ''
                            ln -s "${config.gamerules}" "$out/${getName config.gamerules}"
                          '';
                        }
                      else
                        config.datapacks;
                  };

                  inherit (cfg) whitelist bannedPlayers;
                };
              }
            )
          );
        };
      };

      config.services.minecraft-servers = {
        enable = true;
        eula = true;
        dataDir = mkDefault "/var/lib/minecraft";
      };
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
        optionalAttrs
        mkIf
        mkOption
        mapAttrs
        hasInfix
        replaceString
        ;

      format = pkgs.formats.keyValue { };
    in

    {
      options.services.minecraft-servers.secrets = mkOption {
        type = format.type;
        default = { };
        apply = mapAttrs (_: value: if hasInfix "'" value then replaceString "'" "\\'" value else value);
      };

      config = optionalAttrs (options ? services.minecraft-servers.enable) (
        mkIf (config.services.minecraft-servers.enable) {
          security.nix-secrets.templates."minecraft.env".content =
            format.generate "minecraft.env.tpl" config.services.minecraft-servers.secrets;
          services.minecraft-servers.environmentFile =
            config.security.nix-secrets.templates."minecraft.env".path;
        }
      );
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
      config = optionalAttrs (options ? services.minecraft-servers.enable) (
        mkIf (config.services.minecraft-servers.enable) {
          services.rustic.backups.nix-minecraft.paths = [ config.services.minecraft-servers.dataDir ];
        }
      );
    };

  modules.nixos.nix =
    {
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.minecraft-servers.enable or false) {
        nixpkgs.overlays = [
          inputs.nix-minecraft.overlays.default
          self.overlays.thelessone-minecraft-logomark
          self.overlays.mkGamerules
          self.overlays.modpacks
        ];

        nixpkgs.allowUnfreePkgNames = [ "minecraft-server" ];
      };
    };

  perSystem =
    { pkgs, ... }:

    {
      packages.thelessone-minecraft-logomark = pkgs.callPackage (
        {
          runCommand,
          imagemagick,
          fetchurl,
        }:

        runCommand "thelessone-minecraft-logomark"
          {
            nativeBuildInputs = [ imagemagick ];
            env.original =
              (fetchurl {
                url = "https://git.theless.one/marumarukyun/Theless.one-branding/raw/commit/5f39d64a4070648449fad4c385b9532939cd36e6/svg/thelessone-filled-rainbow.svg";
                hash = "sha256-4QUo+nY8JOP5UGR9h/oQBCQH0AH5FO6a77FJZ+tyPlw=";
              }).outPath;
          }
          ''
            mkdir -p $out
            magick \
              -background none \
              "$original" \
              -trim \
              -resize 64x64 \
              -gravity center \
              -extent 64x64 \
              $out/icon.png
          ''
      ) { };
    };

  overlays.thelessone-minecraft-logomark =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages)
        thelessone-minecraft-logomark
        ;
    };
}
