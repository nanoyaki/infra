{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.rustic ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.rustic ];

    services.rustic.basePath = "/mnt/raid/backup.d";
  };

  modules.nixos.rustic =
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
        mapAttrs
        mapAttrs'
        nameValuePair
        optionalAttrs
        ;

      cfg = config.services.rustic;
      format = pkgs.formats.toml { };

      mkBackupConfig =
        name: backup:

        (removeAttrs backup [
          "snapshot"
          "paths"
          "exclude"
          "timerConfig"
          "command"
        ])
        // {
          global = {
            check-index = true;
          }
          // (backup.global or { });

          repository = {
            repository = "${cfg.basePath}/${name}";
            password-file = cfg.passwordFile;
            no-cache = true; # unnecessary for local repos
          }
          // (backup.repository or { });

          backup.snapshots = [
            (
              (backup.snapshot or { })
              // (optionalAttrs (backup.paths != [ ]) {
                sources = backup.paths;
                globs = map (path: "!${path}") backup.exclude;
              })
              // (optionalAttrs (backup.command != "") {
                inherit name;
                sources = [ "-" ];
                stdin-command = backup.command;
                as-path = name;
              })
            )
          ];

          forget = {
            keep-within-daily = "7 days";
            keep-weekly = 4;
            keep-monthly = 3;
            keep-yearly = 1;
          }
          // (backup.forget or { });
        };

      mkBackupTimer =
        name: backup:

        nameValuePair "rustic-backup-${name}" {
          inherit (backup) timerConfig;
          wantedBy = [ "timers.target" ];
        };

      mkBackupService =
        name: _:

        let
          profileName = "rustic-backup-${name}";
          exec = lib.getExe pkgs.rustic;
        in

        nameValuePair profileName {
          preStart = ''
            if [[ ! -d ${configs.${name}.repository.repository} ]]; then
              ${exec} init -P ${profileName} --log-level info
            fi
          '';

          unitConfig.RequiresMountsFor = cfg.basePath;
          serviceConfig = {
            ExecStart = "${exec} backup -P ${profileName} --log-level info";
            ExecStopPost = "${exec} forget -P ${profileName} --prune --log-level info && ${exec} check -P ${profileName} --log-level info";
            Type = "oneshot";
            Restart = "no";

            WorkingDirectory = configDir;
            StateDirectory = "rustic";

            PrivateUsers = false;
            CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];

            DeviceAllow = [ "" ];
            LockPersonality = true;
            PrivateDevices = true;
            PrivateTmp = true;
            ProtectClock = true;
            ProtectControlGroups = true;
            ProtectHome = true;
            ProtectHostname = true;
            ProtectKernelLogs = true;
            ProtectKernelModules = true;
            ProtectKernelTunables = true;
            ProtectProc = "invisible";
            RestrictNamespaces = true;
            RestrictRealtime = true;
            RestrictSUIDSGID = true;
            SystemCallArchitectures = "native";
            UMask = "0077";
          };
        };

      configs = mapAttrs mkBackupConfig cfg.backups;
      configFiles = mapAttrs (
        name: _: format.generate "rustic-backup-${name}.toml" configs.${name}
      ) cfg.backups;
      configDir = pkgs.linkFarmFromDrvs "rustic-config.d" (builtins.attrValues configFiles);
    in

    {
      options.services.rustic = {
        passwordFile = mkOption {
          type = types.path;
        };

        basePath = mkOption {
          type = types.path;
          default = "/var/backup";
        };

        backups = mkOption {
          type = types.attrsOf (
            types.submodule {
              freeformType = format.type;

              options = {
                paths = mkOption {
                  type = types.listOf types.path;
                  default = [ ];
                };

                exclude = mkOption {
                  type = types.listOf types.path;
                  default = [ ];
                };

                command = mkOption {
                  type = types.str;
                  default = "";
                };

                timerConfig = mkOption {
                  type = types.attrsOf types.anything;
                  default = {
                    OnCalendar = "daily";
                    Persistent = true;
                    RandomizedDelaySec = "30min";
                  };
                };
              };
            }
          );
          default = { };
        };
      };

      config = {
        assertions = [
          {
            assertion =
              cfg.backups != { }
              -> lib.all (
                backup:
                (backup.paths != [ ] && backup.command == "") || (backup.paths == [ ] && backup.command != "")
              ) (builtins.attrValues cfg.backups);
            message = ''
              At least one backup path or command must be specified in config.services.rustic.backups.<name>
            '';
          }
        ];

        environment.systemPackages = map (
          name:

          let
            wrapperName = "rustic-backup-${name}";
          in

          pkgs.symlinkJoin {
            pname = wrapperName;
            inherit (pkgs.rustic) version;
            paths = [ pkgs.rustic ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              makeWrapper $out/bin/rustic $out/bin/${wrapperName} \
                --add-flags '-P' \
                --add-flags '${wrapperName}' \
                --chdir "${configDir}"
            '';

            meta.mainProgram = wrapperName;
          }
        ) (builtins.attrNames cfg.backups);

        systemd.services = mapAttrs' mkBackupService cfg.backups;
        systemd.timers = mapAttrs' mkBackupTimer cfg.backups;
      };
    };

  modules.nixos.sops =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs;
    in

    {
      config = optionalAttrs (options ? services.rustic) {
        sops.secrets."rustic/password".sopsFile = ./secrets.yaml;
        services.rustic.passwordFile = config.sops.secrets."rustic/password".path;
      };
    };
}
