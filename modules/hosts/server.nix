{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.server ];
  };

  # Basically imports a bunch of stuff
  modules.nixos.server = { };
}
