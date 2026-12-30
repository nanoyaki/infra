{ self, config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.suwayomi ];
  };

  modules.nixos.suwayomi =
    {
      lib,
      config,
      pkgs,
      ...
    }:

    let
      inherit (lib)
        mkOption
        mkEnableOption
        mkPackageOption
        types
        getExe
        ;

      inherit (lib.attrsets)
        filterAttrs
        nameValuePair
        mapAttrs'
        optionalAttrs
        ;

      inherit (builtins) attrNames;

      cfg = config.services.suwayomi;

      format = pkgs.formats.hocon { };

      dirCfg.d = {
        user = "suwayomi";
        group = "suwayomi";
        mode = "770";
      };

      mkInstance = port: {
        enable = true;

        settings.server = {
          inherit port;
          extensionStores = map (repo: "https://raw.githubusercontent.com/${repo}/repo/index.min.json") [
            "keiyoushi/extensions"
            "yuzono/manga-repo"
            "Kareadita/tach-extension"
            "Suwayomi/tachiyomi-extension"
          ];
        }
        // optionalAttrs config.services.flaresolverr.enable {
          flareSolverrEnabled = true;
          flareSolverrUrl = "http://localhost:${toString config.services.flaresolverr.port}";
          flareSolverrSessionName = "suwayomi-${toString port}";
        };
      };
    in

    {
      options.services.suwayomi = {
        enable = mkEnableOption "multiple suwayomi instances" // {
          default = true;
        };

        package = mkPackageOption pkgs "suwayomi-server" { };

        dataDir = mkOption {
          type = types.path;
          default = "/var/lib/suwayomi";
          example = "/srv/suwayomi";
        };

        instances = mkOption {
          type = types.attrsOf (
            types.submodule (
              { name, ... }:

              {
                options = {
                  # Basepath /var/lib/suwayomi/<instanceName>/
                  enable = mkEnableOption "this instance of suwayomi";

                  user = mkOption {
                    type = types.str;
                    default = "suwayomi-${name}";
                    defaultText = "suwayomi-\${name}";
                    description = "The user to use for the service.";
                  };

                  group = mkOption {
                    type = types.str;
                    default = "suwayomi-${name}";
                    defaultText = "suwayomi-\${name}";
                    description = "The group to use for the service.";
                  };

                  openFirewall = mkOption {
                    type = types.bool;
                    default = false;
                    description = ''
                      Whether to open the firewall for the port in
                      {option}`services.suwayomi.instances.<name>.settings.server.port`.
                    '';
                  };

                  settings = mkOption {
                    type = types.submodule (
                      { config, ... }:

                      {
                        freeformType = format.type;

                        options.server = {
                          ip = mkOption {
                            type = types.str;
                            default = "0.0.0.0";
                            example = "127.0.0.1";
                            description = ''
                              The IP address that Suwayomi will bind to.
                            '';
                          };

                          port = mkOption {
                            type = types.port;
                            default = 8080;
                            example = 4567;
                            description = ''
                              The port that Suwayomi will listen to.
                            '';
                          };

                          downloadAsCbz = mkOption {
                            type = types.bool;
                            default = false;
                            description = ''
                              Download chapters as `.cbz` files.
                            '';
                          };

                          extensionStores = mkOption {
                            type = types.listOf types.str;
                            default = [ ];
                            example = lib.literalExpression ''
                              [
                                "https://raw.githubusercontent.com/MY_ACCOUNT/MY_REPO/repo/index.min.json"
                              ];
                            '';
                            description = ''
                              URL of repositories from which the extensions can be installed.
                            '';
                          };

                          downloadsPath = mkOption {
                            type = types.path;
                            default = "${config.server.rootDir}/downloads";
                            defaultText = "\${cfg.instances.<name>.settings.rootDir}/downloads";
                            example = "/var/lib/suwayomi/instance/.cache/downloads";
                            description = ''
                              Downloads directory for suwayomi server.
                            '';
                          };

                          rootDir = mkOption {
                            type = types.path;
                            default = "/var/lib/suwayomi/${name}";
                            defaultText = "/var/lib/suwayomi/\${name}";
                            example = "/var/lib/suwayomi/main-instance";
                            description = ''
                              Data directory for suwayomi server.
                            '';
                          };

                          localSourcePath = mkOption {
                            type = types.path;
                            default = "${config.server.rootDir}/local";
                            defaultText = "\${cfg.instances.<name>.settings.rootDir}/local";
                            example = "/var/lib/suwayomi/instance/localManga";
                            description = ''
                              Local manga directory for suwayomi server.
                            '';
                          };

                          systemTrayEnabled = mkOption {
                            type = types.bool;
                            default = false;
                            readOnly = true;
                          };

                          initialOpenInBrowserEnabled = mkOption {
                            type = types.bool;
                            default = false;
                            readOnly = true;
                          };
                        };
                      }
                    );

                    default = { };

                    description = ''
                      Configuration to write to {file}`server.conf`.
                      See <https://github.com/Suwayomi/Suwayomi-Server/wiki/Configuring-Suwayomi-Server> for more information.
                    '';

                    example = lib.literalExpression ''
                      {
                        server.socksProxyEnabled = true;
                        server.socksProxyHost = "yourproxyhost.com";
                        server.socksProxyPort = 8080;
                      };
                    '';
                  };
                };
              }

            )
          );
          default = { };
        };
      };

      config = {
        nixpkgs.overlays = [
          self.overlays.suwayomi-server
          self.overlays.suwayomi-webui
        ];

        services.suwayomi = {
          package = pkgs.suwayomi-server;
          instances = {
            thomas = mkInstance 8026;
            hana = mkInstance 8027;
            mei = mkInstance 6967;
            mika = mkInstance 6727;
            rin = mkInstance 6728;
          };
        };

        networking.firewall.allowedTCPPorts = map (iName: cfg.instances.${iName}.settings.server.port) (
          attrNames (filterAttrs (_: iCfg: iCfg.openFirewall) cfg.instances)
        );

        users.groups.suwayomi = { };

        users.users.suwayomi = {
          group = "suwayomi";
          home = cfg.dataDir;
          description = "Suwayomi Daemon user";
          isSystemUser = true;
        };

        systemd.tmpfiles.settings = mapAttrs' (
          iName: iCfg:
          nameValuePair "10-suwayomi-${iName}" {
            ${iCfg.settings.server.rootDir} = dirCfg;
            "${iCfg.settings.server.rootDir}/.cache/suwayomi" = dirCfg;
            ${iCfg.settings.server.downloadsPath} = dirCfg;
            ${iCfg.settings.server.localSourcePath} = dirCfg;
          }
        ) cfg.instances;

        systemd.services = mapAttrs' (
          iName: iCfg:

          let
            inherit (iCfg.settings.server) rootDir;
            confPath = (format.generate "server.conf" iCfg.settings).outPath;
          in

          nameValuePair "suwayomi-${iName}" {
            description = "Suwayomi Server instance ${iName}";

            wantedBy = [ "multi-user.target" ];
            wants = [ "network-online.target" ];
            after = [ "network-online.target" ];

            environment.JAVA_TOOL_OPTIONS = "-Dsuwayomi.tachidesk.config.server.rootDir=${rootDir}";

            preStart = ''
              rm -rf "${rootDir}/webUI"
              ln -sf "${pkgs.suwayomi-webui}/share/suwayomi-webui" "${rootDir}/webUI"

              if [ -f "${rootDir}/server.conf" ]; then
                rm "${rootDir}/server.conf"
              fi
              install -m640 "${confPath}" "${rootDir}/server.conf"
            '';

            serviceConfig = {
              ExecStart = getExe cfg.package;
              Type = "simple";
              Restart = "on-failure";

              # Hardening
              User = "suwayomi";
              Group = "suwayomi";
              CapabilityBoundingSet = "";
              SystemCallFilter = [ "@system-service" ];

              ReadOnlyPaths = [
                confPath
                pkgs.suwayomi-webui.outPath
              ];
              ReadWritePaths = [ rootDir ];
              NoNewPrivileges = true;
              ProtectClock = true;
              RestrictNamespaces = true;
              RestrictSUIDSGID = true;
              LockPersonality = true;
              RestrictRealtime = true;
              RestrictAddressFamilies = [
                "AF_INET"
                "AF_INET6"
              ];
              # java..
              # MemoryDenyWriteExecute = true;
              ProtectHostname = true;

              ProtectSystem = "strict";
              PrivateTmp = true;
              ProtectHome = true;
              PrivateDevices = true;
              ProtectControlGroups = true;
              ProtectKernelTunables = true;
              ProtectKernelModules = true;
              ProtectKernelLogs = true;
              ProtectProc = "invisible";
            };
          }
        ) cfg.instances;
      };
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
      config = optionalAttrs (options ? services.suwayomi.enable) (
        mkIf config.services.suwayomi.enable {
          services.rustic.backups.suwayomi.paths = [ config.services.suwayomi.dataDir ];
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
        optionalAttrs ((options ? services.suwayomi.enable) && (options ? domains.theless-one.enable))
          (
            mkIf (config.services.suwayomi.enable && config.domains.theless-one.enable) {
              security.acme.certs."theless.one".extraDomainNames = [ "*.manga.theless.one" ];

              services.caddy.virtualHosts = {
                "mei-manga.theless.one".useACMEHost = "theless.one";
                "manga.theless.one".useACMEHost = "theless.one";
                "mei.manga.theless.one".useACMEHost = "theless.one";
                "thomas.manga.theless.one".useACMEHost = "theless.one";
                "hana.manga.theless.one".useACMEHost = "theless.one";
                "mika.manga.theless.one".useACMEHost = "theless.one";
                "rin.manga.theless.one".useACMEHost = "theless.one";
              };
            }
          );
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
      config =
        optionalAttrs ((options ? services.suwayomi.enable) && (options ? domains.theless-one.enable))
          (
            mkIf
              (
                config.services.suwayomi.enable
                && config.domains.theless-one.enable
                && config.services.tailscale.enable
              )
              (
                let
                  ins = config.services.suwayomi.instances;
                in
                {
                  services.caddy.virtualHosts."mei-manga.theless.one".extraConfig = ''
                    import tailnet

                    redir https://mei.manga.theless.one{uri} permanent
                  '';

                  services.caddy.virtualHosts."mei.manga.theless.one".extraConfig = ''
                    import tailnet

                    reverse_proxy 127.0.0.1:${toString ins.mei.settings.server.port}

                    import default_error_handler
                  '';

                  services.caddy.virtualHosts."manga.theless.one".extraConfig = ''
                    import tailnet

                    redir https://thomas.manga.theless.one{uri} permanent
                  '';

                  services.caddy.virtualHosts."thomas.manga.theless.one".extraConfig = ''
                    import tailnet

                    reverse_proxy 127.0.0.1:${toString ins.thomas.settings.server.port}

                    import default_error_handler
                  '';

                  services.caddy.virtualHosts."hana.manga.theless.one".extraConfig = ''
                    import tailnet

                    reverse_proxy 127.0.0.1:${toString ins.hana.settings.server.port}

                    import default_error_handler
                  '';

                  services.caddy.virtualHosts."mika.manga.theless.one".extraConfig = ''
                    import tailnet

                    reverse_proxy 127.0.0.1:${toString ins.mika.settings.server.port}

                    import default_error_handler
                  '';

                  services.caddy.virtualHosts."rin.manga.theless.one".extraConfig = ''
                    import tailnet

                    reverse_proxy 127.0.0.1:${toString ins.rin.settings.server.port}

                    import default_error_handler
                  '';
                }
              )
          );
    };
  configurations.dns."theless.one" = {
    domains."theless.one".cname = {
      "mei-manga".value = "tailnet";
      "mei.manga".value = "tailnet";
      "manga".value = "tailnet";
      "thomas.manga".value = "tailnet";
      "hana.manga".value = "tailnet";
      "mika.manga".value = "tailnet";
      "rin.manga".value = "tailnet";
    };
  };

  perSystem =
    { pkgs, config, ... }:

    {
      packages.suwayomi-server = pkgs.callPackage (
        {
          lib,
          stdenvNoCC,
          fetchFromGitHub,
          zip,
          makeWrapper,
          gradle_9,
          copyDesktopItems,
          glib,
          libappindicator,
          jdk25,
          suwayomi-webui,
          nixosTests,
          electron,
          makeDesktopItem,

          asApplication ? false,
        }:

        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "suwayomi-server";
          version = "2.4.2540";

          strictDeps = true;

          src = fetchFromGitHub {
            owner = "Suwayomi";
            repo = "Suwayomi-Server";
            rev = "5e35b798c08547df74faa56e717eb557100d3595";
            hash = "sha256-InrJKREM48zWJOxyq4yGan1umiAiFZZs/Bxs9FIlV6U=";
          };

          patches = [
            ./disable-download.patch
          ];

          postPatch = ''
            WEBVIEW_VERSION=$(
              grep -oP 'webviewJbrRelease = "\K[\w\-\.\d]+' \
              buildSrc/src/main/kotlin/Constants.kt
            )

            echo 'const val MainClass = "suwayomi.tachidesk.MainKt"
            val getTachideskVersion = { "v${finalAttrs.version}" }
            val webUIRevisionTag = "r${suwayomi-webui.revision}"
            val getTachideskRevision = { "r${lib.versions.patch finalAttrs.version}" }
            ' > buildSrc/src/main/kotlin/Constants.kt

            echo "val webviewJbrRelease = \"$WEBVIEW_VERSION\"" >> buildSrc/src/main/kotlin/Constants.kt

            substituteInPlace server/src/main/kotlin/suwayomi/tachidesk/server/util/WebInterfaceManager.kt \
              --replace-fail "currentVersionMD5Sum == localMD5Sum" "true"

            cp -r ${suwayomi-webui}/share/suwayomi-webui webui
            chmod -R u+xw webui
            (cd webui && zip -9 -r ../server/src/main/resources/WebUI.zip .)
            rm -rf webui
          '';

          nativeBuildInputs = [
            zip
            makeWrapper
            gradle_9
          ]
          ++ lib.optional asApplication copyDesktopItems;

          mitmCache = gradle_9.fetchDeps {
            pkg = finalAttrs;
            data = ./deps.json;
            useBwrap = false;
          };

          gradleFlags = [
            "-Dorg.gradle.java.home=${jdk25}"
            "-Dorg.gradle.jvmargs=-Xmx2G"
          ];

          gradleBuildTask = "shadowJar";

          installPhase = ''
            runHook preInstall

            mkdir -p $out/{bin,share/suwayomi-server,share/icons/hicolor/128x128/apps}
            cp server/build/Suwayomi-Server-v${finalAttrs.version}.jar $out/share/suwayomi-server

            # Use nixpkgs suwayomi-webui and disable auto download and update
            makeWrapper ${lib.getExe jdk25} $out/bin/tachidesk-server \
              --add-flags "-Dsuwayomi.tachidesk.config.server.webUIFlavor=WebUI" \
              --add-flags "-Dsuwayomi.tachidesk.config.server.webUIChannel=BUNDLED" \
              --add-flags "-Dsuwayomi.tachidesk.config.server.webUIUpdateCheckInterval=0" \
          ''
          + lib.optionalString asApplication ''
            --prefix LD_LIBRARY_PATH : "${
              lib.makeLibraryPath [
                libappindicator
                glib
              ]
            }" \
            --add-flags "-Dsuwayomi.tachidesk.config.server.webUIInterface=electron" \
            --add-flags '-Dsuwayomi.tachidesk.config.server.electronPath="${lib.getExe electron}"' \
          ''
          + lib.optionalString (!asApplication) ''
            --add-flags "-Dsuwayomi.tachidesk.config.server.initialOpenInBrowserEnabled=false" \
            --add-flags "-Dsuwayomi.tachidesk.config.server.systemTrayEnabled=false" \
          ''
          + ''
              --add-flags "-jar $out/share/suwayomi-server/Suwayomi-Server-v${finalAttrs.version}.jar"

            install -m644 server/src/main/resources/icon/faviconlogo-128.png \
              $out/share/icons/hicolor/128x128/apps/suwayomi-server.png

            runHook postInstall
          '';

          desktopItems = lib.optional asApplication (
            makeDesktopItem (
              with finalAttrs;

              {
                name = "suwayomi-server";
                desktopName = "Suwayomi Server";
                comment = "Free and open source manga reader";
                exec = meta.mainProgram;
                terminal = false;
                icon = "suwayomi-server";
                startupWMClass = "suwayomi-server";
                categories = [ "Utility" ];
              }
            )
          );

          passthru = {
            tests = {
              suwayomi-server-with-auth = nixosTests.suwayomi-server.with-auth;
              suwayomi-server-without-auth = nixosTests.suwayomi-server.without-auth;
            };
          };

          meta = {
            description = "Free and open source manga reader server that runs extensions built for Mihon (Tachiyomi)";
            longDescription = ''
              Suwayomi is an independent Mihon (Tachiyomi) compatible software and is not a Fork of Mihon (Tachiyomi).

              Suwayomi-Server is as multi-platform as you can get.
              Any platform that runs java and/or has a modern browser can run it.
              This includes Windows, Linux, macOS, chrome OS, etc.
            '';
            homepage = "https://github.com/Suwayomi/Suwayomi-Server";
            downloadPage = "https://github.com/Suwayomi/Suwayomi-Server/releases";
            changelog = "https://github.com/Suwayomi/Suwayomi-Server/releases/tag/v${finalAttrs.version}";
            license = lib.licenses.mpl20;
            inherit (jdk25.meta) platforms;
            sourceProvenance = with lib.sourceTypes; [
              fromSource
              binaryBytecode
            ];
            maintainers = with lib.maintainers; [
              nanoyaki
              ratcornu
            ];
            mainProgram = "tachidesk-server";
          };
        })
      ) { inherit (config.packages) suwayomi-webui; };

      packages.suwayomi-webui = pkgs.callPackage (
        {
          lib,
          stdenvNoCC,
          fetchFromGitHub,
          fetchPnpmDeps,
          pnpm_11,
          pnpmConfigHook,
          pnpmBuildHook,
          nodejs_24,
          husky,
          tsx,
        }:

        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "suwayomi-webui";
          version = "20261202.01";
          revision = "3607";

          __structuredAttrs = true;
          strictDeps = true;

          src = fetchFromGitHub {
            owner = "Suwayomi";
            repo = "Suwayomi-WebUI";
            rev = "fa1a4900ee71769a866123b2a15a0dfc97ce8ba7";
            sha256 = "sha256-B85kFK19UkJ9ARmFSlILsXf1ODMQ79h8sypcebv7pGk=";
          };

          pnpmDeps = fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            pnpm = pnpm_11;
            fetcherVersion = 4;
            hash = "sha256-tgnenUbpHrStcO0YC1TS/xdLVTCxvzh59Mbg9tuUGuQ=";
          };

          nativeBuildInputs = [
            pnpmConfigHook
            pnpmBuildHook
            pnpm_11

            nodejs_24
            husky
            tsx
          ];

          postPatch = ''
            substituteInPlace package.json \
              --replace-fail "project" "suwayomi-webui"
          '';

          postBuild = ''
            touch -d "1970-01-01 00:00:00" build/revision
          '';

          installPhase = ''
            runHook preInstall

            mkdir -p $out/share
            cp -a build $out/share/suwayomi-webui

            runHook postInstall
          '';

          meta = {
            description = "The client for Suwayomi-Server";
            homepage = "https://github.com/Suwayomi/Suwayomi-WebUI";
            downloadPage = "https://github.com/Suwayomi/Suwayomi-WebUI/releases/";
            changelog = "https://github.com/Suwayomi/Suwayomi-WebUI/releases/tag/v${finalAttrs.version}";
            license = lib.licenses.mpl20;
            inherit (nodejs_24.meta) platforms;
            maintainers = with lib.maintainers; [ nanoyaki ];
          };
        })
      ) { };
    };

  overlays.suwayomi-webui =
    _final: prev:
    { config, ... }:

    {
      suwayomi-webui =
        let
          overlayVersion = config.packages.suwayomi-webui.version;
          upstreamVersion = prev.suwayomi-webui.version or "0.0.0";
        in

        if prev.lib.versionAtLeast upstreamVersion overlayVersion then
          builtins.warn (
            "Not using the defined overlay for package 'suwayomi-webui' since "
            + "it's version (${overlayVersion}) is either older or the same as "
            + "the upstream version (${upstreamVersion})"
          ) prev.suwayomi-webui
        else
          config.packages.suwayomi-webui;
    };

  overlays.suwayomi-server =
    _final: prev:
    { config, ... }:

    {
      suwayomi-server =
        let
          overlayVersion = config.packages.suwayomi-server.version;
          upstreamVersion = prev.suwayomi-server.version or "0.0.0";
        in

        if prev.lib.versionAtLeast upstreamVersion overlayVersion then
          builtins.warn (
            "Not using the defined overlay for package 'suwayomi-server' since "
            + "it's version (${overlayVersion}) is either older or the same as "
            + "the upstream version (${upstreamVersion})"
          ) prev.suwayomi-server
        else
          config.packages.suwayomi-server;
    };
}
