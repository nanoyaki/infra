{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.r8125 ];

    systemd.network.links."20-srv" = {
      matchConfig.PermanentMACAddress = "3a:e0:4c:68:0c:9a";
      linkConfig.Name = "srv0";
    };

    systemd.network.networks."20-srv" = {
      matchConfig.Name = "srv0";

      address = [ "fd1e:5517:a500::1/64" ];
      networkConfig = {
        DHCP = "no";
        IPv6AcceptRA = false;
        LinkLocalAddressing = "ipv6";
      };

      linkConfig.RequiredForOnline = "degraded";
      linkConfig.MTUBytes = "9000";
    };
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.r8125 ];

    systemd.network.links."20-nas" = {
      matchConfig.PermanentMACAddress = "3a:e0:4c:68:0c:a4";
      linkConfig.Name = "nas0";
    };

    systemd.network.networks."20-nas" = {
      matchConfig.Name = "nas0";

      address = [ "fd1e:5517:a500::2/64" ];
      networkConfig = {
        DHCP = "no";
        IPv6AcceptRA = false;
        LinkLocalAddressing = "ipv6";
      };

      linkConfig.RequiredForOnline = "degraded";
      linkConfig.MTUBytes = "9000";
    };
  };

  modules.nixos.r8125 =
    { config, ... }:

    {
      networking.hosts."fd1e:5517:a500::1" = [ "thelessnas" ];
      networking.hosts."fd1e:5517:a500::2" = [ "thelessone" ];

      services.iperf3.enable = true;
      networking.firewall.interfaces.srv0.allowedTCPPorts = [
        config.services.iperf3.port
      ];
    };
}
