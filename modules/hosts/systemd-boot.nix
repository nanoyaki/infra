{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.systemd-boot ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.systemd-boot ];
  };

  modules.nixos.systemd-boot = {
    boot.loader = {
      efi.canTouchEfiVariables = true;
      efi.efiSysMountPoint = "/boot";

      systemd-boot.enable = true;
    };
  };
}
