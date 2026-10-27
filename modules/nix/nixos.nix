{
  self,
  inputs,
  lib,
  config,
  moduleLocation,
  ...
}:

let
  inherit (lib)
    mkOption
    types
    mapAttrs
    filterAttrs
    ;
in

{
  options.configurations.nixos = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    apply = mapAttrs (
      hostName: module:

      inputs.nixpkgs.lib.nixosSystem {
        modules = [
          module
          { networking = { inherit hostName; }; }
        ];
      }
    );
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
    flake.nixosConfigurations = config.configurations.nixos;

    perSystem =
      { system, ... }:

      {
        legacyPackages.nixosPackages = mapAttrs (_host: cfg: cfg.config.system.build.toplevel) (
          filterAttrs (_host: cfg: cfg.config.nixpkgs.hostPlatform.system == system) self.nixosConfigurations
        );
      };
  };
}
