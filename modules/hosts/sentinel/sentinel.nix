{
  configurations.nixos.sentinel = {
    hardware.facter.reportPath = ./facter.json;
    system.stateVersion = "26.05";
  };
}
