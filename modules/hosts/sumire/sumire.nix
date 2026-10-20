{
  configurations.nixos.sumire = {
    hardware.facter.reportPath = ./facter.json;
    system.stateVersion = "26.11";
  };
}
