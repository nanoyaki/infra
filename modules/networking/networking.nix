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
      cname.de01.value = "@";

      # tubaki
      cname.de02.value = "mail";
      a.mail.address = "31.70.93.127";
      aaaa.mail.address = "2a01:239:43e:2c00::1";
    };
  };

  configurations.dns."theless.one" = {
    domains."theless.one" = {
      cname.de01.value = "nanoyaki.space.";

      a."@".address = "93.111.148.101";
      a."*".address = "93.111.148.101";
      aaaa."@".address = "2001:4bb8:1be:7ed9:0:1e5:5017:e002";
      aaaa."*".address = "2001:4bb8:1be:7ed9:0:1e5:5017:e002";
      cname.at01.value = "@";
      alias.at02.value = "ao4s0dnu2d2vzzc6.myfritz.net.";

      a.tailnet.address = "100.64.0.2";
      aaaa.tailnet.address = "fd7a:115c:a1e0::2";
    };
  };

  configurations.nixos.sumire = {
    networking = {
      hostId = "b4bd4c12";
      hostName = "sumire";
      domain = "serdexmethylpheni.date";
      fqdn = "serdexmethylpheni.date";
    };

    networking.interfaces.ens18 = {
      ipv6.addresses = [
        {
          address = "2a0f:6284:4300:101::110d";
          prefixLength = 64;
        }
      ];

      ipv4.addresses = [
        {
          address = "5.175.180.4";
          prefixLength = 32;
        }
      ];
    };

    networking.defaultGateway = {
      address = "5.175.180.1";
      interface = "ens18";
    };

    networking.defaultGateway6 = {
      address = "fe80::1";
      interface = "ens18";
    };
  };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date" = {
      a."@".address = "5.175.180.4";
      aaaa."@".address = "2a0f:6284:4300:101::110d";
      cname.de01.value = "@";
    };
  };

  configurations.nixos.tubaki = {
    networking = {
      hostId = "3b14ec24";
      hostName = "tubaki";
      domain = "nanoyaki.space";
      fqdn = "mail.nanoyaki.space";
    };

    networking.interfaces.ens6 = {
      ipv6.addresses = [
        {
          address = "2a01:239:43e:2c00::1";
          prefixLength = 64;
        }
      ];

      ipv4.addresses = [
        {
          address = "31.70.93.127";
          prefixLength = 32;
        }
      ];
    };

    networking.defaultGateway = {
      address = "31.70.93.1";
      interface = "ens6";
    };

    networking.defaultGateway6 = {
      address = "fe80::1";
      interface = "ens6";
    };
  };

  configurations.nixos.thelessnas = {
    networking.hostId = "23d2908a";
    networking.hostName = "thelessnas";

    networking.defaultGateway = {
      address = "10.0.0.1";
      interface = "enp6s0";
    };

    networking.defaultGateway6 = {
      address = "fe80::6b4:feff:fe15:19e5";
      interface = "enp6s0";
    };

    networking.interfaces.enp6s0 = {
      ipv6.addresses = [
        {
          address = "fd1e:5501:7e00::3";
          prefixLength = 64;
        }
        {
          address = "2001:4bb8:1cf:ff47::1e5:5017:e003";
          prefixLength = 64;
        }
      ];

      ipv6.routes = [
        {
          address = "fd1e:5501:7e00::";
          prefixLength = 64;
          via = "fe80::6b4:feff:fe15:19e5";
        }
        {
          address = "2001:4bb8:1cf:ff47::";
          prefixLength = 64;
          via = "fe80::6b4:feff:fe15:19e5";
        }
      ];

      ipv4.addresses = [
        {
          address = "10.0.0.6";
          prefixLength = 24;
        }
      ];

      ipv4.routes = [
        {
          address = "10.0.0.0";
          prefixLength = 24;
        }
      ];
    };
  };

  configurations.nixos.thelessone = {
    networking = {
      hostId = "f617b7b6";
      hostName = "thelessone";
      domain = "theless.one";
      fqdn = "at01.theless.one";
    };

    networking.interfaces.enp9s0 = {
      ipv6.addresses = [
        {
          address = "fd1e:5501:7e00::2";
          prefixLength = 64;
        }
        {
          address = "2001:4bb8:1be:7ed9::1e5:5017:e002";
          prefixLength = 64;
        }
      ];

      ipv6.routes = [
        {
          address = "fd1e:5501:7e00::";
          prefixLength = 64;
          via = "fe80::6b4:feff:fe15:19e5";
        }
        {
          address = "2001:4bb8:1be:7ed9::";
          prefixLength = 64;
          via = "fe80::6b4:feff:fe15:19e5";
        }
      ];

      ipv4.addresses = [
        {
          address = "10.0.0.5";
          prefixLength = 24;
        }
      ];

      ipv4.routes = [
        {
          address = "10.0.0.0";
          prefixLength = 24;
        }
      ];
    };

    networking.defaultGateway = {
      address = "10.0.0.1";
      interface = "enp9s0";
    };

    networking.defaultGateway6 = {
      address = "fe80::6b4:feff:fe15:19e5";
      interface = "enp9s0";
    };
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
