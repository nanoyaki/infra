{
  lib,
  moduleLocation,
  config,
  ...
}:

let
  inherit (lib)
    mkOption
    types
    mapAttrs
    evalModules
    ;
in

{
  options.configurations.dns = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    default = { };
  };

  options.modules.dns = mkOption {
    type = types.lazyAttrsOf types.deferredModule;
    apply = mapAttrs (
      name: module: {
        _class = "dns";
        _file = "${toString moduleLocation}#modules.dns.${name}";
        imports = [ module ];
      }
    );
    default = { };
  };

  config = {
    lib.overlays = [
      (
        final: prev:

        let
          inherit (final.dnscontrol)
            coerceTtl
            coerceRecordList
            mkMailRecord
            mkA
            mkAAAA
            mkSPF
            mkSRV
            mkCNAME
            mkALIAS
            mkURL
            mkURL301
            mkDKIM
            mkDMARC
            mkTXT
            mkMX
            ;
          inherit (builtins)
            attrValues
            toJSON
            isInt
            attrNames
            ;
          inherit (final)
            foldl'
            toUpper
            optionalString
            concatStringsSep
            filterAttrs
            mapAttrs
            replaceString
            mapAttrs'
            ;
        in

        {
          dnscontrol = {
            mkDomainValues =
              domains: attr: fn:
              attrValues (
                foldl' (
                  acc: entry:

                  let
                    value = entry.${attr};
                  in

                  if acc ? ${value} then acc else acc // { ${value} = fn value; }
                ) { } (attrValues domains)
              );

            mkProvider =
              provider:

              "var DSP_${
                toUpper (replaceString "-" "_" provider)
              } = NewDnsProvider(\"${replaceString "-" "_" provider}\");";
            mkRegistrar =
              registrar:

              "var REG_${toUpper (replaceString "-" "_" registrar)} = NewRegistrar(\"${
                replaceString "-" "_" registrar
              }\");";

            coerceRecordList =
              fn: records: map (record: fn ({ subdomain = record; } // records.${record})) (attrNames records);
            coerceTtl =
              value:
              optionalString (value != null) ", TTL(${if isInt value then toString value else "${value}"})";
            mkA = a: ''A("${a.subdomain}", IP("${a.address}")${coerceTtl a.ttl})'';
            mkAAAA = aaaa: ''AAAA("${aaaa.subdomain}", "${aaaa.address}"${coerceTtl aaaa.ttl})'';
            mkMX = mx: ''MX("${mx.subdomain}", ${toString mx.priority}, "${mx.value}"${coerceTtl mx.ttl})'';
            mkCNAME = cname: ''CNAME("${cname.subdomain}", "${cname.value}"${coerceTtl cname.ttl})'';
            mkURL = url: ''URL("${url.subdomain}", "${url.target}"${coerceTtl url.ttl})'';
            mkURL301 = url301: ''URL301("${url301.subdomain}", "${url301.target}"${coerceTtl url301.ttl})'';
            mkALIAS = alias: ''ALIAS("${alias.subdomain}", "${alias.value}"${coerceTtl alias.ttl})'';
            mkSRV =
              srv:
              ''SRV("_${srv.service}._${srv.protocol}${
                optionalString (srv.subdomain != null) ".${srv.subdomain}"
              }", ${toString srv.priority}, ${toString srv.weight}, ${toString srv.port}, "${toString srv.target}")'';
            mkTXT = txt: ''TXT("${txt.subdomain}", "${txt.value}"${coerceTtl txt.ttl})'';
            mkMailRecord =
              record: fn:
              let
                options = filterAttrs (_: value: value != null && value != [ ]) (
                  removeAttrs record [ "recordTtl" ]
                );
              in
              fn "${toJSON options}${coerceTtl record.recordTtl}";
            mkDKIM = dkim: mkMailRecord dkim (options: "DKIM_BUILDER(${options})");
            mkSPF = spf: mkMailRecord spf (options: "SPF_BUILDER(${options})");
            mkDMARC = dmarc: mkMailRecord dmarc (options: "DMARC_BUILDER(${options})");

            mkEntry =
              name: entry:

              let
                args = concatStringsSep ",\n  " (
                  [ ''DefaultTTL("${entry.defaultTtl}")'' ]
                  ++ (coerceRecordList mkA entry.a)
                  ++ (coerceRecordList mkAAAA entry.aaaa)
                  ++ (map mkMX entry.mx)
                  ++ (coerceRecordList mkCNAME entry.cname)
                  ++ (coerceRecordList mkALIAS entry.alias)
                  ++ (coerceRecordList mkURL entry.url)
                  ++ (coerceRecordList mkURL301 entry.url301)
                  ++ (map mkSRV entry.srv)
                  ++ (map mkDKIM entry.dkim)
                  ++ (map mkDMARC entry.dmarc)
                  ++ (map mkSPF entry.spf)
                  ++ (map mkTXT entry.txt)
                );
              in

              ''''\nD("${name}", REG_${toUpper (replaceString "-" "_" entry.registrar)}, DnsProvider(DSP_${
                toUpper (replaceString "-" "_" entry.provider)
              }),''\n  ${args}''\n);'';

            mkCredsJson =
              credentials:

              toJSON (
                mapAttrs' (name: endpoint: {
                  name = replaceString "-" "_" name;
                  # Make sure to prefix the value and uppercase the type
                  value = {
                    TYPE = toUpper endpoint.type;
                  }
                  // (mapAttrs (_: value: "$" + value) (removeAttrs endpoint [ "type" ]));
                }) credentials
              );
          };
        }
      )
    ];

    modules.dns.base =
      {
        lib,
        ...
      }:

      let
        inherit (lib)
          mkOption
          types
          ;

        ipv6Regex = "(([0-9a-fA-F]{1,4}:){7,7}[0-9a-fA-F]{1,4}|([0-9a-fA-F]{1,4}:){1,7}:|([0-9a-fA-F]{1,4}:){1,6}:[0-9a-fA-F]{1,4}|([0-9a-fA-F]{1,4}:){1,5}(:[0-9a-fA-F]{1,4}){1,2}|([0-9a-fA-F]{1,4}:){1,4}(:[0-9a-fA-F]{1,4}){1,3}|([0-9a-fA-F]{1,4}:){1,3}(:[0-9a-fA-F]{1,4}){1,4}|([0-9a-fA-F]{1,4}:){1,2}(:[0-9a-fA-F]{1,4}){1,5}|[0-9a-fA-F]{1,4}:((:[0-9a-fA-F]{1,4}){1,6})|:((:[0-9a-fA-F]{1,4}){1,7}|:))";
        ipv4Regex = ''((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)'';
        mxRegex = ''([^.]+|.*\.)'';
        cnameRegex = ''([^.]+|.*\.|@)'';

        ttl = mkOption {
          type = types.nullOr (types.either types.str types.ints.positive);
          default = null;
        };

        subdomain = mkOption {
          type = types.str;
        };
      in

      {
        options.domains = mkOption {
          type = types.attrsOf (
            types.submodule {
              options = {
                defaultTtl = mkOption {
                  type = types.either types.str types.ints.positive;
                  default = "1h";
                };

                a = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        address = mkOption {
                          type = types.strMatching ipv4Regex;
                        };
                      };
                    }
                  );
                  default = { };
                };

                aaaa = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        address = mkOption {
                          type = types.strMatching ipv6Regex;
                        };
                      };
                    }
                  );
                  default = { };
                };

                mx = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        inherit ttl subdomain;

                        priority = mkOption {
                          type = types.ints.positive;
                          default = 1;
                        };

                        value = mkOption {
                          type = types.strMatching mxRegex;
                        };
                      };
                    }
                  );
                  default = [ ];
                };

                cname = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        value = mkOption {
                          type = types.strMatching cnameRegex;
                        };
                      };
                    }
                  );
                  default = { };
                };

                alias = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        value = mkOption {
                          # Same as MX
                          type = types.strMatching mxRegex;
                        };
                      };
                    }
                  );
                  default = { };
                };

                srv = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        service = mkOption {
                          type = types.strMatching ".+";
                        };

                        protocol = mkOption {
                          type = types.enum [
                            "tcp"
                            "udp"
                          ];
                        };

                        subdomain = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        port = mkOption {
                          type = types.port;
                        };

                        priority = mkOption {
                          # Between 0-65535
                          type = types.port;
                          default = 0;
                        };

                        weight = mkOption {
                          # Between 0-65535
                          type = types.port;
                          default = 5;
                        };

                        target = mkOption {
                          type = types.strMatching ''^([^\.]+\.)*[^\.]+\.[^\.]+\.$'';
                        };
                      };
                    }
                  );
                  default = [ ];
                };

                dkim = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        selector = mkOption {
                          type = types.str;
                        };

                        pubkey = mkOption {
                          type = types.str;
                        };

                        label = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        version = mkOption {
                          type = types.enum [ "DKIM1" ];
                          default = "DKIM1";
                        };

                        hashtypes = mkOption {
                          type = types.listOf (
                            types.enum [
                              "sha1"
                              "sha256"
                            ]
                          );
                          default = [ ];
                        };

                        keytype = mkOption {
                          type = types.enum [
                            "rsa"
                            "ed25519"
                          ];
                        };

                        note = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        servicetypes = mkOption {
                          type = types.listOf (
                            types.enum [
                              "email"
                              "*"
                            ]
                          );
                          default = [ ];
                        };

                        flags = mkOption {
                          type = types.listOf (
                            types.enum [
                              "y"
                              "s"
                            ]
                          );
                        };

                        inherit ttl;

                        recordTtl = ttl;
                      };
                    }
                  );
                  default = [ ];
                };

                spf = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        label = mkOption {
                          type = types.str;
                          default = "@";
                        };

                        overflow = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                          example = lib.literalExpression ''"_spf%d"'';
                        };

                        overhead1 = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        raw = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        txtMaxSize = mkOption {
                          type = types.nullOr types.ints.u8;
                          default = null;
                        };

                        parts = mkOption {
                          type = types.listOf types.str;
                        };

                        flatten = mkOption {
                          type = types.listOf types.str;
                          default = [ ];
                        };

                        inherit ttl;
                        recordTtl = ttl;
                      };
                    }
                  );
                  default = [ ];
                };

                dmarc = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        label = mkOption {
                          type = types.str;
                          default = "@";
                        };

                        version = mkOption {
                          type = types.enum [ "DMARC1" ];
                          default = "DMARC1";
                        };

                        policy = mkOption {
                          type = types.enum [
                            "none"
                            "quarantine"
                            "reject"
                          ];
                        };

                        subdomainPolicy = mkOption {
                          type = types.nullOr (
                            types.enum [
                              "none"
                              "quarantine"
                              "reject"
                            ]
                          );
                          default = null;
                        };

                        alignmentSPF = mkOption {
                          type = types.enum [
                            "strict"
                            "s"
                            "relaxed"
                            "r"
                          ];
                          default = "r";
                        };

                        alignmentDKIM = mkOption {
                          type = types.enum [
                            "strict"
                            "s"
                            "relaxed"
                            "r"
                          ];
                          default = "r";
                        };

                        percent = mkOption {
                          type = types.ints.between 0 100;
                          default = 100;
                        };

                        rua = mkOption {
                          type = types.listOf types.str;
                          default = [ ];
                        };

                        ruf = mkOption {
                          type = types.listOf types.str;
                          default = [ ];
                        };

                        failureOptions = mkOption {
                          type = types.either types.str (
                            types.submodule {
                              options = {
                                DKIM = mkOption {
                                  type = types.bool;
                                };

                                SPF = mkOption {
                                  type = types.bool;
                                };
                              };
                            }
                          );
                          default = "0";
                        };

                        failureFormat = mkOption {
                          type = types.str;
                          default = "afrf";
                        };

                        reportInterval = mkOption {
                          type = types.nullOr types.str;
                          default = null;
                        };

                        inherit ttl;
                        recordTtl = ttl;
                      };
                    }
                  );
                  default = [ ];
                };

                txt = mkOption {
                  type = types.listOf (
                    types.submodule {
                      options = {
                        inherit subdomain ttl;

                        value = mkOption {
                          type = types.either types.str (types.listOf types.str);
                        };
                      };
                    }
                  );
                  default = [ ];
                };

                url = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        target = mkOption {
                          type = types.strMatching "^https?:\/\/[^\/]+\/?$";
                        };
                      };
                    }
                  );
                  default = { };
                };

                url301 = mkOption {
                  type = types.attrsOf (
                    types.submodule {
                      options = {
                        inherit ttl;

                        target = mkOption {
                          type = types.strMatching "^https?:\/\/[^\/]+\/?$";
                        };
                      };
                    }
                  );
                  default = { };
                };
              };
            }
          );
        };

        options.outputs.package = mkOption {
          type = types.package;
        };
      };

    perSystem =
      let
        flakeCfg = config;
      in

      { pkgs, config, ... }:

      {
        legacyPackages.dnsConfigurations = mapAttrs (
          _name: module:

          evalModules {
            class = "dns";
            specialArgs = { inherit pkgs; };
            modules = [
              flakeCfg.modules.dns.base
              module
            ];
          }
        ) flakeCfg.configurations.dns;

        legacyPackages.dnsPackages = mapAttrs (
          _name: cfg: cfg.config.outputs.package
        ) config.legacyPackages.dnsConfigurations;
      };
  };
}
