{ config, ... }:

{
  modules.nixos.matrix = {
    imports = [ config.modules.nixos.knot-resolver ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.knot-resolver ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.knot-resolver ];
  };

  modules.nixos.knot-resolver =
    { lib, ... }:

    {
      services.resolved.enable = lib.mkForce false;

      services.knot-resolver = {
        enable = true;

        settings = {
          workers = 4;

          cache = {
            storage = "/var/cache/knot-resolver";
            size-max = "12G";
            prefetch.expiring = true;
          };

          views = [
            {
              subnets = [
                "0.0.0.0/0"
                "::/0"
              ];
              answer = "refused";
            }
            {
              subnets = [
                "127.0.0.0/24"
                "::1/128"
              ];
              answer = "allow";
            }
          ];
        };
      };
    };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.knot-resolver.enable {
        systemd.services.knot-resolver.serviceConfig = {
          LockPersonality = true;
          NoNewPrivileges = true;
          PrivateDevices = true;
          PrivateMounts = true;
          PrivateTmp = true;
          ProcSubset = "pid";
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          ProtectSystem = "strict";
          RemoveIPC = true;
          RestrictAddressFamilies = "AF_UNIX AF_INET AF_INET6";
          RestrictNamespaces = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "~@resources"
          ];
        };
      };
    };
}
