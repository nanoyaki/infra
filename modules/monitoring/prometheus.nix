{ config, ... }:

{
  modules.nixos.monitoring-server = {
    imports = [ config.modules.nixos.prometheus ];
  };

  modules.nixos.prometheus = _: {
    services.prometheus = {
      enable = true;
      port = 9097;
      listenAddress = "127.0.0.1";
      retentionTime = "30d";
    };
  };
}
