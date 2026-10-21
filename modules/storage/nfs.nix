{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.nfs ];

    # r8125
    networking.firewall.interfaces.enp4s0.allowedTCPPorts = [ 2049 ];
  };

  modules.nixos.nfs = {
    services.nfs.server.enable = true;
  };
}
