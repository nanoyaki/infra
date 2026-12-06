{ config, ... }:

{
  modules.nixos.monitoring-server = {
    imports = [ config.modules.nixos.ntfy ];
  };

  modules.nixos.ntfy = {
    services.ntfy-sh = {
      enable = true;
      settings = {
        listen-http = "127.0.0.1:8206";

        auth-file = "/var/lib/ntfy-sh/auth.db";
        auth-default-access = "deny-all";
        auth-access = [
          "*:up*:write-only"
          "alertmanager:alerts:write-only"
        ];
        enable-login = true;
        require-login = true;

        attachment-cache-dir = "/var/cache/ntfy-sh/attachments";
        cache-file = "/var/cache/ntfy-sh/cache.db";

        # iOS
        upstream-base-url = "https://ntfy.sh";
      };
    };

    systemd.services.ntfy-sh.serviceConfig.CacheDirectory = "ntfy-sh";
  };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.ntfy-sh.enable && (config.domains.nanoyaki-space.enable or false)) {
        services.ntfy-sh.settings.behind-proxy = true;

        services.caddy.virtualHosts."ntfy.nanoyaki.space".extraConfig = ''
          reverse_proxy 127.0.0.1:8206

          import default_error_handler
        '';
      };
    };

  modules.nixos.nanoyaki-space =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.ntfy-sh.enable {
        services.ntfy-sh.settings.base-url = "https://ntfy.nanoyaki.space";
      };
    };

  modules.nixos.nix-secrets =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkIf concatStringsSep;
    in

    {
      config = mkIf config.services.ntfy-sh.enable {
        security.nix-secrets.secrets."ntfy/nanoyaki" = { };
        security.nix-secrets.secrets."ntfy/alertmanager" = { };

        security.nix-secrets.templates."ntfy.env".content =
          (pkgs.formats.keyValue { }).generate "ntfy.env.tpl"
            {
              NTFY_AUTH_USERS = concatStringsSep "," [
                "nanoyaki:${config.security.nix-secrets.secrets."ntfy/nanoyaki"}:admin"
                "alertmanager:${config.security.nix-secrets.secrets."ntfy/alertmanager"}:user"
              ];
            };

        services.ntfy-sh.environmentFile = config.security.nix-secrets.secrets."ntfy.env".path;
      };
    };

  # configurations.dns."nanoyaki.space" = {
  #   domains."nanoyaki.space".cname.ntfy.value = "@";
  # };
}
