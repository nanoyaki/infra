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

  modules.nixos.sops =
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
        sops.secrets = {
          "wireguard/private-key".sopsFile = ./secrets.yaml;
          "wireguard/address".sopsFile = ./secrets.yaml;
          "wireguard/dns".sopsFile = ./secrets.yaml;
          "wireguard/public-key".sopsFile = ./secrets.yaml;
          "wireguard/endpoint".sopsFile = ./secrets.yaml;
        };

        sops.templates."wireguard.conf".content = ''
          [Interface]
          PrivateKey = ${config.sops.placeholder."wireguard/private-key"}
          Address = ${config.sops.placeholder."wireguard/address"}
          DNS = ${config.sops.placeholder."wireguard/dns"}

          [Peer]
          PublicKey = ${config.sops.placeholder."wireguard/public-key"}
          AllowedIPs = 0.0.0.0/0,::/0
          Endpoint = ${config.sops.placeholder."wireguard/endpoint"}
        '';

        vpnNamespaces.wg.wireguardConfigFile = config.sops.templates."wireguard.conf".path;
      };
    };
}
