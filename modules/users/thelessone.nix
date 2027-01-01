{ config, ... }:

{
  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.thelessone ];
  };

  modules.nixos.thelessone =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkMerge optionalAttrs mkIf;
    in

    {
      users.users.thelessone = mkMerge [
        (
          {
            description = "Thelessone";
            extraGroups = [ "wheel" ];
            isNormalUser = true;
          }
          // (optionalAttrs
            (
              options ? security.nix-secrets.secrets && (config ? security.nix-secrets.secrets."users/thelessone")
            )
            {
              hashedPasswordFile = config.security.nix-secrets.secrets."users/thelessone".path;
            }
          )
          // (optionalAttrs
            (
              !(
                options ? security.nix-secrets.secrets && (config ? security.nix-secrets.secrets."users/thelessone")
              )
            )
            {
              initialPassword = "veryinsecurepassword";
            }
          )
        )
        (mkIf config.services.openssh.enable {
          openssh.authorizedKeys.keys = [
            "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIGTdis9sEaWC/dHRq6a5sTrcBQmQuDQ+OxzJQuhnx/daAAAABHNzaDo= id_nadesiko"
            "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIFRFwcPIHwwoaGk+SOQITBgdWZoLsBuYnwpiWJcf78uzAAAAC3NzaDpkZWZhdWx0 id_hasu"
          ];
        })
      ];
    };

  modules.nixos.nix-secrets = {
    security.nix-secrets.secrets."users/thelessone".neededForUsers = true;
  };
}
