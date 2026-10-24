{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.vps ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.vps ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.vps ];
  };

  modules.nixos.vps =
    {
      modulesPath,
      lib,
      config,
      ...
    }:

    let
      inherit (lib) mkDefault;
    in

    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
        (modulesPath + "/profiles/qemu-guest.nix")
      ];

      boot.loader.grub = {
        enable = mkDefault true;
        efiSupport = config.boot.loader.grub.enable;
        efiInstallAsRemovable = config.boot.loader.grub.enable;
      };
    };
}
