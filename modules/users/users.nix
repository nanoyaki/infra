{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.users ];
  };

  modules.nixos.users = {
    users.mutableUsers = false;
  };
}
