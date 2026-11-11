{ config, ... }:

{
  configurations.nixos.sentinel = _: {
    networking = {
      hostId = "3077d2d8";
      hostName = "sentinel";
      domain = "nanoyaki.space";
      fqdn = "nanoyaki.space";

      useDHCP = false;
      dhcpcd.enable = false;
      useNetworkd = true;
    };

    systemd.network.links."10-wan" = {
      matchConfig.Path = "pci-0000:00:06.0";
      matchConfig.Driver = "virtio_net";

      linkConfig.Name = "wan0";
    };

    systemd.network.networks."10-wan" = {
      matchConfig.Name = "wan0";

      address = [
        "85.215.152.236/32"
        "2a01:239:454:9300::1/64"
      ];
      routes = [
        {
          Gateway = "85.215.152.1";
          GatewayOnLink = true;
        }
        { Gateway = "fe80::1"; }
      ];

      networkConfig.DHCP = "no";
      linkConfig.RequiredForOnline = "routable";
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

      a."@".address = "93.111.38.198";
      a."*".address = "93.111.38.198";
      aaaa."@".address = "2001:4bb8:1c9:14b7:0:1e5:5017:e002";
      aaaa."*".address = "2001:4bb8:1c9:14b7:0:1e5:5017:e002";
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

      useDHCP = false;
      dhcpcd.enable = false;
      useNetworkd = true;
    };

    systemd.network.links."10-wan" = {
      matchConfig.Path = "pci-0000:00:12.0";
      matchConfig.Driver = "virtio_net";

      linkConfig.Name = "wan0";
    };

    systemd.network.networks."10-wan" = {
      matchConfig.Name = "wan0";

      address = [
        "5.175.180.4/32"
        "2a0f:6284:4300:101::110d/64"
      ];
      routes = [
        {
          Gateway = "5.175.180.1";
          GatewayOnLink = true;
        }
        { Gateway = "fe80::1"; }
      ];

      networkConfig.DHCP = "no";
      linkConfig.RequiredForOnline = "routable";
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

      useDHCP = false;
      dhcpcd.enable = false;
      useNetworkd = true;
    };

    systemd.network.links."10-wan" = {
      matchConfig.Path = "pci-0000:00:06.0";
      matchConfig.Driver = "virtio_net";

      linkConfig.Name = "wan0";
    };

    systemd.network.networks."10-wan" = {
      matchConfig.Name = "wan0";

      address = [
        "31.70.93.127/32"
        "2a01:239:43e:2c00::1/64"
      ];
      routes = [
        {
          Gateway = "31.70.93.1";
          GatewayOnLink = true;
        }
        { Gateway = "fe80::1"; }
      ];

      networkConfig.DHCP = "no";
      linkConfig.RequiredForOnline = "routable";
    };
  };

  configurations.nixos.thelessnas = _: {
    networking = {
      hostId = "23d2908a";
      hostName = "thelessnas";

      useDHCP = false;
      dhcpcd.enable = false;
      useNetworkd = true;
    };

    systemd.network.enable = true;
    systemd.network.links."10-wan" = {
      matchConfig.PermanentMACAddress = "f4:b5:20:6d:f2:c5";
      linkConfig.Name = "wan0";
    };

    systemd.network.networks."10-wan" = {
      matchConfig.Name = "wan0";

      address = [
        "10.0.0.6/24"
        "fd1e:5501:7e00::3/64"
      ];
      routes = [
        { Gateway = "10.0.0.1"; }
        { Gateway = "fe80::6b4:feff:fe15:19e5"; }
      ];

      networkConfig = {
        DHCP = "no";
        IPv6AcceptRA = true;
        IPv6PrivacyExtensions = true;
      };

      ipv6AcceptRAConfig.Token = "::1e5:5017:e003/64";
      linkConfig.RequiredForOnline = "routable";
    };
  };

  configurations.nixos.thelessone = {
    networking = {
      hostId = "f617b7b6";
      hostName = "thelessone";
      domain = "theless.one";
      fqdn = "at01.theless.one";

      networkmanager.enable = false;
      useDHCP = false;
      dhcpcd.enable = false;
      useNetworkd = true;
    };

    systemd.network.links."10-wan" = {
      matchConfig.PermanentMACAddress = "10:ff:e0:80:2c:8d";
      linkConfig.Name = "wan0";
    };

    systemd.network.networks."10-wan" = {
      matchConfig.Name = "wan0";

      address = [
        "10.0.0.5/24"
        "fd1e:5501:7e00::2/64"
      ];
      routes = [
        { Gateway = "10.0.0.1"; }
      ];

      networkConfig.DHCP = "no";
      networkConfig.IPv6AcceptRA = true;

      ipv6AcceptRAConfig.PrefixDenyList = [ "fd1e:5501:7e00::/64" ];
      ipv6AcceptRAConfig.Token = "::1e5:5017:e002";

      linkConfig.RequiredForOnline = "routable";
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
