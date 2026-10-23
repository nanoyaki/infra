{ config, ... }:

{
  configurations.nixos.sentinel = {
    time.timeZone = "Europe/Berlin";
  };

  configurations.nixos.sumire = {
    time.timeZone = "Europe/Berlin";
  };

  configurations.nixos.tubaki = {
    time.timeZone = "Europe/Berlin";
  };

  configurations.nixos.thelessnas = {
    time.timeZone = "Europe/Vienna";
  };

  configurations.nixos.thelessone = {
    time.timeZone = "Europe/Vienna";

    i18n.extraLocales = [ "de_AT.UTF-8/UTF-8" ];
  };

  modules.nixos.server = {
    imports = [ config.modules.nixos.english ];
  };

  modules.nixos.english =
    let
      english = "en_GB.UTF-8";
    in

    {
      console.keyMap = "de";
      i18n.defaultLocale = "en_GB.UTF-8";
      i18n.extraLocales = [ "${english}/UTF-8" ];
      i18n.extraLocaleSettings = {
        LC_MESSAGES = "en_GB.UTF-8";
        LC_ADDRESS = english;
        LC_IDENTIFICATION = english;
        LC_MEASUREMENT = english;
        LC_MONETARY = english;
        LC_NAME = english;
        LC_NUMERIC = english;
        LC_PAPER = english;
        LC_TELEPHONE = english;
        LC_TIME = english;
        LC_COLLATE = english;
        LC_CTYPE = english;
      };
    };
}
