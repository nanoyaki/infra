{ config, ... }:

{
  modules.nixos.matrix = {
    imports = [ config.modules.nixos.knot-resolver ];
  };

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.knot-resolver ];
  };

  modules.nixos.knot-resolver =
    { lib, ... }:

    {
      services.resolved.enable = lib.mkForce false;

      services.knot-resolver = {
        enable = true;

        settings.workers = "auto";
        settings.views = [
          {
            subnets = [
              "0.0.0.0/0"
              "::/0"
            ];
            answer = "refused";
          }
          {
            subnets = [
              "127.0.0.0/24"
              "::1/128"
            ];
            answer = "allow";
          }
        ];
      };
    };
}
