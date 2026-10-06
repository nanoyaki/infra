{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.fail2ban ];
  };

  modules.nixos.fail2ban = {
    services.fail2ban = {
      enable = true;
      maxretry = 5;
      bantime-increment.enable = true;
      bantime-increment.maxtime = "5w";
    };
  };
}
