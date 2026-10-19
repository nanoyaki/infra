{ config, ... }:

{
  configurations.nixos.sentinel = {
    imports = [ config.modules.nixos.coredns ];
  };

  modules.nixos.coredns =
    { lib, config, ... }:

    let
      inherit (lib)
        mkOption
        types
        mapAttrsToList
        concatLines
        ;

      cfg = config.services.coredns.tailnetHosts;
    in

    {
      options.services.coredns.tailnetHosts = mkOption {
        type = types.attrsOf (
          types.submodule {
            options.ipv4 = mkOption {
              type = types.strMatching "^100\.64\.[0-9]+.[0-9]+$";
            };

            options.ipv6 = mkOption {
              type = types.strMatching "^fd7a:115c:a1e0:.+$";
            };
          }
        );
        default = { };
      };

      config.services.coredns = {
        enable = true;
        extraArgs = [ "-dns.port=53" ];
        config = ''
          theless.one {
            bind 0.0.0.0 :: {
              except 85.215.152.236 2a01:239:454:9300::1
            }

            hosts {
              ${concatLines (
                mapAttrsToList (name: cfg: ''
                  ${cfg.ipv4}  ${name}
                  ${cfg.ipv6}  ${name}
                '') cfg
              )}
              fallthrough
            }

            forward . 2620:fe::fe 2620:fe::9 9.9.9.9 149.112.112.112 {
              tls_servername dns.quad9.net
              health_check 5s
            }

            log
            errors
          }

          . {
            bind 0.0.0.0 :: {
              except 85.215.152.236 2a01:239:454:9300::1
            }

            forward . 2620:fe::fe 2620:fe::9 9.9.9.9 149.112.112.112 {
              tls_servername dns.quad9.net
              health_check 5s
            }

            cache 300
            log
            errors
          }
        '';
      };
    };
}
