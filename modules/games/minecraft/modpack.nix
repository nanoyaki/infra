{
  lib,
  config,
  moduleLocation,
  ...
}:

let
  inherit (lib)
    mkOption
    types
    mapAttrs
    evalModules
    ;

  flakeCfg = config;
in

{
  options.configurations.modpack = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    default = { };
    apply = mapAttrs (
      _: module:

      evalModules {
        class = "modpack";
        modules = [
          config.modules.modpack.base
          module
        ];
      }
    );
  };

  options.modules.modpack = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    default = { };
    apply = mapAttrs (
      name: module: {
        _class = "modpack";
        _file = "${toString moduleLocation}#modules.modpack.${name}";
        imports = [ module ];
      }
    );
  };

  config = {
    modules.modpack.base = {
      options = {
        version = mkOption {
          type = types.str;
          description = ''
            The minecraft version this modpack is built on.
          '';
        };

        loader = mkOption {
          type = types.enum [
            "fabric"
            "neoforge"
          ];
          description = ''
            The mod loader this modpack is built on.
          '';
        };

        mods = mkOption {
          type = types.attrsOf (
            types.submodule (
              { name, ... }:

              {
                options.id = mkOption {
                  type = types.str;
                  default = name;
                };

                options.version = mkOption {
                  type = types.str;
                };
              }
            )
          );
          default = { };
        };

        datapacks = mkOption {
          type = types.attrsOf (
            types.submodule (
              { name, ... }:

              {
                options.id = mkOption {
                  type = types.str;
                  default = name;
                };

                options.version = mkOption {
                  type = types.str;
                };
              }
            )
          );
          default = { };
        };
      };
    };

    flake.modpackConfigurations = config.configurations.modpack;

    perSystem =
      {
        lib,
        pkgs,
        config,
        ...
      }:

      let
        inherit (lib)
          mapAttrs'
          nameValuePair
          replaceString
          removeSuffix
          importJSON
          readDir
          mapAttrsRecursiveCond
          collect
          foldl'
          setAttrByPath
          recursiveUpdate
          attrValues
          mapAttrsToList
          escapeShellArgs
          getExe
          concatLines
          replaceStrings
          getAttrFromPath
          ;

        # { <project> = <source.json>; ... }
        sources = mapAttrs' (
          file: _:
          nameValuePair (replaceString "." "_" (removeSuffix ".json" file)) (
            importJSON (./_sources + "/${file}")
          )
        ) (readDir ./_sources);

        # { <project> = <source.json>; ... }
        # -> {
        #   path = [ project loader gameVersion version ];
        #   args = { url = ...; sha512 = ...; ... };
        # };
        leavesOf =
          sources:

          collect (node: node ? path) (
            mapAttrsRecursiveCond (node: !(node ? url)) (path: args: { inherit path args; }) sources
          );

        # 1.21.1 -> v1_21_1
        mkVersion =
          version:

          replaceStrings [ "." "-" "+" ] [ "_" "_" "_" ] (
            if (builtins.match "^[a-zA-Z].*" version) == null then "v${version}" else version
          );

        sanitizeName = replaceString "." "_";

        # {
        #   path = [ project loader gameVersion version ];
        #   args = { url = ...; sha512 = ...; ... };
        # } -> {
        #   <gameVersion>.<loader>.<project>.<version> = <args>
        # }
        toTree =
          { path, args }:
          let
            at = builtins.elemAt path;
          in
          setAttrByPath [ (mkVersion (at 2)) (at 1) (at 0) (mkVersion (at 3)) ] (pkgs.fetchurl args);

        toMetadata =
          name: modpack:

          let
            pack = modpack.config;

            collectProjects =
              type: projects:

              map (
                mod:

                getAttrFromPath [
                  (mkVersion pack.version)
                  type
                  (sanitizeName mod.id)
                  (mkVersion mod.version)
                ] config.legacyPackages.modrinth
              ) (attrValues projects);

            modPackages = collectProjects pack.loader pack.mods;
            datapackPackages = collectProjects "datapack" pack.datapacks;

            mkJobs =
              loader: mcVersion:

              mapAttrsToList (
                name: project: {
                  inherit (project) id version;
                  inherit loader mcVersion;
                }
              );

            jobs = mkJobs pack.loader pack.version pack.mods ++ mkJobs "datapack" pack.version pack.datapacks;

            toCommand =
              job:

              escapeShellArgs [
                (getExe config.legacyPackages.modrinth.fetch)
                job.id
                (builtins.toJSON [ job.loader ])
                (builtins.toJSON [ job.mcVersion ])
                job.version
              ];
          in

          {
            inherit modPackages datapackPackages;
            package = pkgs.linkFarm "${name}-mc${pack.version}-${pack.loader}" [
              {
                name = "mods";
                path = pkgs.linkFarmFromDrvs "${name}-mods-mc${pack.version}-${pack.loader}" modPackages;
              }
              {
                name = "datapacks";
                path = pkgs.linkFarmFromDrvs "${name}-datapacks-mc${pack.version}-${pack.loader}" datapackPackages;
              }
            ];

            fetch = pkgs.writeShellScriptBin "fetch-${name}.sh" ''
              if [ ! -d "_sources" ]; then
                echo "Please navigate into the directory containing the _sources directory."
                exit 1
              fi

              ${concatLines (map toCommand jobs)}
            '';
          };
      in

      {
        legacyPackages.modrinth = (foldl' recursiveUpdate { } (map toTree (leavesOf sources))) // {
          fetch = pkgs.writeShellApplication {
            name = "fetch";
            runtimeInputs = with pkgs; [
              curl
              jq
            ];
            text = ''
              AGENT="''${AGENT:-"nanoyaki/infra/main (contact@nanoyaki.space)"}"
              RATELIMIT_STATE="''${XDG_STATE_HOME:-$HOME/.local/state}/modrinth-ratelimit"
              [[ ! -d "$(dirname "$RATELIMIT_STATE")" ]] && mkdir -p "$(dirname "$RATELIMIT_STATE")"
              [[ ! -f "$RATELIMIT_STATE" ]] && date +%s > "$RATELIMIT_STATE"

              project="$1"
              loader="''${2:-}"
              mcVersion="''${3:-}"
              version="''${4:-}"
              verbose="''${verbose:-}"
              debug="''${debug:-"$verbose"}"

              [[ -z "$project" ]] && { echo "Project missing!"; exit 1; }

              log() {
                local message="$1"
                echo "[INFO] $message" 1>&2
              }

              debug() {
                local message="$1"
                if [[ -n "$debug" ]]; then echo -e "\e[0;33m[DEBUG] $message\e[0m" 1>&2; fi
              }

              verbose() {
                local message="$1"
                if [[ -n "$verbose" ]]; then echo -e "\e[0;33m[VERBOSE] $message\e[0m" 1>&2; fi
              }

              parse_header() {
                file="$1"
                header="$2"

                cat "$file" | grep -oP '(?<='"$header"': )[^ ]*'
              }

              send_request() {
                local curlArgs headers nextRequest now remaining resetsIn until response

                curlArgs=()
                [[ -n "$loader" ]] && curlArgs+=("--data-urlencode" "loaders=$loader")
                [[ -n "$mcVersion" ]] && curlArgs+=("--data-urlencode" "game_versions=$mcVersion")
                [[ -n "$verbose" ]] && curlArgs+=("-v")

                nextRequest="$(cat "$RATELIMIT_STATE" 2> /dev/null || date +%s)"
                now="$(date +%s)"
                (( nextRequest > now )) && sleep $(( nextRequest - now ))

                headers=$(mktemp)

                debug "Using the following curl arguments: ''${curlArgs[*]}"
                response="$(
                  curl -A "$AGENT" \
                    -G "https://api.modrinth.com/v2/project/$project/version" "''${curlArgs[@]}" \
                    -D "$headers" -s
                )"

                remaining="$(parse_header "$headers" "x-ratelimit-remaining")"
                resetsIn="$(parse_header "$headers" "x-ratelimit-reset")"
                if [[ "''${remaining:-0}" == "0" && -n "$resetsIn" ]]; then
                  until=$(( $(date +%s) + resetsIn ))
                  log "Rate limited until: $(date -d "@$until" +"%H:%M:%S")"
                  echo "$until" > "$RATELIMIT_STATE"
                fi

                rm "$headers"
                echo "$response"
              }

              existing="{}"
              [[ -f "_sources/$project.json" ]] && existing="$(cat "_sources/$project.json")"

              log "Requesting project $project at version $version..."
              response="$(
                send_request \
                | jq -r '
                    sort_by(.date_published)
                    | if $version != "latest"
                      then .[] | select(.version_number == $version)
                      else last
                      end
                  ' \
                  --arg version "$version"
              )"

              verbose "Parsed response: $response"
              existing="$(
                echo "$response" \
                | jq -r '
                    [
                      (if type == "array" then .[] else . end)
                      | .files[0] as $f
                      | .loaders[] as $l
                      | .game_versions[] as $gv
                      | {
                          loader: $l,
                          game_version: ($gv | gsub("\\."; "_")),
                          version: (.version_number | gsub("[\\-\\+\\.]"; "_")),
                          date_published: .date_published,
                          file: { name: ($f.filename | gsub(" "; "-")), url: $f.url, sha512: $f.hashes.sha512 }
                        }
                    ]
                    | sort_by(.loader, (.game_version | test("^\\d+\\_\\d+")), (.game_version | [scan("\\d+") | tonumber]), .date_published)
                    | reverse
                    | reduce .[] as $i ({};
                        .[$i.loader][$i.game_version].latest //= $i.file
                        | if $version == "latest" then . else .[$i.loader][$i.game_version][$i.version] = $i.file end
                      )
                    | . * $existing
                  ' \
                  --argjson existing "$existing" \
                  --arg version "$version"
              )"

              [[ -n "$existing" ]] && echo "$existing" > "_sources/$project.json"
              verbose "Result: $existing"
            '';

            meta.mainProgram = "fetch";
          };
        };

        legacyPackages.modpacks = mapAttrs toMetadata flakeCfg.configurations.modpack;
      };

    overlays.modpacks =
      _final: _prev:
      { config, ... }:

      {
        inherit (config.legacyPackages) modpacks modrinth;
      };
  };
}
