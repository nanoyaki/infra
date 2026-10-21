{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [
      config.modules.nixos.tailscale
      config.modules.nixos.exit-node
    ];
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

  modules.nixos.sops =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.tailscale.enable {
        sops.secrets."tailscale/${config.networking.hostName}".sopsFile = ./secrets.yaml;
        services.tailscale.authKeyFile = config.sops.secrets."tailscale/${config.networking.hostName}".path;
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
