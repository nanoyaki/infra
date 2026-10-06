{ inputs, config, ... }:

{
  flake-file.inputs.sops-nix.url = "github:Mic92/sops-nix";

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.sops ];

    sops.age.keyFile = "/home/hana/.config/sops/age/keys.txt";
  };

  modules.nixos.sops =
    { pkgs, ... }:

    {
      imports = [ inputs.sops-nix.nixosModules.sops ];

      environment.systemPackages = [ pkgs.sops ];
      sops.defaultSopsFormat = "yaml";
    };

  configurations.home."hana@sentinel" = {
    imports = [ config.modules.home.sops ];
  };

  modules.home.sops =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkDefault;
    in

    {
      imports = [ inputs.sops-nix.homeModules.default ];

      home.packages = [ pkgs.sops ];
      sops = {
        defaultSopsFormat = "yaml";
        age.keyFile = mkDefault "${config.home.homeDirectory}/.config/sops/age/keys.txt";
      };
    };
}
