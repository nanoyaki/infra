{ inputs, config, ... }:

{
  flake-file.inputs.nixos-hardware.url = "github:NixOS/nixos-hardware";

  configurations.nixos.thelessone = {
    imports = [ config.modules.nixos.arc-b580 ];
  };

  modules.nixos.arc-b580 =
    { lib, ... }:

    let
      inherit (lib) mkForce;
    in

    {
      imports = [ inputs.nixos-hardware.nixosModules.common-gpu-intel ];

      boot.kernelModules = [ "xe" ];
      boot.blacklistedKernelModules = [
        "nouveau"
        # integrated gpu
        "amdgpu"
        "i915"
      ];

      boot.extraModprobeConfig = ''
        options xe force_probe=6021
      '';

      hardware.graphics = {
        enable = mkForce true;
        enable32Bit = mkForce true;
      };

      hardware.intelgpu = {
        driver = "xe";
        loadInInitrd = true;
        enableHybridCodec = true;

        # OpenCL
        computeRuntime = "default";
        vaapiDriver = null; # use vaapi and media driver
      };

      services.xserver.videoDrivers = [ "modesetting" ];
    };
}
