{
  perSystem =
    { pkgs, ... }:

    {
      legacyPackages.mkGamerules = pkgs.callPackage (
        {
          lib,
          linkFarm,
          writeText,
          formats,
        }:

        {
          gamerules,
          version,
        }:

        let
          inherit (lib)
            isBool
            boolToString
            concatLines
            mapAttrsToList
            hasInfix
            versionAtLeast
            reverseList
            attrNames
            findFirst
            assertMsg
            ;

          json = formats.json { };

          meta = import ./_meta.nix;
          packVersion = findFirst (metaVersion: versionAtLeast version metaVersion) null (
            reverseList (attrNames meta)
          );

          serialize = v: if isBool v then boolToString v else toString v;
          qualify =
            name:

            if versionAtLeast version "1.21.11" && !(hasInfix ":" name) then "minecraft:${name}" else name;
        in

        linkFarm "declarative-gamerules" {
          "pack.mcmeta" = json.generate "pack.mcmeta" {
            pack = {
              description = "Gamerules set using Nix";
            }
            // (
              assert assertMsg (packVersion != null) "This version of minecraft does not support datapacks!";
              meta.${packVersion}
            );
          };

          "data/minecraft/tags/function/load.json" = json.generate "load.json" {
            values = [ "gamerules:setup" ];
          };

          "data/gamerules/function/setup.mcfunction" = writeText "setup.mcfunction" (
            concatLines (mapAttrsToList (name: value: "gamerule ${qualify name} ${serialize value}") gamerules)
          );
        }
      ) { };
    };

  overlays.mkGamerules =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.legacyPackages) mkGamerules;
    };
}
