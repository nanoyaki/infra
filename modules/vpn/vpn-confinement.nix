{ inputs, config, ... }:

{
  flake-file.inputs.vpn-confinement.url = "github:Maroka-chan/VPN-Confinement";

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.vpn-confinement ];
  };

  modules.nixos.vpn-confinement = {
    imports = [ inputs.vpn-confinement.nixosModules.default ];

    vpnNamespaces.wg = {
      enable = true;
      allowedIngress = [
        "10.0.0.0/24"
      ];
    };
  };

  modules.nixos.nix-secrets =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs;
    in

    {
      config = optionalAttrs (options ? vpnNamespaces) {
        security.nix-secrets.secrets = {
          "wireguard/private-key" = { };
          "wireguard/address" = { };
          "wireguard/dns" = { };
          "wireguard/public-key" = { };
          "wireguard/endpoint" = { };
        };

        security.nix-secrets.templates."wireguard.conf".content = ''
          [Interface]
          PrivateKey = ${config.security.nix-secrets.secrets."wireguard/private-key"}
          Address = ${config.security.nix-secrets.secrets."wireguard/address"}
          DNS = ${config.security.nix-secrets.secrets."wireguard/dns"}

          [Peer]
          PublicKey = ${config.security.nix-secrets.secrets."wireguard/public-key"}
          AllowedIPs = 0.0.0.0/0,::/0
          Endpoint = ${config.security.nix-secrets.secrets."wireguard/endpoint"}
        '';

        vpnNamespaces.wg.wireguardConfigFile = config.security.nix-secrets.templates."wireguard.conf".path;
      };
    };
}
