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

  configurations.nixos.thelessnas = {
    fileSystems."/" = {
      device = "/dev/disk/by-uuid/732c4fe7-e780-408f-94f1-70e919db209e";
      fsType = "btrfs";
      options = [ "subvol=@" ];
    };

    fileSystems."/boot" = {
      device = "/dev/disk/by-uuid/A69C-9FBB";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
  };

  configurations.nixos.thelessone = {
    fileSystems."/boot" = {
      device = "/dev/nvme0n1p2";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };

    fileSystems."/" = {
      device = "/dev/nvme0n1p1";
      fsType = "btrfs";
    };
  };
}
