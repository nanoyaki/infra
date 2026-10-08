{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.pds ];
  };

  modules.nixos.pds = {
    services.bluesky-pds = {
      enable = true;
      pdsadmin.enable = true;

      settings = {
        PDS_PORT = 19597;
        PDS_EMAIL_FROM_ADDRESS = "no-reply@theless.one";
        PDS_ADMIN_EMAIL = "contact@nanoyaki.space";
      };
    };
  };

  modules.nixos."nanoyaki.space" =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.bluesky-pds.enable {
        services.bluesky-pds.settings.PDS_HOSTNAME = "pds.nanoyaki.space";
      };
    };
}
