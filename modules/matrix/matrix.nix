{ config, ... }:

{
  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.matrix ];
  };

  # Mainly defined in the individual components
  # making up the matrix server
  modules.nixos.matrix = { };
}
