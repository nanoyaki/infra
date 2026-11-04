# { config, ... }:

{
  # configurations.nixos.sentinel = {
  #   imports = [ config.modules.nixos.monitoring-node ];
  # };

  modules.nixos.monitoring-node = {
    services.prometheus.exporters.node = {
      enable = true;
      port = 9100;
      enabledCollectors = [
        "systemd"
        "processes"
      ];
    };
  };

  modules.nixos.tailscale =
    { lib, config, ... }:

    let
      inherit (lib) mkIf;
    in

    {
      config = mkIf config.services.prometheus.exporters.node.enable {
        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 9100 ];
      };
    };
}
