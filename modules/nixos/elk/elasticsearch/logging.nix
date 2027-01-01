{
  # This will get merged
  flake.modules.elasticsearch =
    { lib, ... }:
    {
      config.services.elasticsearch.logging =
        let
          stringifyPath = lib.strings.replaceString "/" "\${sys:file.separator}";
          var = name: "\${sys:${name}}";
          base = stringifyPath "${var "es.logs.base_path"}/${var "es.logs.cluster_name"}";
        in
        lib.attrsets.mapAttrsRecursive (_path: val: (lib.mkDefault val)) {

          status = "error";
          appender.console = {
            type = "Console";
            name = "console";
            layout = {
              type = "PatternLayout";
              pattern = "[%d{ISO8601}][%-5p][%-25c{1.}] [%node_name]%marker %m%consoleException%n";
            };
          };

          appender.rolling = {

            ######## Server JSON ############################
            type = "RollingFile";
            name = "rolling";
            fileName = base + "_server.json";
            layout = {
              type = "ECSJsonLayout";
              dataset = "elasticsearch.server";
            };

            filePattern = base + "-%d{yyyy-MM-dd}-%i.json.gz";
            policies = {
              type = "Policies";
              time = {
                type = "TimeBasedTriggeringPolicy";
                interval = "1";
                modulate = "true";
              };
              size = {
                type = "SizeBasedTriggeringPolicy";
                size = "128MB";
              };
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              fileIndex = "nomax";
              action = {
                type = "Delete";
                basepath = "\${sys:es.logs.base_path}";
                condition = {
                  type = "IfFileName";
                  glob = "\${sys:es.logs.cluster_name}-*";
                  nested_condition.type = "IfAccumulatedFileSize";
                  nested_condition.exceeds = "2GB";
                };
              };
            };
          };
          appender.rolling_old = {
            ################################################
            ######## Server -  old style pattern ###########
            type = "RollingFile";
            name = "rolling_old";
            fileName = base + ".log";
            layout.type = "PatternLayout";
            layout.pattern = "[%d{ISO8601}][%-5p][%-25c{1.}] [%node_name]%marker %m%n";

            filePattern = base + "-%d{yyyy-MM-dd}-%i.log.gz";
            policies = {
              type = "Policies";
              time.type = "TimeBasedTriggeringPolicy";
              time.interval = "1";
              time.modulate = "true";
              size.type = "SizeBasedTriggeringPolicy";
              size.size = "128MB";
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              fileIndex = "nomax";
              action = {
                type = "Delete";
                basepath = "\${sys:es.logs.base_path}";
                condition = {
                  type = "IfFileName";
                  glob = "\${sys:es.logs.cluster_name}-*";
                  nested_condition = {
                    type = "IfAccumulatedFileSize";
                    exceeds = "2GB";
                  };
                };
              };
            };
          };
          ################################################
          rootLogger = {
            level = "info";
            appenderRef = {
              console.ref = "console";
              rolling.ref = "rolling";
              rolling_old.ref = "rolling_old";
            };
          };

          ######## Deprecation JSON #######################
          appender.deprecation_rolling = {
            type = "RollingFile";
            name = "deprecation_rolling";
            fileName = base + "_deprecation.json";
            layout = {
              type = "ECSJsonLayout";
              # Intentionally follows a different pattern to above
              dataset = "elasticsearch.deprecation";
            };
            filter.rate_limit.type = "RateLimitingFilter";

            filePattern = base + "_deprecation-%i.json.gz";
            policies = {
              type = "Policies";
              size = {
                type = "SizeBasedTriggeringPolicy";
                size = "1GB";
              };
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              max = "4";
            };
          };
          appender.header_warning = {

            type = "HeaderWarningAppender";
            name = "header_warning";
          };

          ######## Search slowlog JSON ####################
          appender.index_search_slowlog_rolling = {
            type = "RollingFile";
            name = "index_search_slowlog_rolling";
            fileName = base + "_index_search_slowlog.json";
            layout = {
              type = "ECSJsonLayout";
              dataset = "elasticsearch.index_search_slowlog";
            };

            filePattern = base + "_index_search_slowlog-%i.json.gz";
            policies = {
              type = "Policies";
              size = {
                type = "SizeBasedTriggeringPolicy";
                size = "1GB";
              };
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              max = "4";
            };
          };

          ######## Indexing slowlog JSON ##################
          appender.index_indexing_slowlog_rolling = {
            type = "RollingFile";
            name = "index_indexing_slowlog_rolling";
            fileName = base + "_index_indexing_slowlog.json";
            layout = {
              type = "ECSJsonLayout";
              dataset = "elasticsearch.index_indexing_slowlog";
            };

            filePattern = base + "_index_indexing_slowlog-%i.json.gz";
            policies = {
              type = "Policies";
              size.type = "SizeBasedTriggeringPolicy";
              size.size = "1GB";
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              max = "4";
            };
          };

          ######## ES|QL query log JSON ####################
          appender.esql_querylog_rolling = {
            type = "RollingFile";
            name = "esql_querylog_rolling";
            fileName = base + "_esql_querylog.json";
            layout.type = "ECSJsonLayout";
            layout.dataset = "elasticsearch.esql_querylog";

            filePattern = base + "_esql_querylog-%i.json.gz";
            policies = {
              type = "Policies";
              size = {
                type = "SizeBasedTriggeringPolicy";
                size = "1GB";
              };
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              max = "4";
            };
          };

          appender.audit_rolling = {

            # "node.name" node name from the `elasticsearch.yml` settings
            # "node.id" node id which should not change between cluster restarts
            # "host.name" unresolved hostname of the local node
            # "host.ip" the local bound ip (i.e. the ip listening for connections)
            # "origin.type" a received REST request is translated into one or more transport requests. This indicates which processing layer generated the event "rest" or "transport" (internal)
            # "event.action" the name of the audited event, eg. "authentication_failed", "access_granted", "run_as_granted", etc.
            # "authentication.type" one of "realm", "api_key", "token", "anonymous" or "internal"
            # "user.name" the subject name as authenticated by a realm
            # "user.run_by.name" the original authenticated subject name that is impersonating another one.
            # "user.run_as.name" if this "event.action" is of a run_as type, this is the subject name to be impersonated as.
            # "user.realm" the name of the realm that authenticated "user.name"
            # "user.realm_domain" if "user.realm" is under a domain, this is the name of the domain
            # "user.run_by.realm" the realm name of the impersonating subject ("user.run_by.name")
            # "user.run_by.realm_domain" if "user.run_by.realm" is under a domain, this is the name of the domain
            # "user.run_as.realm" if this "event.action" is of a run_as type, this is the realm name the impersonated user is looked up from
            # "user.run_as.realm_domain" if "user.run_as.realm" is under a domain, this is the name of the domain
            # "user.roles" the roles array of the user; these are the roles that are granting privileges
            # "apikey.id" this field is present if and only if the "authentication.type" is "api_key"
            # "apikey.name" this field is present if and only if the "authentication.type" is "api_key"
            # "authentication.token.name" this field is present if and only if the authenticating credential is a service account token
            # "authentication.token.type" this field is present if and only if the authenticating credential is a service account token
            # "cross_cluster_access" this field is present if and only if the associated authentication occurred cross cluster
            # "event.type" informs about what internal system generated the event; possible values are "rest", "transport", "ip_filter" and "security_config_change"
            # "origin.address" the remote address and port of the first network hop, i.e. a REST proxy or another cluster node
            # "realm" name of a realm that has generated an "authentication_failed" or an "authentication_successful"; the subject is not yet authenticated
            # "realm_domain" if "realm" is under a domain, this is the name of the domain
            # "url.path" the URI component between the port and the query string; it is percent (URL) encoded
            # "url.query" the URI component after the path and before the fragment; it is percent (URL) encoded
            # "request.method" the method of the HTTP request, i.e. one of GET, POST, PUT, DELETE, OPTIONS, HEAD, PATCH, TRACE, CONNECT
            # "request.body" the content of the request body entity, JSON escaped
            # "request.id" a synthetic identifier for the incoming request, this is unique per incoming request, and consistent across all audit events generated by that request
            # "action" an action is the most granular operation that is authorized and this identifies it in a namespaced way (internal)
            # "request.name" if the event is in connection to a transport message this is the name of the request class, similar to how rest requests are identified by the url path (internal)
            # "indices" the array of indices that the "action" is acting upon
            # "opaque_id" opaque value conveyed by the "X-Opaque-Id" request header
            # "trace_id" an identifier conveyed by the part of "traceparent" request header
            # "x_forwarded_for" the addresses from the "X-Forwarded-For" request header, as a verbatim string value (not an array)
            # "transport.profile" name of the transport profile in case this is a "connection_granted" or "connection_denied" event
            # "rule" name of the applied rule if the "origin.type" is "ip_filter"
            # the "put", "delete", "change", "create", "invalidate" fields are only present
            # when the "event.type" is "security_config_change" and contain the security config change (as an object) taking effect
            layout.pattern = lib.strings.concatStringsSep "" (
              builtins.map lib.strings.trim (
                lib.strings.splitString "\n" ''
                  {
                    "type":"audit", 
                    "timestamp":"%d{yyyy-MM-dd'T'HH:mm:ss,SSSZ}"
                    %varsNotEmpty{, "cluster.name":"%enc{%map{cluster.name}}{JSON}"}
                    %varsNotEmpty{, "cluster.uuid":"%enc{%map{cluster.uuid}}{JSON}"}
                    %varsNotEmpty{, "node.name":"%enc{%map{node.name}}{JSON}"}
                    %varsNotEmpty{, "node.id":"%enc{%map{node.id}}{JSON}"}
                    %varsNotEmpty{, "host.name":"%enc{%map{host.name}}{JSON}"}
                    %varsNotEmpty{, "host.ip":"%enc{%map{host.ip}}{JSON}"}
                    %varsNotEmpty{, "event.type":"%enc{%map{event.type}}{JSON}"}
                    %varsNotEmpty{, "event.action":"%enc{%map{event.action}}{JSON}"}
                    %varsNotEmpty{, "authentication.type":"%enc{%map{authentication.type}}{JSON}"}
                    %varsNotEmpty{, "user.name":"%enc{%map{user.name}}{JSON}"}
                    %varsNotEmpty{, "user.run_by.name":"%enc{%map{user.run_by.name}}{JSON}"}
                    %varsNotEmpty{, "user.run_as.name":"%enc{%map{user.run_as.name}}{JSON}"}
                    %varsNotEmpty{, "user.realm":"%enc{%map{user.realm}}{JSON}"}
                    %varsNotEmpty{, "user.realm_domain":"%enc{%map{user.realm_domain}}{JSON}"}
                    %varsNotEmpty{, "user.run_by.realm":"%enc{%map{user.run_by.realm}}{JSON}"}
                    %varsNotEmpty{, "user.run_by.realm_domain":"%enc{%map{user.run_by.realm_domain}}{JSON}"}
                    %varsNotEmpty{, "user.run_as.realm":"%enc{%map{user.run_as.realm}}{JSON}"}
                    %varsNotEmpty{, "user.run_as.realm_domain":"%enc{%map{user.run_as.realm_domain}}{JSON}"}
                    %varsNotEmpty{, "user.roles":%map{user.roles}}
                    %varsNotEmpty{, "apikey.id":"%enc{%map{apikey.id}}{JSON}"}
                    %varsNotEmpty{, "apikey.name":"%enc{%map{apikey.name}}{JSON}"}
                    %varsNotEmpty{, "authentication.token.name":"%enc{%map{authentication.token.name}}{JSON}"}
                    %varsNotEmpty{, "authentication.token.type":"%enc{%map{authentication.token.type}}{JSON}"}
                    %varsNotEmpty{, "cross_cluster_access":%map{cross_cluster_access}}
                    %varsNotEmpty{, "origin.type":"%enc{%map{origin.type}}{JSON}"}
                    %varsNotEmpty{, "origin.address":"%enc{%map{origin.address}}{JSON}"}
                    %varsNotEmpty{, "realm":"%enc{%map{realm}}{JSON}"}
                    %varsNotEmpty{, "realm_domain":"%enc{%map{realm_domain}}{JSON}"}
                    %varsNotEmpty{, "url.path":"%enc{%map{url.path}}{JSON}"}
                    %varsNotEmpty{, "url.query":"%enc{%map{url.query}}{JSON}"}
                    %varsNotEmpty{, "request.method":"%enc{%map{request.method}}{JSON}"}
                    %varsNotEmpty{, "request.body":"%enc{%map{request.body}}{JSON}"}
                    %varsNotEmpty{, "request.id":"%enc{%map{request.id}}{JSON}"}
                    %varsNotEmpty{, "action":"%enc{%map{action}}{JSON}"}
                    %varsNotEmpty{, "request.name":"%enc{%map{request.name}}{JSON}"}
                    %varsNotEmpty{, "indices":%map{indices}}
                    %varsNotEmpty{, "opaque_id":"%enc{%map{opaque_id}}{JSON}"}
                    %varsNotEmpty{, "trace.id":"%enc{%map{trace.id}}{JSON}"}
                    %varsNotEmpty{, "x_forwarded_for":"%enc{%map{x_forwarded_for}}{JSON}"}
                    %varsNotEmpty{, "transport.profile":"%enc{%map{transport.profile}}{JSON}"}
                    %varsNotEmpty{, "rule":"%enc{%map{rule}}{JSON}"}
                    %varsNotEmpty{, "put":%map{put}}
                    %varsNotEmpty{, "delete":%map{delete}}
                    %varsNotEmpty{, "change":%map{change}}
                    %varsNotEmpty{, "create":%map{create}}
                    %varsNotEmpty{, "invalidate":%map{invalidate}}
                  }%n''
              )
            );
            type = "RollingFile";
            name = "audit_rolling";
            fileName = base + "_audit.json";
            layout.type = "PatternLayout";

            filePattern = base + "_audit-%d{yyyy-MM-dd}-%i.json.gz";
            policies = {
              type = "Policies";
              time = {
                type = "TimeBasedTriggeringPolicy";
                interval = "1";
                modulate = "true";
              };
              size = {
                type = "SizeBasedTriggeringPolicy";
                size = "1GB";
              };
            };
            strategy = {
              type = "DefaultRolloverStrategy";
              fileIndex = "nomax";
            };
          };

          logger = {
            #################################################

            deprecation = {
              name = "org.elasticsearch.deprecation";
              level = "WARN";
              appenderRef = {
                deprecation_rolling.ref = "deprecation_rolling";
                header_warning.ref = "header_warning";
              };
              additivity = "false";
            };
            #################################################

            #################################################
            index_search_slowlog_rolling = {
              name = "index.search.slowlog";
              level = "trace";
              appenderRef.index_search_slowlog_rolling.ref = "index_search_slowlog_rolling";
              additivity = "false";
            };
            #################################################
            index_indexing_slowlog = {

              name = "index.indexing.slowlog.index";
              level = "trace";
              appenderRef.index_indexing_slowlog_rolling.ref = "index_indexing_slowlog_rolling";
              additivity = "false";
            };

            #################################################
            esql_querylog_rolling = {
              name = "esql.querylog";
              level = "trace";
              appenderRef.esql_querylog_rolling.ref = "esql_querylog_rolling";
              additivity = "false";
            };

            org_apache_pdfbox = {
              name = "org.apache.pdfbox";
              level = "off";
            };

            org_apache_poi = {
              name = "org.apache.poi";
              level = "off";
            };

            org_apache_fontbox = {
              name = "org.apache.fontbox";
              level = "off";
            };

            org_apache_xmlbeans = {
              name = "org.apache.xmlbeans";
              level = "off";
            };

            entitlements_ingest_attachment = {
              name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.ingest-attachment.ALL-UNNAMED";
              level = "error";
            };

            entitlements_repository_gcs = {
              name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.repository-gcs.ALL-UNNAMED";
              level = "error";
            };

            com_amazonaws = {
              name = "com.amazonaws";
              level = "warn";
            };

            com_amazonaws_jmx_SdkMBeanRegistrySupport = {
              name = "com.amazonaws.jmx.SdkMBeanRegistrySupport";
              level = "error";
            };

            com_amazonaws_metrics_AwsSdkMetrics = {
              name = "com.amazonaws.metrics.AwsSdkMetrics";
              level = "error";
            };

            com_amazonaws_auth_profile_internal_BasicProfileConfigFileLoader = {
              name = "com.amazonaws.auth.profile.internal.BasicProfileConfigFileLoader";
              level = "error";
            };

            com_amazonaws_services_s3_internal_UseArnRegionResolver = {

              name = "com.amazonaws.services.s3.internal.UseArnRegionResolver";
              level = "error";
            };

            entitlements_repository_s3 = {
              name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.repository-s3.ALL-UNNAMED";
              level = "error";
            };

            xpack_security_audit_logfile = {
              name = "org.elasticsearch.xpack.security.audit.logfile.LoggingAuditTrail";
              level = "info";
              appenderRef.audit_rolling.ref = "audit_rolling";
              additivity = "false";
            };

            xmlsig = {

              name = "org.apache.xml.security.signature.XMLSignature";
              level = "error";
            };

            samlxml_decrypt = {
              name = "org.opensaml.xmlsec.encryption.support.Decrypter";
              level = "fatal";
            };

            saml2_decrypt = {
              name = "org.opensaml.saml.saml2.encryption.Decrypter";
              level = "fatal";
            };

            entitlements_xpack_security = {
              name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.x-pack-security.org.elasticsearch.security";
              level = "error";
            };

            entitlements_inference = {
              name = "org.elasticsearch.entitlement.runtime.policy.PolicyManager.x-pack-inference.software.amazon.awssdk.profiles";
              level = "error";
            };
          };

        };
    };
}
