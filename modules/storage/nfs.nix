{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.nfs ];

    networking.firewall.interfaces.srv0.allowedTCPPorts = [ 2049 ];
  };

  configurations.nixos.thelessone = {
    boot.supportedFilesystems.nfs = true;

    fileSystems."/mnt/raid" = {
      device = "[fd1e:5517:a500::1]:/moon";
      fsType = "nfs";
      options = [
        "nfsvers=4.2"
        "nconnect=8"
        "rsize=1048576"
        "wsize=1048576"
        "noatime"
        "_netdev"
        "nofail"
        "x-systemd.automount"
        "x-systemd.requires=sys-subsystem-net-devices-nas0.device"
        "x-systemd.after=network-online.target"
        "x-systemd.mount-timeout=60s"
        "x-systemd.idle-timeout=600s"
      ];
    };
  };

  modules.nixos.nfs = {
    boot.supportedFilesystems.nfs = true;
    services.nfs.server.enable = true;
  };
}
