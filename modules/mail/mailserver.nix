{
  inputs,
  config,
  ...
}:

{
  flake-file.inputs.snm.url = "gitlab:simple-nixos-mailserver/nixos-mailserver";

  modules.nixos.mail = {
    imports = [ config.modules.nixos.mailserver ];
  };

  modules.nixos.mailserver = {
    imports = [ inputs.snm.nixosModules.mailserver ];

    mailserver = {
      enable = true;
      stateVersion = 5;

      dkim.enable = true;
      dkim.defaults = {
        selector = "mail";
        # FIXME: I've had problems with ed25519 for some reason...
        # will revisit and fix in the future!
        keyType = "rsa";
        keyLength = 4096;
      };

      dmarcReporting.enable = true;
      tlsrpt.enable = true;

      # SSL Imap only!
      enableImap = false;
      enableImapSsl = true;

      # Disable POP3
      enablePop3 = false;
      enablePop3Ssl = false;

      mailboxes = {
        # Outgoing
        Drafts.auto = "subscribe";
        Drafts.special_use = "\\Drafts";

        Sent.auto = "subscribe";
        Sent.special_use = "\\Sent";

        # Incoming
        Archive.auto = "subscribe";
        Archive.special_use = "\\Archive";

        Important.auto = "subscribe";
        Important.special_use = "\\Flagged";

        Trash = {
          auto = "subscribe";
          special_use = "\\Trash";
          fts_autoindex = false;
        };

        Junk = {
          auto = "subscribe";
          special_use = "\\Junk";
          fts_autoindex = false;
        };
      };
    };

    services.rspamd.locals."multimap.conf".text = ''
      NIXOS_CONFIG_WHITELIST {
        type = "from";
        filter = "email:domain";
        map = "/etc/rspamd/local.d/domain_whitelist.map";
        action = "accept";
        description = "Whitelisted domains in the nixos configuration";
      }
    '';

    services.rspamd.locals."domain_whitelist.map".text = ''
      gryphline.com
      tangled.org
      notifs.tangled.org
    '';
  };

  modules.nixos.sops =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf mkMerge;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable (
          let
            mkDKIMSecret = domain: {
              sopsFile = ./secrets.yaml;
              mode = "400";
              owner = "rspamd";
              group = "rspamd";
              path = "${config.mailserver.dkim.keyDirectory}/${domain}.${config.mailserver.dkim.defaults.selector}.key";
            };
          in

          mkMerge [
            (optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
              mkIf config.domains.serdexmethylpheni-date.enable {
                sops.secrets."dkim/serdexmethylpheni.date" = mkDKIMSecret "serdexmethylpheni.date";
                sops.secrets."mail/no-reply@serdexmethylpheni.date".sopsFile = ./secrets.yaml;

                mailserver.accounts."no-reply@serdexmethylpheni.date".hashedPasswordFile =
                  config.sops.secrets."mail/no-reply@serdexmethylpheni.date".path;
              }
            ))
            (optionalAttrs (options ? domains.nanoyaki-space.enable) (
              mkIf config.domains.nanoyaki-space.enable {
                sops.secrets = {
                  "dkim/nanoyaki.space" = mkDKIMSecret "nanoyaki.space";
                  "mail/abuse@nanoyaki.space".sopsFile = ./secrets.yaml;
                  "mail/meilyne@nanoyaki.space".sopsFile = ./secrets.yaml;
                };

                mailserver.accounts."abuse@nanoyaki.space".hashedPasswordFile =
                  config.sops.secrets."mail/abuse@nanoyaki.space".path;
                mailserver.accounts."meilyne@nanoyaki.space".hashedPasswordFile =
                  config.sops.secrets."mail/meilyne@nanoyaki.space".path;
              }
            ))
            (optionalAttrs (options ? domains.theless-one.enable) (
              mkIf config.domains.theless-one.enable {
                sops.secrets = {
                  "dkim/theless.one" = mkDKIMSecret "theless.one";
                  "mail/no-reply@theless.one".sopsFile = ./secrets.yaml;
                  "mail/thelessone@theless.one".sopsFile = ./secrets.yaml;
                };

                mailserver.accounts."no-reply@theless.one".hashedPasswordFile =
                  config.sops.secrets."mail/no-reply@theless.one".path;
                mailserver.accounts."thelessone@theless.one".hashedPasswordFile =
                  config.sops.secrets."mail/thelessone@theless.one".path;
              }
            ))
            (optionalAttrs (options ? domains.hanakretzer-de.enable) (
              mkIf config.domains.hanakretzer-de.enable {
                sops.secrets."dkim/hanakretzer.de" = mkDKIMSecret "hanakretzer.de";
                sops.secrets."mail/contact@hanakretzer.de".sopsFile = ./secrets.yaml;

                mailserver.accounts."contact@hanakretzer.de".hashedPasswordFile =
                  config.sops.secrets."mail/contact@hanakretzer.de".path;
              }
            ))
            (optionalAttrs (options ? domains.aslija-com.enable) (
              mkIf config.domains.aslija-com.enable {
                sops.secrets = {
                  "dkim/aslija.com" = mkDKIMSecret "aslija.com";
                  "mail/business@aslija.com".sopsFile = ./secrets.yaml;
                  "mail/personal@aslija.com".sopsFile = ./secrets.yaml;
                };

                mailserver.accounts."business@aslija.com".hashedPasswordFile =
                  config.sops.secrets."mail/business@aslija.com".path;
                mailserver.accounts."personal@aslija.com".hashedPasswordFile =
                  config.sops.secrets."mail/personal@aslija.com".path;
              }
            ))
          ]
        )
      );
    };

  modules.nixos.nanoyaki-space =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf optional;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          mailserver = {
            fqdn = "mail.nanoyaki.space";
            x509.useACMEHost = "nanoyaki.space";
            domains = [ "nanoyaki.space" ];

            systemName = "Nanoyaki.Space Mail";
            systemContact = "abuse@nanoyaki.space";

            accounts."meilyne@nanoyaki.space".aliasesRegexp = [ ''/^meilyne(\.|\+).*@nanoyaki\.space$/'' ];
            accounts."abuse@nanoyaki.space".aliases =
              (optional (
                (options ? domains.aslija-com.enable) && config.domains.aslija-com.enable
              ) "abuse@aslija.com")
              ++ (optional (
                (options ? domains.hanakretzer-de.enable) && config.domains.hanakretzer-de.enable
              ) "abuse@hanakretzer.de")
              ++ (optional (
                (options ? domains.theless-one.enable) && config.domains.theless-one.enable
              ) "abuse@theless.one")
              ++ (optional (
                (options ? domains.serdexmethylpheni-date.enable) && config.domains.serdexmethylpheni-date.enable
              ) "abuse@serdexmethylpheni.date");
          };
        }
      );
    };

  modules.nixos.aslija-com =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          mailserver = {
            domains = [ "aslija.com" ];
            accounts."business@aslija.com".aliases = [ "inquiry@aslija.com" ];
            accounts."personal@aslija.com".aliasesRegexp = [ ''/^personal\+.*@aslija\.com$/'' ];
          };
        }
      );
    };

  modules.nixos.hanakretzer-de =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          mailserver.domains = [ "hanakretzer.de" ];
          mailserver.accounts."contact@hanakretzer.de" = {
            aliases = [
              (optionalAttrs (options ? domains.nanoyaki-space.enable) (
                mkIf config.domains.nanoyaki-space.enable "contact@nanoyaki.space"
              ))
              (optionalAttrs (options ? domains.serdexmethylpheni-date.enable) (
                mkIf config.domains.serdexmethylpheni-date.enable "contact@serdexmethylpheni.date"
              ))
            ];

            catchAll = [
              "hanakretzer.de"
              (optionalAttrs (options ? domains.nanoyaki-space.enable) (
                mkIf config.domains.nanoyaki-space.enable "nanoyaki.space"
              ))
            ];

            aliasesRegexp = [
              ''/^.*@hanakretzer\.de$/''
              (optionalAttrs (options ? domains.nanoyaki-space.enable) (
                mkIf config.domains.nanoyaki-space.enable ''/^.*@nanoyaki\.space$/''
              ))
            ];
          };
        }
      );
    };

  modules.nixos.theless-one =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          mailserver.domains = [ "theless.one" ];
          mailserver.accounts."no-reply@theless.one".sendOnly = true;
          mailserver.accounts."thelessone@theless.one".aliases = [
            "thomas@theless.one"
            "contact@theless.one"
          ];
        }
      );
    };

  modules.nixos.serdexmethylpheni-date =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          mailserver.domains = [ "serdexmethylpheni.date" ];
          mailserver.accounts."no-reply@serdexmethylpheni.date".sendOnly = true;
        }
      );
    };

  modules.nixos.networking =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          networking.firewall.allowedTCPPorts = [
            # smtp
            465
            # imap
            993
            # sieve
            4190
          ];
        }
      );
    };

  modules.nixos.fail2ban =
    {
      lib,
      options,
      config,
      ...
    }:

    let
      inherit (lib) optionalAttrs mkIf;
    in

    {
      config = optionalAttrs (options ? mailserver.enable) (
        mkIf config.mailserver.enable {
          services.fail2ban.jails = {
            dovecot.enabled = true;
            dovecot.settings = {
              # block IPs which failed to log-in
              # aggressive mode also blocks aborted connections
              filter = "dovecot[mode=aggressive]";
              action = "nftables-allports";
              maxretry = 5;
            };

            postfix.enabled = true;
            postfix.settings = {
              filter = "postfix[mode=extra]";
              action = "nftables-allports";
              maxretry = 5;
            };
          };
        }
      );
    };

  configurations.dns."nanoyaki.space" = {
    domains."nanoyaki.space" = {
      cname.autoconfig.value = "mail";
      cname.autodiscover.value = "mail";

      cname.imap.value = "mail";
      cname.smtp.value = "mail";

      dkim = [
        {
          selector = "mail";
          keytype = "rsa";
          pubkey = "MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEA1Nfwq2ti9zl8umzXPkIe0vDinilVejz161NeTlwaPjoI27bO2suUJeO3y6uGS8/+WuSxfpoA8Si/lpCPRbEgxtnqn8c9d3NgacJ2ntuHbbgurTa5xHk92LuONIzizBFYVy2Ftb1fBKjqkem95S9uK7NOo9gWOXnYDBYlT0wACCakrv0k2GfPNJudbQFOft0vHC+WydhQFDPuJh9d/Y7YttkRw3dQFwTEo4CLJr6ctguZCr3qf1bjPz9/UIwTVDH9LZse5t0PeHWxiYnkcb40K/L8lJ7d7Lkd40YO3HzwmOpOb/vCUnT7KxUQYjEORLrp58BydR6sJmri80BdmQLtlDu4y9LZp8oBYsipqkUKiV4Rq0psOs4ytjss3NHkFaXnO4aYdjZHSdMJP3WfyxR08QMB70RCHlwvr5R/MIgfyVk89FQsTjNPokVRTSUp8XuFTTg8p9j4nW4Bf7SaFcYOc88GjtdHHQtg1SqDeVZHzUI4Tk23ywDVT0+YWC6r1FPzncYUq/djzDLK+K8NPw7cSInf4bTo+9AHFjWoFM4TOl8xXugS/wZ4HUkUiAQ8CdWxhkpOaEmZYZCzu3kQG0Le1ovYgBzLGZ3PzgFXucN68A4A09Io/RYhNzmsqVbAuU6POY/6hapaNn3sEdFRMIvvtginzfAS7TGSRnARWLplYOsCAwEAAQ==";
        }
      ];

      dmarc = [
        {
          policy = "reject";
          alignmentSPF = "strict";
          alignmentDKIM = "strict";
        }
      ];

      spf = [
        {
          parts = [
            "v=spf1"
            "mx"
            "~all"
          ];
        }
      ];

      mx = [
        {
          subdomain = "@";
          priority = 10;
          value = "mail";
        }
      ];
    };
  };

  configurations.dns."serdexmethylpheni.date" = {
    domains."serdexmethylpheni.date" = {
      cname.mail.value = "mail.nanoyaki.space.";
      cname.imap.value = "mail";
      cname.smtp.value = "mail";
      cname.autoconfig.value = "mail";
      cname.autodiscover.value = "mail";

      mx = [
        {
          subdomain = "@";
          value = "mail.nanoyaki.space.";
          priority = 10;
        }
      ];

      dkim = [
        {
          selector = "mail";
          keytype = "rsa";
          pubkey = "MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEAmJndxp+agpE0SAJnfqQETQV5bJX2mRHEZL3mXfM6HIFlairyYKURUjjej5p4Pfs8obVfV4RpvBFbI5vVnDH0iT7qr6kyXAWMsV6Oylcl5l+A6MbQac+3P3NGKdMxivFZbbWvS1HJGjAjAn/5UQIckOTly88+X0aCBrXjZMvv3axDjZ6QWTZTmv8cNEASNe2Mdlo31ceYriKYxpi45E4X2gkR9NvXgSqpmkE1u6NZ37KZt8bWIaUGQERZe5q1j7NkQyc9V8kYkpD3g29T1m2F3lU9pdXjMO/DUWmNQWxJgkx6s2FQNK/kFF7JavDNbKKBtsJ4iG7zqlV3aXxJPBVqLA/AczqPq6ZOyYSwvGpgVjEouqh2OOKLmoIQIeERrN9zLo+4ngQjPDZMYHWoUov37yUGh4q0jNyYK0e0yfes8fqB5mAwow5xEGJCewY30p1dFT/sLRDDJB9aQydQaAIC1BtmcEuEq+qdw7EoQVXZ1pJF5MymsLtPhAlRMDyjF9i8Bo7BcwNQcCD2Y2fPq0YsyLufDHeEILZqbHfg/b9XaZZ7o8stJ1zGWAzuJyEIW1CNYdFDEB43BSXYNEnGJ2n4qF0uJmDXkMvkYVSHOehZtBsjiiXrKMmNAU0U9l3j8Hgxx/WDMaQxCN5iqvHgTPirhx9s9fG9A2xqWEJXyUkW+UcCAwEAAQ==";
        }
      ];

      dmarc = [
        {
          policy = "reject";
          alignmentSPF = "strict";
          alignmentDKIM = "strict";
        }
      ];

      spf = [
        {
          parts = [
            "v=spf1"
            "mx"
            "~all"
          ];
        }
      ];
    };
  };

  configurations.dns."aslija.com" = {
    domains."aslija.com" = {
      cname.mail.value = "mail.nanoyaki.space.";
      cname.autoconfig.value = "mail";
      cname.autodiscover.value = "mail";

      cname.imap.value = "mail";
      cname.smtp.value = "mail";

      mx = [
        {
          subdomain = "@";
          value = "mail.nanoyaki.space.";
          priority = 10;
        }
      ];

      dkim = [
        {
          selector = "mail";
          pubkey = "MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEAsbyNtrAAUSoTgMeh+VFj+MEpWiSpITSeRrM7A8oC5iBeyVtG6zx4DNQRepSkSY79+dzAH+xaJ4YnZ5qdkeA7MxVGmNxfQbZ3n3lXTmwRwkwslUGxE1gE3pzB92cosoVeCgsiBk8OTdlfcxWv+yPNS2PMJ2KDpidSg8GOPXd6kLhHuoLZ9AZjPXBAgJGJ/dfQBKYHlaNYcXdEokjzJ8x1KPOmaph+0dOX5adI4dAXyuIUAuZ0+MGBd0RscziLWzwPSPqwtD9CmZnGwax89kSkOEm28avv4hbzxco5RlCqeg5zi5pdwxz1j96cFxAt+pfKXVijnu7BMceRqCcFEOKRzvGBCdgNIj3lpmqj12Qtezfvk+HsADjwlhmelIncw34ZJ8zeNfRpXJ1WZSzViByU1+rlknptvrXQrrkaowwq8a7063i7R3APWsoigpIZ+5W6yAziEsHdldJRnJfEirNCA+5mGSvvTOIKn3VFAe2GLKN7CQNfd7jwM+Rs0QHl5UkNp4iUD1BqCYbB4W/7vhdIldE4Q+IvH5WKkQlfH0DI/ecFfyzaBApXU8vBngxHq2BCPbojhd4/eb1ky9bsl3tKxa8tORF7H5t39qvzRcmqFRnvXf3/5IkoGvLqfFlQWlGgO/e4lwdYJuMCmbmJGDlVSJlMtCjnUt9EqMra2FL8hTcCAwEAAQ==";
          keytype = "rsa";
        }
      ];

      dmarc = [
        {
          policy = "reject";
          alignmentSPF = "strict";
          alignmentDKIM = "strict";
        }
      ];

      spf = [
        {
          parts = [
            "v=spf1"
            "mx"
            "~all"
          ];
        }
      ];
    };
  };

  configurations.dns."hanakretzer.de" = {
    domains."hanakretzer.de" = {
      cname.de02.value = "mail.nanoyaki.space.";
      cname.mail.value = "mail.nanoyaki.space.";
      cname.autoconfig.value = "mail";
      cname.autodiscover.value = "mail";

      cname.imap.value = "mail";
      cname.smtp.value = "mail";

      mx = [
        {
          subdomain = "@";
          value = "mail.nanoyaki.space.";
          priority = 10;
        }
      ];

      dkim = [
        {
          selector = "mail";
          pubkey = "MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEA2B9qdqjfjt2rRjvSZAfW8OusCAd86cCqtDBPI4Txu1lBbHeNVpheFfifYv1S0i7cb7AAN7UIITbz1UlM7lM5uQKjRoVKqlxypHMs2nbJLOpZKVEwZ/eu/e5guDqbLmwcUZ4FkoGbFsDXw+s64SaWfaSkNpMBxX49HI3dPtgTZahxDLrx1t+8t5kVw+/u0W7YvSN0auEkaa6pCZrPZk7bDce0/OVHY/GsUzzo1X9jPRAWXwsXs/14N+5hXX6z5REau4lubwoY20ENV0My5uT7GsnnYnXPAtG9s2UgJgbQuTmRl/qXUYGgP6XU+SpUa4fanYptq/Kqdl+gepyu/uhVX2x9aLzYk808vRbbK6McHcX7rtekWSaqxs8BUx37/8clmftpaZx1iPjOHtmmD11Z8I4Njo8I4rG+92SRIfDAIeaxyWQnV3v2HMYRKlLqTHXDiq51jud89nrpciE0YUGywxgWjH4R2f68xRVhxPxc/nDTUub19pMggQKsHSUedIuypYgbPTwonnMivKy/k44ls9yZ3HwzUVs8XRaf+ubyBoqWp2BlKugkXWRBid+FASZXqug/kghCJSv37ff9kDc9mdmGm212FQvg6Jc08WNtpe9ZuXMaSn1p7fpgAJp6AEHsaaRUgDjBSPqL/zQtPLWLol/ZlMohLRyjd2YJZ1aAdikCAwEAAQ==";
          keytype = "rsa";
        }
      ];

      dmarc = [
        {
          policy = "reject";
          alignmentSPF = "strict";
          alignmentDKIM = "strict";
        }
      ];

      spf = [
        {
          parts = [
            "v=spf1"
            "mx"
            "~all"
          ];
        }
      ];
    };
  };

  configurations.dns."theless.one" = {
    domains."theless.one" = {
      cname.mail.value = "mail.nanoyaki.space.";
      cname.autoconfig.value = "mail";
      cname.autodiscover.value = "mail";
      cname.de03.value = "mail.nanoyaki.space.";

      cname.imap.value = "mail";
      cname.smtp.value = "mail";

      mx = [
        {
          subdomain = "@";
          value = "mail.nanoyaki.space.";
          priority = 10;
        }
      ];

      dkim = [
        {
          selector = "mail";
          pubkey = "MIICIjANBgkqhkiG9w0BAQEFAAOCAg8AMIICCgKCAgEA5MWwG7Tlj67eoXUI7X9tV5XSovkBP0KiFth/j+8UgceH8Oa9sM2bMqBWHnDBJh+FBEavLchthChN/e/6tPqksdf7uWU/vxs2H/bamteS0THwfQ7cA5P95ZDh5xWRJq1ixurxuI0mDqsngoFE/b0nzpuB9rJDUTV5nhAcXlyaGV/I8HS+8G89ZWQM9tygbAwru cj7qu3fl8dEDesqXhJAZ2DWAokRELDhq69EdUQ0WalLeGqVAR5o0NuSZmN4mETfxKUim/9kgle2gQV1Q58ymZELj3fCURjrfFvzgCs8+DVSbvVjnzx9x/mlQe40xRL2AGKDulQL1UXjuEDbY6nTs9/Sp5L3EAZZtInmfJJpCq42fGN+jfMN5wbTfGKCPmSdLd+BphAz2JgP7UfI67nfnfS1W6ENkSvmCeTK8v/PXH5GaIevuFaZK40iDVyNvbao X5USTaFCF09mpncWwpCQFPjOmr+rblGheO+sSRYgyd9ImDAf8uhX7dtW6DqNc7CwaeUoNw6d5b14jv7VLmcYAXmqnpszqNONf0fx/LxTGLdsZPzFgrIbXP3q8zQSpJJxDr2yK/phA5D3Hp5TQjrtuUxltIhQDQARb6iRY+e2XFbEC8yZiT0RQ3HwPc5GQURVsRxJfZtZ1U51HxbcO3qm6x9XgnJuqHXwin1W5Xo68UcCAwEAAQ==";
          keytype = "rsa";
        }
      ];

      dmarc = [
        {
          policy = "reject";
          alignmentSPF = "strict";
          alignmentDKIM = "strict";
        }
      ];

      spf = [
        {
          parts = [
            "v=spf1"
            "mx"
            "~all"
          ];
        }
      ];
    };
  };
}
