# { config, ... }:

{
  #   configurations.nixos.sentinel = {
  #     imports = [ config.modules.nixos.monitoring-server ];
  #
  #     services.prometheus.scrapeConfigs = [
  #       {
  #         job_name = "nodes";
  #         scrape_interval = "15s";
  #         static_configs = [
  #           {
  #             targets = [ "localhost:9100" ];
  #             labels.instance = "sentinel";
  #           }
  #           {
  #             targets = [ "100.64.0.2:9100" ];
  #             labels.instance = "thelessone";
  #           }
  #           {
  #             targets = [ "mail.nanoyaki.space:9100" ];
  #             labels.instance = "tubaki";
  #           }
  #           {
  #             targets = [ "serdexmethylpheni.date:9100" ];
  #             labels.instance = "sumire";
  #           }
  #         ];
  #       }
  #     ];
  #   };

  modules.nixos.monitoring-server = { };
}
