{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [
      config.modules.nixos.tailscale
      config.modules.nixos.exit-node
    ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.tailscale ];
  };

  modules.nixos.tailscale = {
    services.tailscale = {
      enable = true;
      useRoutingFeatures = "server";
      extraUpFlags = [
        "--login-server=https://headscale.nanoyaki.space"
        "--force-reauth"
        "--accept-dns=true"
        "--advertise-exit-node"
      ];
    };
  };

  modules.nixos.hardening =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.tailscale.enable {
        systemd.services.tailscaled.serviceConfig = {
          AmbientCapabilities = "CAP_NET_ADMIN";
          CapabilityBoundingSet = "CAP_NET_ADMIN";
          LockPersonality = true;
          MemoryDenyWriteExecute = true;
          NoNewPrivileges = true;
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectProc = "invisible";
          ProtectSystem = "strict";
          ProcSubset = "pid";
          PrivateIPC = true;
          PrivateTmp = true;
          RestrictAddressFamilies = "AF_INET AF_INET6 AF_NETLINK AF_UNIX";
          RestrictFileSystems = "@application @basic-api @common-block";
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
          SystemCallFilter = [
            "@system-service"
            "@sandbox"
            "~@chown"
            "~@cpu-emulation"
            "~@keyring"
          ];
          DevicePolicy = "closed"; # only allow /dev/{null,zero,full,random,urandom}
          DeviceAllow = "/dev/net/tun";
          RestrictNamespaces = true;
        };
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.tailscale.enable {
        services.caddy.extraConfig = ''
          (tailnet) {
            @public not remote_ip 100.64.0.0/24 fd7a:115c:a1e0::/48 10.0.0.0/24 fd1e:5501:7e00::/64 127.0.0.1/32 ::1/128

            handle @public {
              error 404
            }
          }
        '';
      };
    };

  modules.nixos.nix-secrets =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.tailscale.enable {
        security.nix-secrets.secrets."tailscale/${config.networking.hostName}" = { };
        services.tailscale.authKeyFile =
          config.security.nix-secrets.secrets."tailscale/${config.networking.hostName}".path;
      };
    };

  modules.nixos.exit-node =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkIf mkForce;
    in

    {
      config = mkIf config.services.tailscale.enable {
        services.tailscale.useRoutingFeatures = mkForce "both";

        systemd.services.tailscaled-autoconnect.postStart = ''
          ${pkgs.ethtool}/sbin/ethtool -K wan0 rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };
}
