{
  lib,
  config,
  ...
}:

let
  inherit (lib) removePrefix mkIf mkMerge;
in

{
  modules.nixos.mail = {
    imports = [ config.modules.nixos.rustical ];
  };

  modules.nixos.rustical =
    { config, ... }:

    let
      bindPath = removePrefix "unix:" config.services.rustical.settings.http.bind;
    in

    {
      config = mkMerge [
        {
          services.rustical.enable = true;
          services.rustical.settings.frontend.enabled = false;
        }
        (mkIf config.services.caddy.enable {
          # Based on sodiboo's proprietary code of
          # which i stole a bunch https://github.com/sodiboo/system
          systemd.sockets.rustical-proxy = {
            wantedBy = [ "sockets.target" ];

            listenStreams = [ "@rustical" ];
            socketConfig = {
              SocketUser = "caddy";
              SocketGroup = "caddy";
              SocketMode = "0640";

              # if the upstream service is ready too early, its socket may not exist yet
              # and therefore the socket proxy startup is skipped.
              # but, that's a "cheap" fail; it shouldn't prevent triggering the socket proxy ever again.
              TriggerLimitBurst = 0;

              # additionally, let's not spam the logs: when inactive, poll once every 3 seconds.
              PollLimitBurst = 1;
              PollLimitIntervalSec = 3;
              # and after one is skipped, flush the rest.
              FlushPending = true;
            };
          };

          systemd.services.rustical-proxy = {
            requires = [
              "rustical.service"
              "rustical-proxy.socket"
            ];
            after = [
              "rustical.service"
              "rustical-proxy.socket"
            ];

            unitConfig = {
              ConditionPathExists = [ bindPath ];
              AssertPathIsDirectory = [ "!${bindPath}" ];
            };

            confinement = {
              enable = true;
              mode = "chroot-only";
            };

            serviceConfig = {
              # systemd-socket-proxyd is prone to exceeding the nofile soft limit.
              # increase it to the default hard limit.
              LimitNOFILE = 524288;

              Type = "notify";
              ExecStart = lib.concatStringsSep " " [
                "${config.systemd.package}/lib/systemd/systemd-socket-proxyd"
                "--connections-max"
                (toString 256)
                "--exit-idle-time"
                "infinity"
                "/upstream"
              ];

              ProtectSystem = "strict";
              ProtectHome = true;
              ProtectClock = true;
              ProtectHostname = true;
              ProtectKernelLogs = true;
              ProtectKernelModules = true;
              ProtectKernelTunables = true;
              ProtectControlGroups = true;
              PrivateTmp = true;
              PrivateMounts = true;
              PrivateDevices = true;
              RestrictRealtime = true;
              RestrictNamespaces = true;
              RestrictSUIDSGID = true;
              LockPersonality = true;
              MemoryDenyWriteExecute = true;

              ProcSubset = "pid";
              ProtectProc = "invisible";

              NoNewPrivileges = true;

              SystemCallArchitectures = "native";
              SystemCallFilter = [
                "@system-service"
                "~@privileged @resources"
                "~@chown @setuid @keyring"
                "~select pselect6 pselect6_time64 _newselect"
              ];

              UMask = "0777";
              DynamicUser = true;

              RestrictAddressFamilies = "AF_UNIX";

              # systemd recommends *not* using `BindPaths` in a `DynamicUser`.
              # in particular, you can potentially leak the dynamic uid through this.
              # however, systemd-socket-proxyd never creates or chmods anything, so it's a non-issue.
              # and, it also doesn't proxy ancillary data (fds), so nothing can leak through that either.
              BindPaths = [ "${bindPath}:/upstream" ];

              # in an fs socket (but not an abstract socket),
              # we can always isolate the networking namespace
              PrivateNetwork = true;

              # Bypass file perms
              AmbientCapabilities = [ "CAP_DAC_OVERRIDE" ];
              CapabilityBoundingSet = [ "CAP_DAC_OVERRIDE" ];
            };
          };
        })
        (mkIf ((config.domains.nanoyaki-space.enable or false) && config.services.caddy.enable) {
          services.caddy.virtualHosts."dav.nanoyaki.space" = {
            useACMEHost = "nanoyaki.space";
            extraConfig = ''
              reverse_proxy unix/@rustical
            '';
          };
        })
        (mkIf ((config.domains.nanoyaki-space.enable or false) && config.services.roundcube.enable) {
          services.caddy.virtualHosts."mail.nanoyaki.space".extraConfig = ''
            @dav path /.well-known/caldav /.well-known/carddav
            redir @dav https://dav.nanoyaki.space 301
          '';
        })
      ];
    };

  configurations.dns."nanoyaki.space" = {
    domains."nanoyaki.space" = {
      cname.dav.value = "mail";

      srv = [
        {
          service = "caldavs";
          protocol = "tcp";
          port = 443;
          target = "dav.nanoyaki.space.";
        }
        {
          service = "carddavs";
          protocol = "tcp";
          port = 443;
          target = "dav.nanoyaki.space.";
        }
      ];

      txt = [
        {
          subdomain = "_caldavs._tcp";
          value = "path=/";
          ttl = 86400;
        }
        {
          subdomain = "_carddavs._tcp";
          value = "path=/";
          ttl = 86400;
        }
      ];
    };
  };
}
