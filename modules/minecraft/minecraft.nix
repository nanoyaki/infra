{
  inputs,
  self,
  config,
  ...
}:

{
  flake-file.inputs.nix-minecraft.url = "github:Infinidoge/nix-minecraft";

  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.minecraft ];
  };

  modules.nixos.minecraft =
    { lib, ... }:

    let
      inherit (lib) mkDefault;
    in

    {
      imports = [ inputs.nix-minecraft.nixosModules.minecraft-servers ];

      config.services.minecraft-servers = {
        enable = true;
        eula = true;
        dataDir = mkDefault "/var/lib/minecraft";
      };
    };

  modules.nixos.sops =
    {
      lib,
      pkgs,
      options,
      config,
      ...
    }:

    let
      inherit (lib)
        mkIf
        mkOption
        mapAttrs
        hasInfix
        replaceString
        ;

      format = pkgs.formats.keyValue { };
    in

    {
      options.services.minecraft-servers.secrets = mkOption {
        type = format.type;
        default = { };
        apply = mapAttrs (_: value: if hasInfix "'" value then replaceString "'" "\\'" value else value);
      };

      config = lib.optionalAttrs (options ? services.minecraft-servers.enable) (
        mkIf
          (
            config.services.minecraft-servers.enable or false
            && config.services.minecraft-servers.secrets != { }
          )
          {
            sops.secrets."minecraft.env".sopsFile = ./secrets.yaml;
            sops.secrets."minecraft.env".file =
              format.generate "minecraft.env.tpl" config.services.minecraft-servers.secrets;

            services.minecraft-servers.environmentFile = config.sops.secrets."minecraft.env".path;
          }
      );
    };

  modules.nixos.nix =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) mkIf;
    in

    {
      config = lib.optionalAttrs (options ? services.minecraft-servers) (
        mkIf (config.services.minecraft-servers.enable or false) {
          nixpkgs.overlays = [
            inputs.nix-minecraft.overlays.default
            self.overlays.thelessone-minecraft-logomark
          ];
        }
      );
    };

  perSystem =
    { pkgs, ... }:

    {
      packages.thelessone-minecraft-logomark = pkgs.callPackage (
        {
          runCommand,
          imagemagick,
          fetchurl,
        }:

        runCommand "thelessone-minecraft-logomark"
          {
            nativeBuildInputs = [ imagemagick ];
            env.original =
              (fetchurl {
                url = "https://git.theless.one/marumarukyun/Theless.one-branding/raw/commit/5f39d64a4070648449fad4c385b9532939cd36e6/svg/thelessone-filled-rainbow.svg";
                hash = "sha256-4QUo+nY8JOP5UGR9h/oQBCQH0AH5FO6a77FJZ+tyPlw=";
              }).outPath;
          }
          ''
            mkdir -p $out
            magick \
              -background none \
              "$original" \
              -trim \
              -resize 64x64 \
              -gravity center \
              -extent 64x64 \
              $out/icon.png
          ''
      ) { };
    };

  overlays.thelessone-minecraft-logomark =
    { config, ... }:

    {
      inherit (config.packages)
        thelessone-minecraft-logomark
        ;
    };
}
