_: {
  nixpkgs.overlays = [
    (_final: prev: {
      ulogd = prev.ulogd.overrideAttrs (
        finalAttrs: prevAttrs: {
          version = "2.0.9";
          pname = "ulogd";

          # This fixes a symbol clash between jansson and ulogd
          # both the JSON plugin as well as jansson itself has a hashtable_del function
          # Should be fixed when https://github.com/akheron/jansson/pull/704 gets upstreamed
          patches = [
            (_final.writeText "ulogd-json-syslog.patch" ''
              diff --git a/output/ulogd_output_JSON.c b/output/ulogd_output_JSON.c
              index 2e7211a..b5264d7 100644
              --- a/output/ulogd_output_JSON.c
              +++ b/output/ulogd_output_JSON.c
              @@ -29,6 +29,7 @@
               #include <sys/socket.h>
               #include <sys/un.h>
               #include <netdb.h>
              +#include <syslog.h>
               #include <ulogd/ulogd.h>
               #include <ulogd/conffile.h>
               #include <jansson.h>
              @@ -45,6 +46,18 @@
               #define ULOGD_JSON_DEFAULT_DEVICE "Netfilter"
               #endif
               
              +#ifndef ULOGD_JSON_SYSLOG_FACILITY_DEFAULT
              +#define ULOGD_JSON_SYSLOG_FACILITY_DEFAULT "LOG_DAEMON"
              +#endif
              +
              +#ifndef ULOGD_JSON_SYSLOG_LEVEL_DEFAULT
              +#define ULOGD_JSON_SYSLOG_LEVEL_DEFAULT "LOG_INFO"
              +#endif
              +
              +#ifndef ULOGD_JSON_SYSLOG_IDENT_DEFAULT
              +#define ULOGD_JSON_SYSLOG_IDENT_DEFAULT "ulogd"
              +#endif
              +
               #define host_ce(x)	(x->ces[JSON_CONF_HOST])
               #define port_ce(x)	(x->ces[JSON_CONF_PORT])
               #define mode_ce(x)	(x->ces[JSON_CONF_MODE])
              @@ -59,13 +72,16 @@ struct json_priv {
               	char cached_tz[6];	/* eg +0200 */
               	int mode;
               	int sock;
              +	int syslog_facility;
              +	int syslog_level;
               };
               
               enum json_mode {
               	JSON_MODE_FILE = 0,
               	JSON_MODE_TCP,
               	JSON_MODE_UDP,
              -	JSON_MODE_UNIX
              +	JSON_MODE_UNIX,
              +	JSON_MODE_SYSLOG
               };
               
               enum json_conf {
              @@ -78,6 +94,9 @@ enum json_conf {
               	JSON_CONF_MODE,
               	JSON_CONF_HOST,
               	JSON_CONF_PORT,
              +	JSON_CONF_SYSLOG_FACILITY,
              +	JSON_CONF_SYSLOG_LEVEL,
              +	JSON_CONF_SYSLOG_IDENT,
               	JSON_CONF_MAX
               };
               
              @@ -138,6 +157,24 @@ static struct config_keyset json_kset = {
               			.options = CONFIG_OPT_NONE,
               			.u = { .string = "12345" },
               		},
              +		[JSON_CONF_SYSLOG_FACILITY] = {
              +			.key = "syslog_facility",
              +			.type = CONFIG_TYPE_STRING,
              +			.options = CONFIG_OPT_NONE,
              +			.u = { .string = ULOGD_JSON_SYSLOG_FACILITY_DEFAULT },
              +		},
              +		[JSON_CONF_SYSLOG_LEVEL] = {
              +			.key = "syslog_level",
              +			.type = CONFIG_TYPE_STRING,
              +			.options = CONFIG_OPT_NONE,
              +			.u = { .string = ULOGD_JSON_SYSLOG_LEVEL_DEFAULT },
              +		},
              +		[JSON_CONF_SYSLOG_IDENT] = {
              +			.key = "syslog_ident",
              +			.type = CONFIG_TYPE_STRING,
              +			.options = CONFIG_OPT_NONE,
              +			.u = { .string = ULOGD_JSON_SYSLOG_IDENT_DEFAULT },
              +		},
               	},
               };
               
              @@ -271,6 +308,28 @@ static int json_interp_file(struct ulogd_pluginstance *upi, char *buf)
               	return ULOGD_IRET_OK;
               }
               
              +static int json_init_syslog(struct ulogd_pluginstance *upi)
              +{
              +	char *ident = upi->config_kset->ces[JSON_CONF_SYSLOG_IDENT].u.string;
              +
              +	openlog(ident, LOG_NDELAY|LOG_PID, LOG_DAEMON);
              +
              +	return 0;
              +}
              +
              +static int json_interp_syslog(struct ulogd_pluginstance *upi, char *buf)
              +{
              +	struct json_priv *opi = (struct json_priv *) &upi->private;
              +
              +  // Force the syslog ident to be the plugin's
              +  json_init_syslog(upi);
              +
              +	syslog(opi->syslog_level | opi->syslog_facility, "%s", buf);
              +	free(buf);
              +
              +	return ULOGD_IRET_OK;
              +}
              +
               #define MAX_LOCAL_TIME_STRING 80
               
               static int json_interp(struct ulogd_pluginstance *upi)
              @@ -412,6 +471,8 @@ static int json_interp(struct ulogd_pluginstance *upi)
               
               	if (opi->mode == JSON_MODE_FILE)
               		return json_interp_file(upi, buf);
              +	else if (opi->mode == JSON_MODE_SYSLOG)
              +		return json_interp_syslog(upi, buf);
               	else
               		return json_interp_socket(upi, buf, buflen);
               }
              @@ -506,6 +567,65 @@ static int json_configure(struct ulogd_pluginstance *upi,
               		op->mode = JSON_MODE_UNIX;
               	} else if (!strcasecmp(mode_str, "file")) {
               		op->mode = JSON_MODE_FILE;
              +	} else if (!strcasecmp(mode_str, "syslog")) {
              +		char *facility_str = upi->config_kset->ces[JSON_CONF_SYSLOG_FACILITY].u.string;
              +		char *level_str = upi->config_kset->ces[JSON_CONF_SYSLOG_LEVEL].u.string;
              +		int syslog_facility, syslog_level;
              +
              +		op->mode = JSON_MODE_SYSLOG;
              +
              +		/* Parse facility */
              +		if (!strcmp(facility_str, "LOG_DAEMON"))
              +			syslog_facility = LOG_DAEMON;
              +		else if (!strcmp(facility_str, "LOG_KERN"))
              +			syslog_facility = LOG_KERN;
              +		else if (!strcmp(facility_str, "LOG_LOCAL0"))
              +			syslog_facility = LOG_LOCAL0;
              +		else if (!strcmp(facility_str, "LOG_LOCAL1"))
              +			syslog_facility = LOG_LOCAL1;
              +		else if (!strcmp(facility_str, "LOG_LOCAL2"))
              +			syslog_facility = LOG_LOCAL2;
              +		else if (!strcmp(facility_str, "LOG_LOCAL3"))
              +			syslog_facility = LOG_LOCAL3;
              +		else if (!strcmp(facility_str, "LOG_LOCAL4"))
              +			syslog_facility = LOG_LOCAL4;
              +		else if (!strcmp(facility_str, "LOG_LOCAL5"))
              +			syslog_facility = LOG_LOCAL5;
              +		else if (!strcmp(facility_str, "LOG_LOCAL6"))
              +			syslog_facility = LOG_LOCAL6;
              +		else if (!strcmp(facility_str, "LOG_LOCAL7"))
              +			syslog_facility = LOG_LOCAL7;
              +		else if (!strcmp(facility_str, "LOG_USER"))
              +			syslog_facility = LOG_USER;
              +		else {
              +			ulogd_log(ULOGD_ERROR, "unknown syslog facility '%s'\n", facility_str);
              +			return -EINVAL;
              +		}
              +
              +		/* Parse level */
              +		if (!strcmp(level_str, "LOG_EMERG"))
              +			syslog_level = LOG_EMERG;
              +		else if (!strcmp(level_str, "LOG_ALERT"))
              +			syslog_level = LOG_ALERT;
              +		else if (!strcmp(level_str, "LOG_CRIT"))
              +			syslog_level = LOG_CRIT;
              +		else if (!strcmp(level_str, "LOG_ERR"))
              +			syslog_level = LOG_ERR;
              +		else if (!strcmp(level_str, "LOG_WARNING"))
              +			syslog_level = LOG_WARNING;
              +		else if (!strcmp(level_str, "LOG_NOTICE"))
              +			syslog_level = LOG_NOTICE;
              +		else if (!strcmp(level_str, "LOG_INFO"))
              +			syslog_level = LOG_INFO;
              +		else if (!strcmp(level_str, "LOG_DEBUG"))
              +			syslog_level = LOG_DEBUG;
              +		else {
              +			ulogd_log(ULOGD_ERROR, "unknown syslog level '%s'\n", level_str);
              +			return -EINVAL;
              +		}
              +
              +		op->syslog_facility = syslog_facility;
              +		op->syslog_level = syslog_level;
               	} else {
               		ulogd_log(ULOGD_ERROR, "unknown mode '%s'\n", mode_str);
               		return -EINVAL;
              @@ -540,6 +660,7 @@ static int json_init_socket(struct ulogd_pluginstance *upi)
               	return _connect_socket(upi);
               }
               
              +
               static int json_init(struct ulogd_pluginstance *upi)
               {
               	struct json_priv *op = (struct json_priv *) &upi->private;
              @@ -560,6 +681,8 @@ static int json_init(struct ulogd_pluginstance *upi)
               
               	if (op->mode == JSON_MODE_FILE)
               		return json_init_file(upi);
              +	else if (op->mode == JSON_MODE_SYSLOG)
              +		return json_init_syslog(upi);
               	else
               		return json_init_socket(upi);
               }
              @@ -575,6 +698,8 @@ static int json_fini(struct ulogd_pluginstance *pi)
               
               	if (op->mode == JSON_MODE_FILE)
               		close_file(op->of);
              +	else if (op->mode == JSON_MODE_SYSLOG)
              +		closelog();
               	else
               		close_socket(op);
               
            ''

            )
            (_final.pkgs.writeText "fix-ulogd-jansson-symbol-clash.patch" ''
              diff --git a/include/ulogd/hash.h b/include/ulogd/hash.h
              index d4aedb8..4b4874b 100644
              --- a/include/ulogd/hash.h
              +++ b/include/ulogd/hash.h
              @@ -34,7 +34,7 @@ void hashtable_destroy(struct hashtable *h);
               int hashtable_hash(const struct hashtable *table, const void *data);
               struct hashtable_node *hashtable_find(const struct hashtable *table, const void *data, int id);
               int hashtable_add(struct hashtable *table, struct hashtable_node *n, int id);
              -void hashtable_del(struct hashtable *table, struct hashtable_node *node);
              +void hashtable_delete(struct hashtable *table, struct hashtable_node *node);
               int hashtable_flush(struct hashtable *table);
               int hashtable_iterate(struct hashtable *table, void *data,
               		      int (*iterate)(void *data, void *n));
              diff --git a/input/flow/ulogd_inpflow_NFCT.c b/input/flow/ulogd_inpflow_NFCT.c
              index fbebfb0..800f975 100644
              --- a/input/flow/ulogd_inpflow_NFCT.c
              +++ b/input/flow/ulogd_inpflow_NFCT.c
              @@ -728,7 +728,7 @@ event_handler_hashtable(enum nf_conntrack_msg_type type,
               		if (ts) {
               			set_timestamp_from_ct(ts, ct, STOP);
               			do_propagate_ct(upi, ct, type, ts);
              -			hashtable_del(cpi->ct_active, &ts->hashnode);
              +			hashtable_delete(cpi->ct_active, &ts->hashnode);
               			nfct_destroy(ts->ct);
               			free(ts);
               		} else {
              @@ -913,7 +913,7 @@ static int do_purge(void *data1, void *data2)
               	if (ret == -1 && errno == ENOENT) {
               		set_timestamp_from_ct(ts, ts->ct, STOP);
               		do_propagate_ct(upi, ts->ct, NFCT_T_DESTROY, ts);
              -		hashtable_del(cpi->ct_active, &ts->hashnode);
              +		hashtable_delete(cpi->ct_active, &ts->hashnode);
               		nfct_destroy(ts->ct);
               		free(ts);
               	}
              diff --git a/src/hash.c b/src/hash.c
              index 1d99130..8fd98a1 100644
              --- a/src/hash.c
              +++ b/src/hash.c
              @@ -91,7 +91,7 @@ int hashtable_add(struct hashtable *table, struct hashtable_node *n, int id)
               	return 0;
               }
               
              -void hashtable_del(struct hashtable *table, struct hashtable_node *n)
              +void hashtable_delete(struct hashtable *table, struct hashtable_node *n)
               {
               	llist_del(&n->head);
               	table->count--;
            '')
          ];

          src = _final.fetchurl {
            url = "https://netfilter.org/projects/${finalAttrs.pname}/files/${finalAttrs.pname}-${finalAttrs.version}.tar.xz";
            hash = "sha256-UjplH+Cp8lsM2H1dNfw32Tgufuz89h5I1VBf88+A7aU=";
          };
          buildInputs = (prevAttrs.buildInputs or [ ]) ++ [ prev.jansson ];
          configureFlags = (prevAttrs.configureFlags or [ ]) ++ [ "--enable-json" ];
        }
      );
    })
  ];
}
