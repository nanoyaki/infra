{
  modules.nixos.caddy = {
    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    services.caddy = {
      enable = true;
      enableReload = true;
      email = "contact@nanoyaki.space";

      logFormat = ''
        format console
      '';

      extraConfig = ''
        (default_error_handler) {
          handle_errors {
            respond "{err.status_code} - {err.message}"
          }
        }
      '';
    };
  };

  modules.nixos.acme = {

  };
}
