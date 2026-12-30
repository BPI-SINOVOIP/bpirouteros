# The OTA writer supplies its own bounded history after the config archive.
# Do not change the lists used for LuCI or the product backup download.
if [ "${BPIR_OTA_WRITER_KIND:-}" = config_backup ]; then
	# sysupgrade sources this file after parsing -b, before it builds the
	# list. Keep the entire list lifecycle in the writer's private directory.
	[ -n "${CONF_BACKUP:-}" ] && [ "$CONF_BACKUP" = "${BPIR_OTA_WRITER_TARGET:-}" ] || exit 1
	CONFFILES="$CONF_BACKUP.conffiles"
fi

bpirouter_ota_exclude_traffic() {
	local list="$1" filtered
	[ "${BPIR_OTA_WRITER_KIND:-}" = config_backup ] || return 0
	filtered=$(mktemp "$list.XXXXXX") || exit 1
	# Match complete path components, including an explicit upper-layer list.
	# Keep the original spelling for every path passed on to sysupgrade.
	awk -F/ '
		{
			n=0
			for (i=1; i<=NF; i++) {
				if ($i=="" || $i==".") continue
				if ($i=="..") { if (n) n--; continue }
				part[++n]=$i
			}
			k=(n>=2 && part[1]=="overlay" && part[2]=="upper") ? 3 : 1
			if (n>=k+1 && part[k]=="etc" && part[k+1]=="bpirouter-traffic") next
			print
		}
	' "$list" >"$filtered" && mv "$filtered" "$list" || { rm -f "$filtered"; exit 1; }
}

sysupgrade_init_conffiles="$sysupgrade_init_conffiles bpirouter_ota_exclude_traffic"
