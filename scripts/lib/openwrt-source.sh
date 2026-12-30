#!/bin/bash
# Single source of truth for bootstrapping the OpenWrt source checkout.

BPIR_OPENWRT_GIT_REF="v25.12.6"
BPIR_OPENWRT_GIT_COMMIT="64900e756efa667774214f9c6b17c113222e01f7"
BPIR_OPENWRT_DEFAULT_CLONE_URL="https://github.com/openwrt/openwrt.git"

# Git searches parent directories for .git. `--is-inside-work-tree` alone would
# therefore accept an ordinary build/openwrt directory as the surrounding
# checkout of this repository. A top-level check alone would still accept a symlink
# or BPIR_WORK_DIR that points directly at another project repository. Require a
# real checkout root whose HEAD carries OpenWrt's invariant source skeleton;
# normal clones and `git worktree add` checkouts both satisfy this contract.
bpir_is_exact_openwrt_worktree() {
    local work_dir="$1"
    local expected top required
    [ -d "$work_dir" ] && [ ! -L "$work_dir" ] || return 1
    expected=$(readlink -f -- "$work_dir") || return 1
    top=$(git -C "$work_dir" rev-parse --show-toplevel 2>/dev/null) || return 1
    top=$(readlink -f -- "$top") || return 1
    [ "$top" = "$expected" ] \
        && [ "$(git -C "$work_dir" rev-parse --is-inside-work-tree 2>/dev/null)" = true ] \
        || return 1
    for required in include/toplevel.mk scripts/feeds target/linux/Makefile; do
        git -C "$work_dir" cat-file -e "HEAD:$required" 2>/dev/null || return 1
    done
}

bpir_clone_openwrt() {
    local destination="$1"
    local clone_url="${BPIR_OPENWRT_CLONE_URL:-$BPIR_OPENWRT_DEFAULT_CLONE_URL}"
    git clone --branch "$BPIR_OPENWRT_GIT_REF" --depth 1 \
        "$clone_url" "$destination" || return 1
    [ "$(git -C "$destination" rev-parse --verify 'HEAD^{commit}' 2>/dev/null)" = \
        "$BPIR_OPENWRT_GIT_COMMIT" ] || {
        echo "OpenWrt $BPIR_OPENWRT_GIT_REF did not resolve to pinned commit $BPIR_OPENWRT_GIT_COMMIT" >&2
        return 1
    }
}

# Reset only the source paths populated by BpiRouter prepare. Build products,
# downloads, staging_dir and .config remain available for incremental builds.
bpir_reset_openwrt_source() {
    local work_dir="$1"
    git -C "$work_dir" reset --hard HEAD >/dev/null || return 1
    git -C "$work_dir" clean -fd -- \
        target/linux/generic/backport-6.12 \
        target/linux/generic/pending-6.12 \
        target/linux/mediatek/patches-6.12 \
        target/linux/mediatek/dts/mt7987a-bananapi-bpi-r4-mini.dts \
        target/linux/mediatek/filogic/base-files/etc/init.d/bpirouter-as21xxx-fw \
        target/linux/mediatek/filogic/base-files/etc/uci-defaults/99-bpirouter-as21xxx-fw \
        target/linux/mediatek/filogic/base-files/etc/uci-defaults/99-bpirouter-combo-led-activity \
        target/linux/mediatek/filogic/base-files/lib/functions/bpirouter-combo-leds.sh \
        package/boot/uboot-mediatek/patches \
        package/boot/arm-trusted-firmware-mediatek/patches \
        package/kernel/mt76/patches/0300-wifi-mt76-mt7915-take-other-entries-of-a-station-out.patch \
        package/kernel/mt76/patches/900-bpirouter-mt7990-ppdu-tx-rate.patch \
        package/network/config/netifd/patches/900-bpirouter-refresh-dynamic-ip6assign.patch \
        package/network/config/netifd/patches/901-bpirouter-proto-busy.patch \
        package/network/config/netifd/patches/902-bpirouter-protocol-script-lifetime.patch \
        package/network/config/netifd/patches/903-bpirouter-host-route-lifetime.patch \
        package/network/config/netifd/patches/904-bpirouter-pppoe-parent-mtu.patch \
        package/network/config/firewall4/patches/910-bpirouter-s2s-lock-boundary.patch \
        package/network/config/firewall4/patches/911-bpirouter-lan-syn-limit.patch \
        package/utils/busybox/patches/004-archival-disallow-path-traversals-CVE-2023-39810.patch \
        package/utils/busybox/patches/005-tar-strip-unsafe-hardlink-components-GNU-tar-does-the.patch \
        package/utils/busybox/patches/006-tar-only-strip-unsafe-components-from-hardlinks-not-sy.patch \
        package/utils/busybox/patches/007-Fix-undefined-reference-to-skip_unsafe_prefix-build-f.patch \
        package/utils/busybox/patches/008-archival-libarchive-sanitize-filenames-on-output-preve.patch \
        package/utils/busybox/patches/010-udhcpc-ensure-packet.data.cookie-exists-before-we-acce.patch \
        package/utils/busybox/patches/011-udhcpc-6-check-minimum-packet-size-after-reducing-it-to.patch \
        package/utils/busybox/patches/012-networking-udhcp-dname_dec-correctly-handle-inputs-wit.patch \
        package/utils/busybox/patches/013-nsloopup-tighten-up-length-checks-to-avoid-out-of-boun.patch \
        package/utils/busybox/patches/014-tar-protect-against-Symlink-Hardlink-attack.patch \
        package/utils/busybox/patches/015-tar-.-is-also-an-unsafe-filename-treat-as-such.patch \
        package/utils/busybox/patches/016-tar-Sanitize-verbose-file-names.patch \
        package/utils/busybox/patches/017-awk-fix-1-byte-heap-buffer-overflow-in-next_token-stri.patch \
        package/utils/busybox/patches/101-awk-do-not-treat-0-in-a-string-literal-as-end-of-pro.patch \
        package/network/services/dnsmasq/patches/001-Fix-double-free-in-blockdata-expand.patch \
        package/network/services/dnsmasq/patches/002-Fix-information-disclosure.patch \
        package/network/services/dnsmasq/patches/003-Fix-information-disclosure2.patch \
        package/network/services/dnsmasq/patches/004-Dont-pass-arbitrary-characters-hotplug-script.patch \
        package/network/services/dnsmasq/patches/005-fix-severe-SIGHUP-reload-slowdown.patch \
        package/network/services/dnsmasq/patches/006-tune-store_name-fix-in-47864f3.patch \
        package/network/services/dnsmasq/patches/007-Fix-heap-OOB-read-in-zone_status.patch \
        package/network/services/dnsmasq/patches/008-Fix-subdomain-test-in-find_soa.patch \
        package/network/services/dnsmasq/patches/009-Improve-resistance-to-many-simultaneous-TCP-connecti.patch \
        package/network/services/dnsmasq/patches/010-Fix-logic-error-in-TFTP-caching.patch \
        package/network/services/dnsmasq/patches/011-Fix-off-by-one-bounds-check-in-DHCPv6-FQDN-option.patch \
        package/network/services/dnsmasq/patches/012-Fix-DNS-name-buffer-overflow.patch \
        package/network/services/dnsmasq/patches/013-Fix-OOB-heap-write-in-blockdata_read.patch \
        package/network/services/dnsmasq/patches/014-Fix-checks-TFTP-filenames-avoid-directory-escape.patch \
        package/network/services/dnsmasq/patches/015-Return-empty-block-from-blockdata-alloc-zero-len.patch \
        package/network/services/dnsmasq/patches/016-Fix-race-in-TCP-process-to-parent-pipe.patch \
        package/network/services/dnsmasq/patches/017-Fix-use-after-free-in-relay_upstream6.patch \
        package/network/services/dnsmasq/patches/018-Fix-use-after-free-in-send_ra_alias-for-large-router.patch \
        package/network/services/dnsmasq/patches/019-connect-UDP-sockets-to-upstream-DNS-servers-to-mitig.patch \
        package/network/services/dnsmasq/patches/020-Fix-possible-DNSSEC-bypass-in-prove_non_existence_ns.patch \
        package/network/services/dnsmasq/patches/021-Fix-OOB-read-in-find-SOA-attacker-controlled-minTTL.patch \
        package/network/services/dnsmasq/patches/022-Fix-possible-infinite-loop-to-dhcpv6-tag-handling.patch \
        package/network/services/dnsmasq/patches/023-Fix-1-byte-OOB-read-in-edns0.patch \
        package/network/services/dnsmasq/patches/024-Fix-UDP-upstream-socket-bind-before-connect.patch \
        package/network/services/dnsmasq/patches/025-Use-sendto-for-the-shared-server-sockets-again.patch \
        package/network/services/dnsmasq/patches/026-Check-the-SOA-numeric-fields-against-RDLENGTH.patch \
        package/network/services/dnsmasq/patches/027-Drop-DHCPv6-relay-messages-multiple-encaps.patch \
        package/network/services/dnsmasq/patches/028-Fix-DHCP-name-match-DHCP.patch \
        package/network/services/dnsmasq/patches/029-Fix-OOB-1-byte-heap-OOB-read-on-DHCPv6-hostname-code.patch \
        package/network/services/dnsmasq/patches/030-Fix-heap-OOB-write-in-relay_upstream4.patch \
        package/network/services/dnsmasq/patches/031-Fix-DNSSEC-validation-bypass-in-prove_non_existence.patch \
        package/network/services/dnsmasq/patches/032-Only-pre-qualify-some-CNAMEs-from-a-DNAME.patch \
        package/network/services/dnsmasq/patches/033-Two-fixes-for-NSEC3-DNSSEC-validation.patch \
        package/network/services/dnsmasq/patches/034-Fix-DNSSEC-validation-for-next_closest_encloser.patch \
        package/network/services/dnsmasq/patches/035-Fix-two-byte-heap-OOB-write-in-querystr.patch \
        package/network/services/dnsmasq/patches/036-Read-errors-on-the-UDP-sockets-to-upstream-servers.patch \
        package/network/services/dnsmasq/patches/910-local-cname-cache.patch \
        package/network/services/dropbear/patches/920-require-interface-binding.patch \
        package/network/services/dropbear/patches/921-local-login.patch \
        package/network/services/uhttpd/patches/920-local-login-source.patch \
        package/network/utils/uqmi/patches/100-fix-ctl-data-format-request.patch \
        package/system/procd/patches/0001-hotplug-dispatch-only-accept-strings-in-the-env-arra.patch \
        package/system/procd/patches/0002-hotplug-dispatch-only-pass-known-variables-to-hotplu.patch \
        package/system/procd/patches/0004-hotplug-only-accept-uevents-sent-by-the-kernel.patch \
        package/system/procd/patches/0005-hotplug-reject-DEVNAME-values-leaving-dev.patch \
        package/libs/libubox/patches/001-uloop-fix-use-after-free-when-cancelling-interval-ti.patch \
        package/libs/ustream-ssl/patches/001-ustream-ssl-stop-connect-attempts-after-the-stream-w.patch \
        package/libs/ustream-ssl/patches/002-ustream-ssl-do-not-send-pending-data-to-a-peer-rejec.patch \
        package/network/services/hostapd/patches/008-VLAN-step-the-station-s-own-group-state-machine.patch \
        package/network/services/hostapd/patches/040-Require-network_ctx-and-AKMP-match-for-accepting-PMK.patch \
        package/network/services/hostapd/patches/041-SAE-Fix-crash-due-to-NULL-pointer-dereference-in-H2E.patch \
        package/network/services/hostapd/patches/042-mesh-Reject-AMPE-MIC-element-with-length-AES_BLOCK_S.patch \
        package/network/services/hostapd/patches/043-RADIUS-Fix-Message-Authenticator-attribute-validatio.patch \
        package/network/services/hostapd/patches/900-bpirouter-nl80211-scan-timeout-of-removed-bss.patch \
        package/network/services/hostapd/patches/927-FT-use-the-VLAN-ID-of-the-PSK-with-ft_psk_generate_local.patch \
        package/utils/ucode/patches/140-source-close-the-file-of-a-source-after-its-compilation.patch \
        >/dev/null 2>&1 || return 1
}

# Pinned feeds skip updates. Undo only exact outputs of the superseded
# Tailscale 1.98.3 and Go 1.26.11 patches, including interrupted prepares.
bpir_unapply_legacy_packages() (
    cd "$1" || exit 1
    [ "$(git rev-parse --show-toplevel)" = "$(pwd -P)" ] || exit 1
    [ "$(git rev-parse HEAD)" = 093d551675b1119a06ef224d419905e8d6b2af1a ] || exit 0
    local path digest
    while read -r digest path; do
        [ -f "$path" ] && [ ! -L "$path" ] || continue
        [ "$(sha256sum "$path" | cut -d' ' -f1)" = "$digest" ] || continue
        git diff --cached --quiet -- "$path" || exit 1
        case "$path" in
            */Makefile) git restore --source=HEAD --worktree -- "$path" || exit 1 ;;
            *.patch) rm -- "$path" || exit 1 ;;
        esac
    done <<'LEGACY'
ecd01b026ab80397e3b44eea16ba325ed4ae233de337711fd68675bc2c378211 net/tailscale/Makefile
ec5ea21673777b83bbd180c99bffe335a747d77bb25eb7963b228b84857421ae net/tailscale/Makefile
cb4fb36e1fa22b82d91521a90b6037a896993f9458dbe18fdb6d6ac410771720 net/tailscale/Makefile
533b2120ab082498f4699602b84be9fcf367d9f85196083ef98f597dff991d53 net/tailscale/patches/100-bpirouter-mwan-routing.patch
e57b33431afa7eb152c773e10541b93e73c4a33894103104208d509530bdb3e4 net/tailscale/patches/102-self-key-expiry-status.patch
e786acf9bf2b5ab0f6f33057c9c37d0dd063c097729cc3fd707b287b9f33c1f5 lang/golang/golang1.26/Makefile
LEGACY
)
