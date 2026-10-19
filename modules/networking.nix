{ config, ... }:

{
  configurations.nixos.sentinel = _: {
    networking = {
      hostId = "3077d2d8";
      hostName = "sentinel";
      domain = "nanoyaki.space";
      fqdn = "nanoyaki.space";
    };

    networking.interfaces.ens6 = {
      ipv6.addresses = [
        {
          address = "2a01:239:454:9300::1";
          prefixLength = 64;
        }
      ];

      ipv4.addresses = [
        {
          address = "85.215.152.236";
          prefixLength = 32;
        }
      ];
    };

    networking.defaultGateway = {
      address = "85.215.152.1";
      interface = "ens6";
    };

    networking.defaultGateway6 = {
      address = "fe80::1";
      interface = "ens6";
    };
  };

  configurations.dns."nanoyaki.space" = {
    domains."nanoyaki.space" = {
      a."@".address = "85.215.152.236";
      a."*".address = "85.215.152.236";
      aaaa."@".address = "2a01:239:454:9300::1";
      aaaa."*".address = "2a01:239:454:9300::1";
    };
  };

  configurations.dns."theless.one" = {
    domains."theless.one".cname.de01.value = "nanoyaki.space.";
  };

  modules.nixos.server = {
    imports = [ config.modules.nixos.networking ];

    networking.networkmanager.enable = false;
  };

  modules.nixos.networking =
    { lib, ... }:

    let
      inherit (lib) mkDefault;
    in

    {
      networking = {
        nftables.enable = true;
        firewall.enable = true;

        enableIPv6 = true;
        useDHCP = mkDefault true;
        networkmanager.enable = mkDefault false;

        nameservers = mkDefault [
          "9.9.9.9"
          "2620:fe::fe"
          "149.112.112.112"
          "2620:fe::9"
          "1.1.1.1"
          "2606:4700:4700::1111"
          "1.0.0.1"
          "2606:4700:4700::1001"
        ];
      };
    };
}
