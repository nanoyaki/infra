{
  configurations.nixos.thelessnas = {
    boot.kernel.sysctl."net.ipv6.conf.enp4s0.accept_ra" = 0;

    networking.interfaces.enp4s0 = {
      useDHCP = false;

      ipv4.addresses = [ ];
      ipv6.addresses = [
        {
          address = "fd1e:5517:a500::1";
          prefixLength = 64;
        }
      ];
    };

    networking.hosts."fd1e:5517:a500::1" = [ "thelessnas" ];
    networking.hosts."fd1e:5517:a500::2" = [ "thelessone" ];
  };

  configurations.nixos.thelessone = {
    boot.kernel.sysctl."net.ipv6.conf.enp19s0.accept_ra" = 0;

    networking.interfaces.enp19s0 = {
      useDHCP = false;

      ipv4.addresses = [ ];
      ipv6.addresses = [
        {
          address = "fd1e:5517:a500::2";
          prefixLength = 64;
        }
      ];
    };

    networking.hosts."fd1e:5517:a500::1" = [ "thelessnas" ];
    networking.hosts."fd1e:5517:a500::2" = [ "thelessone" ];
  };
}
