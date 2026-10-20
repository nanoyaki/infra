{ inputs, ... }:

{
  flake-file.inputs.disko.url = "github:nix-community/disko";

  configurations.nixos.sentinel = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.disk1 = {
      device = "/dev/vda";
      type = "disk";

      content.type = "gpt";
      content.partitions = {
        boot = {
          name = "boot";
          size = "1M";
          type = "EF02";
        };

        esp = {
          name = "ESP";
          size = "500M";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
          };
        };

        root = {
          name = "root";
          size = "100%";

          content.type = "lvm_pv";
          content.vg = "pool";
        };
      };
    };

    disko.devices.lvm_vg.pool = {
      type = "lvm_vg";

      lvs.root.size = "100%FREE";
      lvs.root.content = {
        type = "filesystem";
        format = "ext4";
        mountpoint = "/";
        mountOptions = [
          "defaults"
        ];
      };
    };
  };

  configurations.nixos.sumire = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.disk1 = {
      device = "/dev/sda";
      type = "disk";

      content.type = "gpt";
      content.partitions = {
        boot = {
          name = "boot";
          size = "1M";
          type = "EF02";
        };

        esp = {
          name = "ESP";
          size = "500M";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
          };
        };

        root = {
          name = "root";
          size = "100%";

          content.type = "lvm_pv";
          content.vg = "pool";
        };
      };
    };

    disko.devices.lvm_vg.pool = {
      type = "lvm_vg";

      lvs.root.size = "100%FREE";
      lvs.root.content = {
        type = "filesystem";
        format = "ext4";
        mountpoint = "/";
        mountOptions = [
          "defaults"
        ];
      };
    };
  };

  configurations.nixos.tubaki = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices.disk.disk1 = {
      device = "/dev/vda";
      type = "disk";

      content.type = "gpt";
      content.partitions = {
        boot = {
          name = "boot";
          size = "1M";
          type = "EF02";
        };

        esp = {
          name = "ESP";
          size = "500M";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
          };
        };

        root = {
          name = "root";
          size = "100%";

          content.type = "lvm_pv";
          content.vg = "pool";
        };
      };
    };

    disko.devices.lvm_vg.pool = {
      type = "lvm_vg";

      lvs.root.size = "100%FREE";
      lvs.root.content = {
        type = "filesystem";
        format = "ext4";
        mountpoint = "/";
        mountOptions = [
          "defaults"
        ];
      };
    };
  };
}
