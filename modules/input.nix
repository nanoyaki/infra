{ config, ... }:

{
  modules.nixos.server = {
    imports = [ config.modules.nixos.input ];
  };

  modules.nixos.input = {
    console.keyMap = "de";
  };
}
