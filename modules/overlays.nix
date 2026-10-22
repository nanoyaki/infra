{
  lib,
  withSystem,
  config,
  ...
}:

let
  inherit (lib) mkOption types mapAttrs;

  overlayType = lib.mkOptionType {
    name = "nixpkgs-overlay";
    description = "nixpkgs overlay";
    check = lib.isFunction;
    merge = lib.mergeOneOption;
  };
in

{
  options.overlays = mkOption {
    type = types.lazyAttrsOf overlayType;
    apply = mapAttrs (
      _: overlay: final: prev:

      withSystem prev.stdenv.hostPlatform.system (overlay final prev)
    );
    default = { };
  };

  config.flake.overlays = config.overlays;
}
