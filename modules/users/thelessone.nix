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
            # local
            "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQDRQIrYkayEFUjw6Ll2OqxvMUliL8NziSOJUOftHeaTvXYyzg+6n7UUqIFGZo7LM5CBK0B/J91MG9ey/xWbqikUKjkk170gypAQ2xA/ddWMcG0E+CcL8djNnukW4olaWStTInIQ3gVRVkVwN6pQIkBF17hy/7vV9WvW2dvTIlMY5+6wh+VgZVwK8y2NbyN+p1Kj1qNwKEXIU5/9e9r3aSHWkBzlPceUkf39JlHqCs5/mdLueArrUIJA70fRl/xRqDQknxBW6uR11uyVdM5pIHGSY7NlDTCFX1t0WXcvdgHTLWo4cvWADH8TYW0SFeyrqAmli6cO4QQtXBgf+nPAIkAwjpkQbFp8mT5Nce7f2Bs6o+RM2CGUxbRRX3PFpx5w+TZ/nEBdr3YO9dMbnkEgKmkMfDvoqnhoGlawkakLxT22+q3gAdLXEtAt4wEmX6xaBJJAfo0Nx+lPdlFno2YyCFftOut05lXpSB52WX6oegkudKhfjUiQfzGqzzpDnRPRIxk= felix@Huenerkrawathe"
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
