{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.nfs ];

    # r8125
    networking.firewall.interfaces.enp4s0.allowedTCPPorts = [ 2049 ];
  };

  configurations.nixos.thelessone = {
    boot.supportedFilesystems.nfs = true;

    fileSystems."/mnt/raid" = {
      device = "10.0.0.6:/moon";
      fsType = "nfs";
      options = [
        "nfsvers=4.2"
        "_netdev"
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=60s"
        "x-systemd.mount-timeout=60s"
      ];
    };
  };

  modules.nixos.nfs = {
    boot.supportedFilesystems.nfs = true;
    services.nfs.server.enable = true;
  };
}
