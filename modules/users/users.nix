{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.users ];
  };

  configurations.nixos.sumire = {
    imports = [ config.modules.nixos.users ];
  };

  configurations.nixos.tubaki = {
    imports = [ config.modules.nixos.users ];
  };

  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.users ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.users ];
  };

  modules.nixos.users = {
    services.userborn.enable = true;
    users.mutableUsers = false;
  };
}
