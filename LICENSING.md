# Licensing boundaries

> This document describes the licences applicable to each part of this repository.
> If it conflicts with the root `LICENSE`, **this document takes precedence**:
> proprietary terms in `LICENSE` apply only to material identified here as proprietary.

This repository has mixed licensing: modifications to third-party GPL works,
build scripts required for their corresponding source, and genuinely independent
proprietary material. A single EULA cannot cover everything: GPLv2 section 6
prohibits further restrictions on the rights granted by the GPL.

## 1. Directory-level scope

| Path | Licence | Notes |
|---|---|---|
| `patches/**/kernel/` | **GPL-2.0** (Linux) | Linux kernel modifications; derivative works |
| `patches/**/uboot/` | **GPL-2.0+** (U-Boot) | U-Boot modifications; some files have other licences, as indicated by the modified file's SPDX header |
| `patches/**/atf/`<br>ATF-related files in `patches/**/base-files/` | **BSD-3-Clause** (TF-A) | ARM Trusted Firmware is not GPL and must not be labelled GPL-2.0 |
| firewall4 files modified by `patches/common/base-files/008-firewall4-product-lock.patch` and `014-firewall4-lan-syn-limit.patch` | **ISC** (firewall4) | The embedded patches retain the upstream firewall4 licence |
| Dropbear C changes in `patches/common/base-files/011-local-admin-startup.patch`, `012-dropbear-login-limit.patch` and `017-dropbear-2026.95.patch` | **MIT** (Dropbear) | The embedded patches follow the upstream Dropbear licence |
| `patches/common/luci/` | **Apache-2.0** | LuCI dispatcher changes follow the upstream licence |
| uhttpd proc.c change in `patches/common/base-files/013-uhttpd-login-source.patch` | **ISC** | The embedded patch follows the upstream uhttpd licence |
| ustream-ssl C changes in `patches/common/base-files/020-ustream-ssl-security.patch` | **ISC** (ustream-ssl) | The embedded patches follow the upstream ustream-ssl licence |
| hostapd C changes in `patches/common/base-files/021-hostapd-security.patch` and `029-hostapd-scan-timeout.patch` | **BSD-3-Clause** (hostapd) | The embedded patches follow the upstream hostapd licence. Of OpenWrt's glue sources, `ubus.c` and `ubus.h` state the BSD licence in their headers; `ucode.c` carries no licence notice, and the package declares BSD-3-Clause |
| procd C changes in `patches/common/base-files/019-procd-security.patch` | **LGPL-2.1** (procd) | The embedded patches follow the upstream procd licence |
| ucode C changes in `patches/common/base-files/027-ucode-source-close.patch` | **ISC** (ucode) | The embedded patch follows the upstream ucode licence |
| libubox C change in `patches/common/base-files/028-libubox-uloop-interval.patch` | **ISC** (libubox) | The embedded patch follows the licence stated in the header of `uloop-epoll.c` |
| uqmi C change in `patches/common/base-files/006-uqmi-data-format-evidence.patch` | **LGPL-2.0-or-later** (uqmi) | The embedded patch follows the licence stated in the header of `uqmi/commands.c` |
| Other files in `patches/**/base-files/` | **GPL-2.0** (OpenWrt) | Excludes the TF-A, firewall4, Dropbear, uhttpd, ustream-ssl, hostapd, procd, ucode, libubox and uqmi source changes above. Includes filogic.mk and package Makefiles |
| `patches/**/packages/` | **Licence of the modified upstream file** | Package patches retain upstream attribution and licence notices; see section 1.1 |
| `scripts/**` | **GPL-2.0** | See section 2 |
| `config/**` | **GPL-2.0** | See section 2 |
| `env-templates/**` | **GPL-2.0** | Also used in image generation |
| `flashkit/bin/mtk_uartboot-*`<br>`flashkit/src/**` | **AGPL-3.0-only** | Third-party tool; complete source and licence text are supplied |
| Brand identifiers, trademarks and logos | **All rights reserved** | See section 4 |

`openwrt/` and `output/` are not version-controlled; they contain the upstream
checkout and build outputs respectively.

### 1.1 Attribution for patches

Except for the entries below, the patches are original work by this project.
Their common upstream baseline is the OpenWrt `url`, `tag` and `commit` in
`RELEASE-INPUTS.lock.json`; it is recorded once rather than repeated per patch.

These patches contain third-party copyrighted material. Attribution is retained
inside each patch and distributed with it. Filenames are listed individually.

| Patch | Copyright holder | Attribution location | Origin |
|---|---|---|---|
| `common/kernel/988-ipv4-free-inet_opt-and-ireq_opt-after-an-RCU-grace-period.patch` | Linux kernel contributors (Eric Dumazet) | Retained `From:` and `Signed-off-by:` lines in the patch | Linux stable 6.12.113 commit `11a03ce3c4a6` (upstream `e3f33b0a1d89`), fix for CVE-2026-98432, unmodified |
| `common/packages/007-tailscale-product-service.patch` | Google LLC; CZ.NIC z.s.p.o.; Ning | Retained and added `Copyright` lines and SPDX header in `tailscale.init` | Adapted from OpenWrt packages `net/tailscale/files/tailscale.init` (Apache-2.0); the package Makefile retains its upstream GPLv2 licence |
| `980-net-phy-add-PHY_DETACH_NO_HW_RESET-flag.patch`<br>`981-net-phy-as21xxx-flag-PHY_DETACH_NO_HW_RESET.patch`<br>`982-net-phy-as21xxx-corner-case-link-autoneg.patch`<br>`983-net-phy-as21xxx-fix-read_status-speed.patch`<br>`984-net-phy-as21xxx-force-C45-OPs-autoneg.patch`<br>`985-net-phy-as21xxx-c45-read-workaround.patch`<br>(all under `bpi-r4-pro/kernel/`) | Christian Marangi | `From:` / `Signed-off-by:` headers | Taken in full from upstream |
| `bpi-r4-pro/kernel/930-00-760-v6.18-net-phy-introduce-phy_id_compare_model-PHY-ID-helper.patch`<br>`bpi-r4-pro/kernel/930-01-761-v6.19-net-phy-mxl-gpy-add-support-for-mxl86252-and-mxl86282.patch`<br>`bpi-r4-pro/kernel/930-02-762-v7.0-net-dsa-add-tag-format-for-MxL862xx-switches.patch`<br>`bpi-r4-pro/kernel/930-03-763-v7.0-net-mdio-add-unlocked-mdiodev-C45-bus-accessors.patch`<br>`bpi-r4-pro/kernel/930-04-764-v7.0-net-dsa-add-basic-initial-driver-for-MxL862xx-switch.patch`<br>`bpi-r4-pro/kernel/930-05-765-v7.0-net-dsa-mxl862xx-rename-MDIO-op-arguments.patch`<br>`bpi-r4-pro/kernel/930-06-766-v7.0-net-dsa-mxl862xx-don-t-set-user_mii_bus.patch`<br>`bpi-r4-pro/kernel/930-07-767-v7.0-net-dsa-MxL862xx-don-t-force-enable-MAXLINEAR_GPHY.patch`<br>`bpi-r4-pro/kernel/930-08-768-v7.1-net-dsa-MxL862xx-don-t-force-enable-MAXLINEAR_GPHY.patch`<br>`bpi-r4-pro/kernel/930-09-769-v7.1-net-dsa-mxl862xx-add-CRC-for-MDIO-communication.patch`<br>`bpi-r4-pro/kernel/930-10-770-v7.1-net-dsa-mxl862xx-use-RST_DATA-to-skip-writing-zero-w.patch`<br>`bpi-r4-pro/kernel/930-11-771-v7.1-net-dsa-mxl862xx-cancel-pending-work-on-probe-error.patch`<br>`bpi-r4-pro/kernel/930-12-772-v7.1-net-dsa-move-dsa_bridge_ports-helper-to-dsa.h.patch`<br>`bpi-r4-pro/kernel/930-13-773-v7.1-net-dsa-add-bridge-member-iteration-macro.patch`<br>`bpi-r4-pro/kernel/930-14-774-v7.1-dsa-tag_mxl862xx-set-dsa_default_offload_fwd_mark.patch`<br>`bpi-r4-pro/kernel/930-15-775-v7.1-net-dsa-mxl862xx-implement-bridge-offloading.patch`<br>`bpi-r4-pro/kernel/930-16-776-v7.1-net-dsa-mxl862xx-reject-DSA_PORT_TYPE_DSA.patch`<br>`bpi-r4-pro/kernel/930-17-777-v7.1-net-dsa-mxl862xx-don-t-skip-early-bridge-port-config.patch`<br>`bpi-r4-pro/kernel/930-18-778-v7.1-net-dsa-mxl862xx-implement-VLAN-functionality.patch`<br>`bpi-r4-pro/kernel/930-19-779-v7.1-net-dsa-mxl862xx-add-ethtool-statistics-support.patch`<br>`bpi-r4-pro/kernel/930-20-780-v7.1-net-dsa-mxl862xx-implement-.get_stats64.patch`<br>`bpi-r4-pro/kernel/930-99-730-10-v6.19-net-phy-mxl-gpy-add-support-for-MxL86211C.patch`<br>`bpi-r4-pro/kernel/931-01-760-01-net-dsa-mxl862xx-store-firmware-version-for-feature-.patch`<br>`bpi-r4-pro/kernel/931-02-760-02-net-dsa-mxl862xx-move-phylink-stubs-to-mxl862xx-phyl.patch`<br>`bpi-r4-pro/kernel/931-03-760-03-net-dsa-mxl862xx-move-API-macros-to-mxl862xx-host.h.patch`<br>`bpi-r4-pro/kernel/931-04-760-04-net-dsa-mxl862xx-add-support-for-SerDes-ports.patch`<br>`bpi-r4-pro/kernel/931-05-760-05-net-dsa-mxl862xx-add-SerDes-ethtool-statistics.patch`<br>`bpi-r4-pro/kernel/931-06-760-06-net-dsa-mxl862xx-trap-link-local-and-multicast-snoop.patch`<br>`bpi-r4-pro/kernel/931-07-760-07-net-dsa-mxl862xx-warn-about-old-firmware-default-PCE.patch`<br>`bpi-r4-pro/kernel/931-08-760-08-net-dsa-add-802.1Q-VLAN-based-tag-driver-for-MxL862x.patch`<br>`bpi-r4-pro/kernel/931-09-760-09-net-dsa-mxl862xx-add-link-aggregation-support.patch`<br>`bpi-r4-pro/kernel/931-10-760-10-net-dsa-mxl862xx-add-support-for-mirror-port.patch`<br>`bpi-r4-pro/kernel/931-11-760-11-net-dsa-wire-flash_update-devlink-callback-to-driver.patch`<br>`bpi-r4-pro/kernel/931-12-760-12-net-dsa-mxl862xx-add-SMDIO-clause-22-register-access.patch`<br>`bpi-r4-pro/kernel/931-13-760-13-net-dsa-mxl862xx-add-devlink-flash_update-and-info_g.patch`<br>`bpi-r4-pro/kernel/931-14-760-14-net-dsa-mxl862xx-implement-port-MTU-configuration.patch`<br>`bpi-r4-pro/kernel/931-15-760-15-net-dsa-mxl862xx-support-BR_HAIRPIN_MODE-bridge-flag.patch`<br>`bpi-r4-pro/kernel/931-16-760-16-net-dsa-mxl862xx-support-BR_ISOLATED-bridge-flag.patch`<br>`bpi-r4-pro/kernel/931-17-760-17-DO-NOT-SUBMIT-net-dsa-mxl862xx-re-introduce-PCE-work.patch`<br>`bpi-r4-pro/kernel/931-18-760-18-DO-NOT-SUBMIT-net-dsa-mxl862xx-legacy-SFP-API-fallba.patch`<br>`bpi-r4-pro/kernel/931-19-760-19-DO-NOT-SUBMIT-net-dsa-mxl862xx-increase-CMD-timeout.patch` | Contributors named in each patch's `From:` / `Signed-off-by:` headers | Patch headers and retained `Copyright` lines in added files | Taken file by file from OpenWrt upstream; exact sources are recorded in `patches/bpi-r4-pro/MXL862XX-UPSTREAM.md` |
| `bpi-r4-pro/kernel/990-add-bpi-r4-pro-8x.patch`<br>`bpi-r4-pro/uboot/450-add-bpi-r4-pro-8x.patch` | MediaTek Inc. | Retained `Copyright` lines in added files | Written by this project, derived from MediaTek reference DTS files |
| `bpi-r4-pro-4e/kernel/990-add-bpi-r4-pro-4e.patch`<br>`bpi-r4-pro-4e/uboot/450-add-bpi-r4-pro-4e.patch` | MediaTek Inc. | Retained `Copyright` lines in added files | Written by this project, derived from MediaTek reference DTS files |
| `bpi-r4-mini/kernel/995-net-phy-add-Airoha-AN8811HB-PHY.patch` | Airoha Technology Corp. | Retained `From:` line and the `Copyright` and SPDX lines in the added file | Vendor patch "[v5] net: phy: airoha: add an8811hb driver support" by Mason Chang (MediaTek), GPL-2.0+; the download location of the copy used here was not recorded |
| `bpi-r4-mini/uboot/471-add-bpi-r4-mini.patch` | MediaTek Inc. | Retained `Copyright` lines in added files | Written by this project, derived from OpenWrt's BPI-R4 Lite U-Boot files, which derive from MediaTek reference DTS files |

The patches below are backports. Each reproduces the named commit, or the named
directory as of the named commit, from the `openwrt-25.12` branch of
`github.com/openwrt/openwrt` or `github.com/openwrt/packages` on top of the pinned
baseline; the libubox row names a commit of the libubox repository instead. They are
not original work by this project. Where a backport adds upstream patch files, each
file keeps its own attribution lines; these sit one level down in the patch, behind a
leading `+`.

| Patch | Upstream source | Third-party material in the patch | Changes by this project |
|---|---|---|---|
| `common/base-files/015-busybox-security.patch`<br>`common/base-files/015-busybox-security-backports.patch` | openwrt `package/utils/busybox` at commit `b8e9f5fbd877` (two commits, from `20a90b487bbc`) | 14 BusyBox patches with their `From:` and `Signed-off-by:` lines (Denys Vlasenko and the other authors named in each); the package Makefile and two refreshed patches | None |
| `common/base-files/016-dnsmasq-security.patch`<br>`common/base-files/016-dnsmasq-security-backports.patch` | openwrt `package/network/services/dnsmasq` at commit `ff0eef33700e` (five commits, from `514fad5218ed`) | 36 dnsmasq patches with their `From:` lines (Simon Kelley and the other authors named in each); the package Makefile and two refreshed patches | None |
| `common/base-files/017-dropbear-2026.95.patch` | openwrt `package/network/services/dropbear` at commit `6a86e76c4d66` (eight commits, from `bc3c7dab5b04`) | The package Makefile, Config.in and OpenWrt's patch set for Dropbear: nine patches removed, six refreshed | None |
| `common/base-files/018-mbedtls-3.6.8.patch` | openwrt commit `fed79f986e3e` | The package Makefile; one OpenWrt patch removed | None |
| `common/base-files/019-procd-security.patch` | openwrt commit `5299b4cf6ea6` | Four procd patches with their `From:` and `Signed-off-by:` lines (Hauke Mehrtens); the package Makefile | None |
| `common/base-files/020-ustream-ssl-security.patch` | openwrt commit `7f9fa5fa0fb6` | Two ustream-ssl patches with their `From:` and `Signed-off-by:` lines (Felix Fietkau, Hauke Mehrtens); the package Makefile | None |
| `common/base-files/021-hostapd-security.patch` | openwrt `package/network/services/hostapd` at commit `be3d18fc70e5` (thirteen commits, from `cf2cae90b4ff`) | Six hostapd patches with their `From:` and `Signed-off-by:` lines (Jouni Malinen, Mingyu Jung, Jimi Chen, Amarnath Hullur Subramanyam, Christopher Hill, Oldřich Jedlička); `050-Fix-OpenWrt-13156.patch` (Stijn Tintel) removed, `600-ubus_support.patch` changed and four patches refreshed by OpenWrt; OpenWrt's ubus and ucode glue sources; the package Makefile | None |
| `common/base-files/022-odhcpd-2026.12.14.patch` | openwrt commit `05543b3ae572` | The package Makefile | None |
| `common/base-files/023-openssl-3.5.10.patch` | openwrt commit `66585a82c524` | The package Makefile | None |
| `common/base-files/024-libiwinfo-2026.12.16.patch` | openwrt `package/network/utils/iwinfo` at commit `b0bd55820215` (three commits, from `a262c82c7490`) | The package Makefile and one refreshed patch | None |
| `common/base-files/025-uhttpd-2026.11.05.patch` | openwrt `package/network/services/uhttpd` at commit `d4cb70225853` (two commits, from `5c334c12e26e`) | The package Makefile, the default configuration and the init script | None |
| `common/base-files/026-ca-certificates-20261130.patch` | openwrt `package/system/ca-certificates` at commit `c6ff76ebae37` (two commits, from `4a686570eb64`) | The package Makefile | None |
| `common/base-files/027-ucode-source-close.patch` | openwrt `package/utils/ucode` at commit `3ba977cd0d0f` (two commits, from `eef4b2926bd1`) | One ucode patch, its header kept as upstream wrote it: the `From:` line (Jo-Philipp Wich), the `Co-Authored-By:` trailer and the diffstat; the package Makefile | Refreshed for the pinned ucode 2026-01-16, with a note line added to the header: the `compiler.c` hunk for static imports leaves out the precompiled-module branch, which that revision does not have. The `index` lines of the four files that differ in that revision (`compiler.c`, `lib.c`, `program.c`, `types.c`) and the line numbers of the `compiler.c` and `program.c` hunks follow the pinned base; all other hunks are unchanged. Release number set by this project |
| `common/base-files/028-libubox-uloop-interval.patch` | libubox commit `e2fa9dcf67a8` (`master` of `github.com/openwrt/libubox`; not in `openwrt-25.12` as of 2026-12-28) | One libubox patch with its `From:` and `Signed-off-by:` lines (Felix Fietkau); the package Makefile | Release number set by this project; the patch itself is unchanged |
| `common/openwrt/012-mt76-mt7915-rx-search.patch` | openwrt `package/kernel/mt76` at commit `9f2187544705` | One mt76 patch, its header kept as upstream wrote it: the `From:` and `Signed-off-by:` lines (Felix Fietkau, Hauke Mehrtens) and the `Assisted-by:` trailer; the package Makefile | None |
| `common/packages/011-golang-1.27.5.patch` | packages commit `5c60c706cacd` | The golang1.27 Makefile | None |
| `common/packages/015-nginx-1.30.9.patch` | packages `net/nginx/patches` at commit `943a1cb38ef3` | Four refreshed nginx patches | Version 1.30.9 and its hash are set by this project; the branch has 1.30.7 |
| `common/packages/016-openvpn-2.7.10.patch` | packages `net/openvpn` at commit `943a1cb38ef3` | The package Makefile and one refreshed patch | None |

The root `LICENSE` copyright notice applies only to this project's original
contributions. It does not claim copyright over the third-party material above.

The following command lists patches containing third-party copyright or sign-off
lines. The results must agree with the first table; an unlisted file is an attribution gap.
It does not print the backports, whose attribution lines carry a leading `+`.

```sh
find patches -name '*.patch' | LC_ALL=C sort | xargs grep -lE \
    '^(From: |Signed-off-by: )|^\+.*(Copyright|SPDX-FileCopyrightText)'
```

## 2. Why scripts and configurations use GPL-2.0

GPLv2 section 3 defines complete corresponding source to include:

> plus the scripts used to control compilation and installation of the executable

`prepare.sh`, `build-full.sh`, `boards.sh` and `config/*.config` control
compilation and installation of this firmware. They must be supplied with the
GPL binaries, with recipients free to use, modify and redistribute them.
Otherwise, additional restrictions would be imposed on GPL rights.

These files therefore use **GPL-2.0**. Copyright remains with the author;
licensing does not transfer ownership.

This does not change the status of `bpirouter-ui` (Go backend and Vue frontend).
It is an independent program invoked through exec, does not link GPL libraries
(`CGO_ENABLED=0`), and is treated as aggregation rather than a derivative work.
It remains proprietary. See the README supplied with this source.

## 3. Non-source binary inputs

No non-source firmware blob is carried in this source repository.

The AS21xxx PHY firmware is installed by the upstream
`aeonsemi-as21xxx-firmware` package as `/lib/firmware/as21x1x_fw.bin`, with its
upstream licence. Upstream `WHENCE` records it as `Licence: Redistributable`,
with `LICENSE.aeonsemi`. That licence allows use and redistribution for devices
containing AEONSEMI silicon products, but excludes distribution as part of the
Linux kernel or in another form requiring these files themselves to be covered
by the GNU GPL. The firmware is therefore not linked into vmlinux, which matches
OpenWrt upstream. See `config/blob-licences.json`.

## 4. Trademarks and branding

The BpiRouter name, logo and brand identifiers are not licensed by any software
licence. The GPL grants copyright permissions, not trademark permissions;
retaining brand rights is therefore not inconsistent with the GPL.

Trademark terms must not restrict modification or redistribution of GPL-covered
code itself. Requiring derivative products not to use this project's branding
does not entitle the project to forbid changes to its kernel patches.

## 5. GPL compliance

The corresponding-source delivery process is described in the README supplied with this source.
