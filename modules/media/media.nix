{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.media ];
  };

  modules.nixos.media = {
    users.groups.arr = { };
  };
}
