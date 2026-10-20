{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.server ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.server ];
  };

  # Basically imports a bunch of stuff
  modules.nixos.server = { };
}
