{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.zram ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.zram ];
  };

  modules.nixos.zram = {
    zramSwap.enable = true;
  };
}
