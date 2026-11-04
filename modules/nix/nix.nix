{
  inputs,
  self,
  config,
  ...
}:

{
  flake-file.inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
  flake-file.inputs.nix-index-database.url = "github:nix-community/nix-index-database";

  modules.nixos.server = {
    imports = [ config.modules.nixos.nix ];
  };

  modules.nixos.nix =
    {
      lib,
      pkgs,
      config,
      ...
    }:

    let
      inherit (lib) mkOption types unique;
    in

    {
      imports = [ inputs.nix-index-database.nixosModules.default ];

      options.nixpkgs.allowUnfreePkgNames = mkOption {
        type = types.listOf types.str;
        default = [ ];
        apply = unique;
        description = ''
          Unfree packages allow the installation of
        '';
      };

      config = {
        nixpkgs.config.allowUnfreePredicate =
          pkg: builtins.elem (lib.getName pkg) config.nixpkgs.allowUnfreePkgNames;

        nix.package = pkgs.nixVersions.latest;
        nix.settings = {
          extra-substituters = [ "https://nix-community.cachix.org" ];
          extra-trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          ];

          auto-optimise-store = true;
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          trusted-users = [
            "root"
            "@wheel"
          ];

          nix-path = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;
        };

        nix.registry = lib.mapAttrs (_: input: { flake = input; }) inputs;

        nix.optimise = {
          automatic = true;
          dates = "daily";
          randomizedDelaySec = "15min";
          persistent = true;
        };

        programs.nix-index = {
          enable = true;
          enableZshIntegration = true;
        };

        programs.nix-index-database = {
          enable = true;
          comma.enable = true;
        };

        programs.nh.enable = true;
        programs.nh.clean = {
          enable = true;
          dates = "weekly";
          extraArgs = "--keep 7 --keep-since 14d";
        };

        programs.git.enable = true;
        programs.git.lfs.enable = true;
      };
    };

  configurations.home."hana@sentinel" = {
    imports = [ config.modules.home.nix ];
  };

  configurations.home."hana@sumire" = {
    imports = [ config.modules.home.nix ];
  };

  configurations.home."hana@tubaki" = {
    imports = [ config.modules.home.nix ];
  };

  modules.home.nix = {
    programs.git.enable = true;
    programs.git.lfs.enable = true;
  };

  perSystem =
    { system, ... }:

    let
      inherit (inputs.nixpkgs) lib;
      inherit (lib) getName concatLists mapAttrsToList;
    in

    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfreePredicate =
          pkg:

          builtins.elem (getName pkg) (
            concatLists (
              mapAttrsToList (
                _hostname: host: host.config.nixpkgs.allowUnfreePkgNames or [ ]
              ) self.nixosConfigurations
            )
          );
      };
    };
}
