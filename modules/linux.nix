{ config, ... }:

{
  modules.nixos.server = {
    imports = [ config.modules.nixos.linux ];
  };

  modules.nixos.linux =
    { pkgs, ... }:

    {
      boot.kernelPackages = pkgs.linuxKernel.packageAliases.linux_latest;
    };
}
