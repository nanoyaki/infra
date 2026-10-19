{ config, ... }:

let
  flakeCfg = config;
in

{
  configurations.nixos.sentinel =
    { config, ... }:

    {
      imports = [
        flakeCfg.modules.nixos.tailscale
        flakeCfg.modules.nixos.exit-node
      ];

      sops.secrets."tailscale/sentinel".sopsFile = ./secrets.yaml;
      services.tailscale.authKeyFile = config.sops.secrets."tailscale/sentinel".path;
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
          ${pkgs.ethtool}/sbin/ethtool -K ens6 rx-udp-gro-forwarding on rx-gro-list off
        '';
      };
    };
}
