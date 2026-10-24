{ config, ... }:

{
  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.mail ];
  };

  # Mainly defined in other modules
  modules.nixos.mail = { };
}
