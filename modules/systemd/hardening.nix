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
        (mkIf config.nix.daemon.enable {
          nix-daemon.serviceConfig = {
            NoNewPrivileges = true;
            ProtectControlGroups = true;
            ProtectKernelModules = true;
            PrivateMounts = true;
            PrivateTmp = true;
            PrivateDevices = true;
            RestrictSUIDSGID = true;
            RestrictRealtime = true;
            RestrictNamespaces = [ "~cgroup" ];
            RestrictAddressFamilies = [
              "AF_UNIX"
              "AF_NETLINK"
              "AF_INET6"
              "AF_INET"
            ];
            CapabilityBoundingSet = [
              "~CAP_SYS_CHROOT"
              "~CAP_BPF"
              "~CAP_AUDIT_WRITE"
              "~CAP_AUDIT_CONTROL"
              "~CAP_AUDIT_READ"
              "~CAP_SYS_PTRACE"
              "~CAP_SYS_NICE"
              "~CAP_SYS_RESOURCE"
              "~CAP_SYS_RAWIO"
              "~CAP_SYS_TIME"
              "~CAP_SYS_PACCT"
              "~CAP_LINUX_IMMUTABLE"
              "~CAP_IPC_LOCK"
              "~CAP_WAKE_ALARM"
              "~CAP_SYS_TTY_CONFIG"
              "~CAP_SYS_BOOT"
              "~CAP_LEASE"
              "~CAP_BLOCK_SUSPEND"
              "~CAP_MAC_ADMIN"
              "~CAP_MAC_OVERRIDE"
            ];
            SystemCallArchitectures = "native";
            SystemCallFilter = [
              "~@resources"
              "~@module"
              "~@obsolete"
              "~@debug"
              "~@reboot"
              "~@swap"
              "~@cpu-emulation"
              "~@clock"
              "~@raw-io"
            ];
            LockPersonality = true;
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
