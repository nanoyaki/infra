{ inputs, config, ... }:

{
  flake-file.inputs.sops-nix.url = "github:Mic92/sops-nix";

  configurations.nixos.sentinel = {
    sops.age.sshKeyPaths = [ "/root/id_sentinel" ];
  };

  configurations.nixos.sumire = {
    sops.age.sshKeyPaths = [ "/root/id_sumire" ];
  };

  configurations.nixos.tubaki = {
    sops.age.sshKeyPaths = [ "/root/id_tubaki" ];
  };

  configurations.nixos.thelessnas = {
    sops.age.sshKeyPaths = [ "/root/id_thelessnas" ];
  };

  configurations.nixos.thelessone = {
    sops.age.sshKeyPaths = [ "/root/id_thelessone" ];
  };

  modules.nixos.server = {
    imports = [ config.modules.nixos.sops ];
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

  configurations.home."hana@sumire" = {
    imports = [ config.modules.home.sops ];
  };

  configurations.home."hana@tubaki" = {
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
