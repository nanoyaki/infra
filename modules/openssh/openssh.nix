{ config, ... }:

{
  modules.nixos.server = {
    imports = [ config.modules.nixos.openssh ];
  };

  modules.nixos.openssh =
    { lib, pkgs, ... }:

    {
      services.openssh = {
        enable = true;
        openFirewall = true;
        startWhenNeeded = true;

        generateHostKeys = true;
        hostKeys = [
          {
            type = "mldsa44-ed25519";
            path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
          }
        ];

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

      users.users.root.openssh.authorizedKeys.keys = [
        "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAKUsk5nVtrv5mEytimlVzDjX2scRyE1tnwmNrhaHvCDpGBl6rDYKaURN/BFKA6cLecveEemk3ANweogImYmMfwVdLLqerBVuJF3AYc6bLXB9v+pkL9wEznrB62Lkll0d6328sckbnDD9Dex8+e2OSkcNQKfSruyBRHSEQfXg3hPzeEQ4+nzKpFsGIKJ+cSyFAMgbppomSYawOU1yYQjo0CuFOv6d/ZATuLdT4ZiEmLnUPx6pRzdBKxd7Eght1MkdmPpS3tylFavmdbyaRlzaOw+7i4zIEGpQ3CIN5STa1o+8KKtZAC9L/nRw9vmlZQBsJYMxKACVLQ6fu0uugpyUb+Qe2UWmFzgXmUaZL/EldDV9RfS/30pkF1VoKTwtQPCgSOJO7O+jqj832yOuxzTRojJ+m/rWvSzl9JnD6ji0JH4xfpaMe4QDSYLD9d2VXHHVIQoLrncxafVxIyGnJ8bvYYEKPQk5apTIgQvAgJvKcO+9FI3ceiVcOMy188FcU9I5dezC9Xx4mlANcw5f+n1chUU3jfIQOH2NRSP5tztK9HoTWVO97yxjzYkXkiLqjauBZqAz2BjX7sXmWyUbD821xmhhKL9Zves6mgFiyCMSlWiDi24ZA0DudKB7piUOfwmOdujnNO3owIXgC+/Sx25aJwThZZ7gbtgKyaFPogeQO+EUzhAWVHxydbx+bz+gEEbu4c0VgBhAEguHWCSMVAfO2J/Tg5uRsLcWNGD0hsTsvamIW4jAIreeq3jsrr10MG7Khh5FN1CnxBldaGBcS+IUoRFZ0w36MCi50RXLy22wusvOhRZ0YAvlfRGqxdBuonQdybREH7YN0OKLwBszBaQuIzHfluysrQaIpb3vExNWaX74oOnOEeCtQTJAhf8Hsf9eChFbgPmcJxaoAwla5sJig8Rl3+QXnqoWOJ8Bi226dEOGwvXhpRmy30rb+EeTOVvzKUSmQrMw0xy+6WuNbeUDIQ9OKaXlPqTOj6QFpItmk8gDzl8nS7otLYN6r9GSqNbYmZQXksTyaIp1VH9f+ly9CMAfP1F8Cg3QU4dczyRPzZO07GZ9Li4MYY8k9h088emquksNYOjzSd+74c01/wnDPIm5Ly0hwttUyy70Wm9YJ7uG25JVKQpBzgcEzTA4AhWd08maxicRwgU5HZSa1MLtfnnBodKhiCl//ZMG6XYwufG2YCoCdqzU2FH1o7DScdsTxF06617HQcsAjE96PC9HoVLmxwdUQP+RrbM0pffEYkSMk9fyteSbDftNv9RgeOUlvdoEx3uFWEMuhzT/1BzUB0bUv0M37DZ9rgXUCtJFRYeTFRRdY16itQLKTIZnPTpOwrW1MnlXXKVGq+FkwWL20qKeM31iPgbBMF41FFARAhKtJJshONRbG9uqUeOVlY2DuXbtqzV/bnrE38dp42a1C8yPUC6T/q4ogiyKoCJjvTJSx3wKbqJpX104oBp8n1+oel917TbtJvZgGE116gdbqeRTGcLbhnircsQwqP85UGxOhk9zX5NeG/ZXYMHdKX/+idK9flIkKpe1ZvSPSwjvNSDgOaFTIbto3uveGlscbMjlXkCxC38GvkUxezi5PZdAioBk7HqIyVhzjn0/I6DkS37+SX7dqZUY/3HKhMCVUgJoTOLEWBduTj2gKn58qXm4tGqnVfxS46ha4dPOa+0zWq3rC7cdnWNic6Paf7Edadz3+jc/I2kHvquPe0K4kbR3WjU0gyOLISJPnqhnxRKqw2kwrivunYApUK+YT5L3p/R0eQFHKMtYP9OrPMnKu4lKi nanoyaki"
        # Not sure for how long i should keep these here
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIGTdis9sEaWC/dHRq6a5sTrcBQmQuDQ+OxzJQuhnx/daAAAABHNzaDo= id_nadesiko"
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIFRFwcPIHwwoaGk+SOQITBgdWZoLsBuYnwpiWJcf78uzAAAAC3NzaDpkZWZhdWx0 id_hasu"
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIHp/DG/WYdgRtsTUCnl3grYuChp4mRD7coe7QWvZ2f1YAAAABHNzaDo= id_rairakku"
      ];

      programs.ssh = {
        startAgent = true;
        agentTimeout = "1h";
        askPassword = lib.getExe pkgs.openssh-askpass;
        extraConfig = ''
          AddKeysToAgent yes
        '';
      };
    };
}
