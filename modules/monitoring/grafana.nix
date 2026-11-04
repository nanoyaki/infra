{ config, ... }:

{
  modules.nixos.monitoring-server = {
    imports = [ config.modules.nixos.grafana ];
  };

  modules.nixos.grafana =
    { lib, ... }:

    let
      inherit (lib) mkOption types;
    in

    {
      options.services.grafana.ntfyPasswordFile = mkOption {
        type = types.nullOr types.path;
        default = null;
      };

      config.services.grafana = {
        enable = true;
        provision.enable = true;
        settings.server = {
          http_addr = "127.0.0.1";
          http_port = 9098;
        };
      };
    };

  modules.nixos.prometheus =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.grafana.enable {
        services.grafana.provision.datasources.settings.datasources = [
          {
            name = "Prometheus";
            type = "prometheus";
            url = "http://127.0.0.1:${toString config.services.prometheus.port}";
            isDefault = true;
          }
        ];
      };
    };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.grafana.enable {
        services.grafana.settings.server.domain = "grafana.nanoyaki.space";
        services.grafana.settings.server.root_url = "https://grafana.nanoyaki.space/";
      };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.grafana.enable && (config.domains.nanoyaki-space.enable or false)) {
        services.caddy.virtualHosts."grafana.nanoyaki.space".extraConfig = ''
          import tailnet

          reverse_proxy 127.0.0.1:${toString config.services.grafana.settings.server.http_port}

          import default_error_handler
        '';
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
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? services.grafana.ntfyPasswordFile) (
        mkIf config.services.grafana.enable {
          sops.secrets."grafana/password" = {
            sopsFile = ./secrets.yaml;
            owner = "grafana";
          };
          sops.secrets."grafana/secret" = {
            sopsFile = ./secrets.yaml;
            owner = "grafana";
          };
          sops.secrets."grafana/ntfy" = {
            sopsFile = ./secrets.yaml;
            owner = "grafana";
          };

          services.grafana.settings.security = {
            admin_password = "$__file{${config.sops.secrets."grafana/password".path}}";
            secret_key = "$__file{${config.sops.secrets."grafana/secret".path}}";
          };

          services.grafana.ntfyPasswordFile = config.sops.secrets."grafana/ntfy".path;
        }
      );
    };

  modules.nixos.ntfy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf optionalAttrs;

      mkRule =
        {
          uid,
          title,
          expr,
          op,
          value,
          duration,
          summary,
          severity ? "warning",
        }:
        {
          inherit uid title;
          for = duration;
          labels.severity = severity;
          annotations.summary = summary;

          condition = "B";
          noDataState = "OK";
          execErrState = "Error";

          data = [
            {
              refId = "A";
              relativeTimeRange.from = 600;
              relativeTimeRange.to = 0;

              datasourceUid = "prometheus";
              model = {
                inherit expr;
                refId = "A";
                instant = true;
              };
            }
            {
              refId = "B";

              datasourceUid = "__expr__";
              model = {
                datasource.type = "__expr__";
                datasource.uid = "__expr__";

                refId = "B";
                type = "threshold";
                expression = "A";

                conditions = [
                  {
                    evaluator = {
                      type = op;
                      params = [ value ];
                    };
                  }
                ];
              };
            }
          ];
        };
    in

    {
      config = mkIf config.services.grafana.enable {
        services.grafana.provision.alerting = {
          contactPoints.settings = {
            apiVersion = 1;
            contactPoints = [
              {
                name = "ntfy";
                receivers = [
                  {
                    uid = "ntfy";
                    type = "webhook";
                    settings = {
                      url = "http://127.0.0.1:8206/alerts?template=yes&title=%7B%7B.title%7D%7D&message=%7B%7B.message%7D%7D";
                      httpMethod = "POST";
                      username = "grafana";
                    }
                    // optionalAttrs (config.services.grafana.ntfyPasswordFile != null) {
                      password = "$__file{${config.services.grafana.ntfyPasswordFile}}";
                    };
                  }
                ];
              }
            ];
          };

          policies.settings = {
            apiVersion = 1;
            policies = [
              {
                receiver = "ntfy";
                group_by = [
                  "alertname"
                  "instance"
                ];
                group_wait = "30s";
                repeat_interval = "12h";
              }
            ];
          };

          rules.settings = {
            apiVersion = 1;
            groups = [
              {
                orgId = 1;
                name = "nodes";
                folder = "Alerts";
                interval = "1m";
                rules = [
                  (mkRule {
                    uid = "instance-down";
                    title = "InstanceDown";
                    expr = "up";
                    op = "lt";
                    value = 1;
                    duration = "2m";
                    severity = "critical";
                    summary = "{{ $labels.instance }} is down";
                  })
                  (mkRule {
                    uid = "disk-low";
                    title = "DiskSpaceLow";
                    expr = ''
                      node_filesystem_avail_bytes{fstype!~"tmpfs|ramfs|squashfs|overlay|vfat"} / node_filesystem_size_bytes{fstype!~"tmpfs|ramfs|squashfs|overlay|vfat"}
                    '';
                    op = "lt";
                    value = 0.1;
                    duration = "10m";
                    summary = "{{ $labels.instance }}: <10% free on {{ $labels.mountpoint }}";
                  })
                  (mkRule {
                    uid = "mem-low";
                    title = "MemoryLow";
                    expr = "node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes";
                    op = "lt";
                    value = 0.1;
                    duration = "10m";
                    summary = "{{ $labels.instance }}: <10% memory available";
                  })
                  (mkRule {
                    uid = "cpu-high";
                    title = "HighCpu";
                    expr = ''1 - avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))'';
                    op = "gt";
                    value = 0.9;
                    duration = "15m";
                    summary = "{{ $labels.instance }}: CPU >90% for 15m";
                  })
                  (mkRule {
                    uid = "systemd-failed";
                    title = "SystemdUnitFailed";
                    expr = ''node_systemd_unit_state{state="failed"}'';
                    op = "gt";
                    value = 0;
                    duration = "5m";
                    summary = "{{ $labels.instance }}: unit {{ $labels.name }} failed";
                  })
                ];
              }
            ];
          };
        };
      };
    };

  # configurations.dns."nanoyaki.space" = {
  #   domains."nanoyaki.space".cname.grafana.value = "@";
  # };
}
