{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.server ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.server ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.server ];
  };

  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.server ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.server ];
  };

  # Basically imports a bunch of stuff
  modules.nixos.server = {
    hardware.graphics.enable = false;
    hardware.graphics.enable32Bit = false;
  };
}
