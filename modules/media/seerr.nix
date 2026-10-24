{ self, config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.seerr ];
  };

  modules.nixos.seerr = _: {
    nixpkgs.overlays = [ self.overlays.seerr ];

    services.seerr.enable = true;
    services.seerr.port = 8029;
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
            config.services.seerr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."seerr.theless.one".useACMEHost = "theless.one";
          };
    };

  modules.nixos.caddy =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config =
        mkIf
          (
            config.services.seerr.enable
            && (config.domains.theless-one.enable or false)
            && config.services.tailscale.enable
          )
          {
            services.caddy.virtualHosts."seerr.theless.one".extraConfig = ''
              import tailnet

              reverse_proxy 127.0.0.1:${toString config.services.seerr.port}

              import default_error_handler
            '';
          };
    };

  modules.nixos.rustic =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.seerr.enable {
        services.rustic.backups.seerr.paths = [ config.services.seerr.configDir ];
      };
    };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.seerr.value = "tailnet";
  };

  perSystem =
    { pkgs, ... }:

    {
      packages.seerr = pkgs.seerr.overrideAttrs (
        finalAttrs: _: {
          version = "preview-new-oidc";
          src = pkgs.fetchFromGitHub {
            owner = "seerr-team";
            repo = "seerr";
            tag = finalAttrs.version;
            hash = "sha256-eu3ITUhwQYzMPdMu0Adi/Hpu5e+ho18ye/pX/KsDaVw=";
          };

          pnpmDeps = pkgs.fetchPnpmDeps {
            inherit (finalAttrs) pname version src;
            pnpm = pkgs.pnpm_10.override { nodejs-slim = pkgs.nodejs_22; };
            fetcherVersion = 3;
            hash = "sha256-bfdmNLBypcoJ79/lMRSgRKSIddQJJohcn3/dL21edog=";
          };
        }
      );
    };

  overlays.seerr =
    _final: _prev:
    { config, ... }:

    {
      inherit (config.packages) seerr;
    };
}
