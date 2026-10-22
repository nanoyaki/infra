{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.it87 ];
  };

  modules.nixos.it87 =
    { config, ... }:

    {
      boot.extraModulePackages = [ config.boot.kernelPackages.it87 ];
      boot.extraModprobeConfig = ''
        options it87 force_id=0x8628
      '';
    };
}
