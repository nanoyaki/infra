{ config, ... }:

{
  configurations.nixos.sentinel = {
    sops.secrets.ssh_host_ed25519_key.path = "/etc/ssh/ssh_host_ed25519_key";
    sops.secrets.ssh_host_ed25519_key.sopsFile = ./secrets.yaml;
  };

  modules.nixos.server = {
    imports = [ config.modules.nixos.openssh ];
  };

  modules.nixos.openssh =
    { pkgs, ... }:

    {
      services.openssh = {
        enable = true;
        openFirewall = true;
        startWhenNeeded = true;

        settings = {
          PermitRootLogin = "prohibit-password";
          PasswordAuthentication = false;
          KexAlgorithms = [
            "mlkem768x25519-sha256"
            "sntrup761x25519-sha512"
            "sntrup761x25519-sha512@openssh.com"
          ];
        };
      };

      systemd.services.sshd.unitConfig.DefaultDependencies = false;
      systemd.services.sshd.serviceConfig.Restart = "always";

      users.users.root.openssh.authorizedKeys.keys = [
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIGTdis9sEaWC/dHRq6a5sTrcBQmQuDQ+OxzJQuhnx/daAAAABHNzaDo= id_nadesiko"
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIFRFwcPIHwwoaGk+SOQITBgdWZoLsBuYnwpiWJcf78uzAAAAC3NzaDpkZWZhdWx0 id_hasu"
      ];

      programs.ssh = {
        startAgent = true;
        agentTimeout = "1h";
        askPassword = pkgs.openssh-askpass.outPath;
        extraConfig = ''
          AddKeysToAgent yes
        '';
      };
    };
}
