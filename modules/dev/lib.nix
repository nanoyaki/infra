{
  inputs,
  lib,
  config,
  ...
}:

let
  inherit (lib)
    mkOptionType
    isFunction
    mergeOneOption
    mkOption
    types
    composeManyExtensions
    ;

  overlayType = mkOptionType {
    name = "nixpkgs-overlay";
    description = "nixpkgs overlay";
    check = isFunction;
    merge = mergeOneOption;
  };
in

{
  options.lib.overlays = mkOption {
    type = types.listOf overlayType;
    apply = composeManyExtensions;
    default = [ ];
  };

  config = {
    lib.overlays = [
      (
        final: prev:

        let
          inherit (final)
            splitString
            optionalAttrs
            hasAttrByPath
            mkIf
            getAttrFromPath
            ;
        in

        {
          inf.ifOption =
            { options, config }:
            pathStr: content:
            let
              path = splitString "." pathStr;
            in
            optionalAttrs (hasAttrByPath path options) (mkIf (getAttrFromPath path config) content);
        }
      )
    ];

    flake.lib = inputs.nixpkgs.lib.extend (config.lib.overlays);
  };
}
