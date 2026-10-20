{
  self,
  inputs,
  lib,
  config,
  moduleLocation,
  ...
}:

let
  inherit (lib) mkOption types mapAttrs;
in

{
  options.configurations.nixos = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    default = { };
  };

  options.modules.nixos = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    apply = mapAttrs (
      name: module: {
        _class = "nixos";
        _file = "${toString moduleLocation}#modules.nixos.${name}";
        imports = [ module ];
      }
    );
    default = { };
  };

  config = {
    flake.nixosConfigurations = lib.mapAttrs (
      hostName: module:

      inputs.nixpkgs.lib.nixosSystem {
        modules = [
          module
          { networking = { inherit hostName; }; }
        ];
      }
    ) config.configurations.nixos;

    perSystem =
      {
        lib,
        system,
        ...
      }:

      let
        inherit (lib) filterAttrs;
      in

      {
        legacyPackages.nixosPackages = mapAttrs (_host: cfg: cfg.config.system.build.toplevel) (
          filterAttrs (_host: cfg: cfg.config.nixpkgs.hostPlatform.system == system) self.nixosConfigurations
        );
      };
  };
}
