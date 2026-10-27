{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.forgejo ];
  };

  modules.nixos.forgejo =
    { pkgs, config, ... }:

    let
      cfg = config.services.forgejo;
    in

    {
      users.groups.git = { };
      users.users.git = {
        group = "git";
        home = cfg.stateDir;
        useDefaultShell = true;
        isSystemUser = true;
      };

      services.forgejo = {
        enable = true;
        package = pkgs.forgejo;
        lfs.enable = true;

        user = "git";
        group = "git";
        stateDir = "/var/lib/git";

        database = {
          user = "git";
          name = "git";
          type = "postgres";
        };

        dump = {
          enable = true;
          interval = "hourly";
          file = "forgejo-backup-dump";
          type = "tar";
        };

        settings = {
          server.HTTP_PORT = 8004;
          server.DISABLE_SSH = false;

          service = {
            ENABLE_NOTIFY_MAIL = true;

            # OIDC
            DISABLE_REGISTRATION = false;
            ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
            SHOW_REGISTRATION_BUTTON = false;
            # TODO: disable once kanidm is configured
            ENABLE_INTERNAL_SIGNIN = true;
            # Disable API non-OIDC auth
            ENABLE_BASIC_AUTHENTICATION = false;
          };

          openid.ENABLE_OPENID_SIGNUP = true;

          actions = {
            ENABLED = true;
            DEFAULT_ACTIONS_URL = "github";
          };

          webhook.ALLOWED_HOST_LIST = "external,loopback";

          mailer = {
            ENABLED = true;
            FROM = "no-reply@theless.one";
            PROTOCOL = "smtps";
            SMTP_ADDR = "mail.nanoyaki.space";
            SMTP_PORT = 465;
            USER = "no-reply@theless.one";
          };

          "repository.signing" = {
            FORMAT = "ssh";
            SIGNING_EMAIL = "no-reply@theless.one";
          };
        };
      };
    };

  modules.nixos.sops =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
      inherit (config.services.forgejo) user;
    in

    {
      config = mkIf config.services.forgejo.enable {
        sops.secrets = {
          "forgejo/oidc-secret" = {
            sopsFile = ./secrets.yaml;
            owner = user;
          };
          "forgejo/signing" = {
            sopsFile = ./secrets.yaml;
            owner = user;
          };
          "forgejo/signing.pub" = {
            sopsFile = ./secrets.yaml;
            owner = user;
          };
          "forgejo/no-reply" = {
            sopsFile = ./secrets.yaml;
            owner = user;
          };
        };

        services.forgejo.settings."repository.signing".SIGNING_KEY =
          config.sops.secrets."forgejo/signing.pub".path;

        services.forgejo.secrets.mailer.PASSWD = config.sops.secrets."forgejo/no-reply".path;

        systemd.services.forgejo.path = [ config.services.forgejo.package ];
        systemd.services.forgejo.preStart = ''
          if ! forgejo admin auth list | grep -q "PocketID"; then
            forgejo admin auth add-oauth \
              --name "PocketID" \
              --provider "openidConnect" \
              --key "64a97aa0-e8f2-4b22-935e-73ac2d5cf8bc" \
              --secret "$(cat ${config.sops.secrets."forgejo/oidc-secret".path})" \
              --auto-discover-url "https://id.theless.one/.well-known/openid-configuration" \
              --scopes "openid email profile" \
              --icon-url "https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/svg/pocket-id.svg" \
              --skip-local-2fa \
              --attribute-ssh-public-key "sshpubkey" \
              --admin-group "forgejo_admin" \
              --restricted-group "forgejo_restricted" \
              --group-claim-name "groups"
          fi
        '';
      };
    };

  modules.nixos.acme =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.caddy.enable
            && config.services.forgejo.enable
            && (config.domains.theless-one.enable or false)
          )
          {
            services.caddy.virtualHosts."git.theless.one".useACMEHost = "theless.one";
          };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf (config.services.forgejo.enable && (config.domains.theless-one.enable or false)) {
        services.caddy.virtualHosts."git.theless.one".extraConfig = ''
          reverse_proxy http://127.0.0.1:8005 {
            header_up X-Real-Ip {remote_host}
            header_up X-Http-Version {http.request.proto}
          }
        '';

        services.anubis.instances.forgejo.settings = {
          TARGET = "http://127.0.0.1:${toString config.services.forgejo.settings.server.HTTP_PORT}";
          BIND = ":8005";
          BIND_NETWORK = "tcp";
          SERVE_ROBOTS_TXT = true;
          WEBMASTER_EMAIL = "contact@nanoyaki.space";
          DIFFICULTY = 8;
        };
      };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.forgejo.enable {
        # FIXME: remote backup
        services.rustic.backups.forgejo.paths = [
          config.services.forgejo.stateDir
        ];
      };
    };

  modules.nixos.theless-one =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.forgejo.enable {
        services.forgejo.settings = {
          server.DOMAIN = "git.theless.one";
          server.ROOT_URL = "https://git.theless.one/";
          "repository.signing".SIGNING_NAME = "Forgejo git.theless.one";
        };
      };
    };
}
