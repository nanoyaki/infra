{ config, ... }:

{
  configurations.nixos.thelessnas = {
    imports = [ config.modules.nixos.zfs ];
    boot.zfs.extraPools = [ "moon" ];
  };

  modules.nixos.zfs =
    {
      config,
      lib,
      pkgs,
      ...
    }:

    let
      inherit (lib)
        filterAttrs
        match
        tryEval
        last
        sort
        versionOlder
        mkForce
        mkDefault
        ;

      zfsCompatibleKernelPackages = filterAttrs (
        name: kernelPackages:
        (match "linux_[0-9]+_[0-9]+" name) != null
        && (tryEval kernelPackages).success
        && (!kernelPackages.${config.boot.zfs.package.kernelModuleAttribute}.meta.broken)
      ) pkgs.linuxKernel.packages;

      latestKernelPackage = last (
        sort (a: b: versionOlder a.kernel.version b.kernel.version) (
          builtins.attrValues zfsCompatibleKernelPackages
        )
      );
    in

    {
      boot = {
        kernelPackages = mkForce latestKernelPackage;
        supportedFilesystems.zfs = true;
        zfs.forceImportRoot = mkDefault false;
      };

      services.zfs.autoScrub.enable = true;
    };
}
