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
          # See https://minecraft.wiki/w/Game_rule#:~:text=All%20game%20rules%20have%20now%20been%20moved%20into%20a%20registry%2E
          namespaced ? true,
        }:

        let
          inherit (lib)
            isBool
            boolToString
            concatLines
            mapAttrsToList
            hasInfix
            ;

          json = formats.json { };
          serialize = v: if isBool v then boolToString v else toString v;
          qualify = name: if namespaced && !(hasInfix ":" name) then "minecraft:${name}" else name;
        in

        linkFarm "declarative-gamerules" {
          "pack.mcmeta" = json.generate "pack.mcmeta" {
            pack = {
              description = "Gamerules set using Nix";
              min_format = [
                88
                0
              ];
              max_format = [
                88
                0
              ];
            };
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
