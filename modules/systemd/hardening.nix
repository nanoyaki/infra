{ config, ... }:

{
  modules.nixos.server = {
    imports = [ config.modules.nixos.hardening ];
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkMerge mkIf;
    in

    {
      systemd.services = mkMerge [
        (mkIf config.services.dbus.enable {
          dbus-broker.serviceConfig = {
            NoNewPrivileges = true;
            ProtectSystem = "strict";
            ProtectControlGroups = true;
            ProtectHome = true;
            ProtectHostname = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            PrivateMounts = true;
            PrivateDevices = true;
            PrivateTmp = true;
            RestrictSUIDSGID = true;
            RestrictRealtime = true;
            RestrictAddressFamilies = [
              "AF_UNIX"
            ];
            RestrictNamespaces = true;
            SystemCallArchitectures = "native";
            SystemCallFilter = [
              "~@obsolete"
              "~@resources"
              "~@debug"
              "~@mount"
              "~@reboot"
              "~@swap"
              "~@cpu-emulation"
            ];
            LockPersonality = true;
            IPAddressDeny = [
              "0.0.0.0/0"
              "::/0"
            ];
            MemoryDenyWriteExecute = true;
            DevicePolicy = "closed";
            UMask = 0077;
          };
        })
        (mkIf config.nix.optimise.automatic {
          nix-optimise.serviceConfig = {
            ProtectSystem = "strict";
            ProtectHome = true;
            PrivateTmp = true;
            PrivateDevices = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroup = true;
            ProtectClock = true;
            ProtectHostname = true;
            NoNewPrivileges = true;
            RestrictSUIDSGID = true;
            RestrictRealtime = true;
            LockPersonality = true;
            PrivateIPC = true;
            ProtectProc = "invisible";
            SystemCallArchitectures = "native";
            RestrictAddressFamilies = [ "AF_UNIX" ];
          };
        })
        (mkIf config.services.nscd.enable {
          nscd.serviceConfig = {
            ProtectClock = true;
            ProtectHostname = true;
            ProtectKernelTunables = true;
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            ProtectProc = "invisible";
            RestrictNamespaces = true;
            RestrictRealtime = true;
            MemoryDenyWriteExecute = true;
            LockPersonality = true;
            SystemCallFilter = [
              "~@mount"
              "~@swap"
              "~@clock"
              "~@obsolete"
              "~@cpu-emulation"
            ];
            SystemCallArchitectures = "native";
            CapabilityBoundingSet = [
              "~CAP_CHOWN"
              "~CAP_FSETID"
              "~CAP_SETFCAP"
            ];
          };
        })
      ];
    };
}
