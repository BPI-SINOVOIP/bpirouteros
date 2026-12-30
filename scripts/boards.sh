#!/bin/bash
# Copyright (C) 2026 Ning <mimallaus@gmail.com>
# boards.sh — Per-board build definitions. Source this file, then call board_init <board>.
#
# Firmware A/B / recovery params. One shared logic,
# one template; each board only supplies parameters. Fields:
#   SOC            mt7981b|mt7986a|mt7987a|mt7988a
#   PROD_MEDIUM    product run medium: emmc|nand
#   AB_SUBSTRATE   A/B substrate: mmc-part|ubi-vol
#   ENV_LOC        u-boot env location: mmc|ubi
#   PROVISION_SRC  install source: sd|snand-factory|factory.ubi|tftp
#   AB_POLICY      ab | single+recovery
#   NAND_SIZE      raw NAND size (golden/recovery sizing)
#   AB_ENABLED     yes = enable A/B firmware rollback and provisioning.
#   RAM_BL2        ATF variant of the UART-boot BL2 in the flash kit of the
#                  NAND-provisioned boards; "<soc>-ram-ddr4" unless set.
# env-seed params (consumed by build-full.sh when AB_ENABLED=yes & PROVISION_SRC=sd):
#   ENV_SIZE           CONFIG_ENV_SIZE, mkenvimage -s
#   ENV_SEED_OFFSET_MB offset in sdcard.img to drop the env image (inside the
#                      provisioning install region so it rides SD->NAND->eMMC)
#   ENV_DEFCONFIG_TAG  build_dir path tag locating tools/mkenvimage + the defenv
#   ENV_DEFENV_NAME    defenv filename under defenvs/

# Product families: r4, r4-lite, r4-mini, r4-pro (8X/4E), r3, r3-mini, openwrt-one.
# These span 3 provisioning archetypes:
#   (1) SD installer -> eMMC product : r4, r4-pro, r4-lite, r3
#   (2) no-SD, snand-factory -> eMMC : r3-mini, r4-mini
#   (3) NAND-only, A/B in UBI         : openwrt-one
# NOT built: OpenWrt's device id "bananapi_bpi-r4-poe" is not a PoE board and not
# a board at all -- its DEVICE_MODEL is "BPi-R4 2.5GE", its DTS is
# mt7988a-bananapi-bpi-r4-2g5, and it calls Device/bananapi_bpi-r4-common, i.e.
# it is the R4 fitted with a 2.5GbE PHY, differing only by
# mt7988-2p5g-phy-firmware. Only the upstream identifier says "poe".
# r4-pro (BPI-R4 Pro 8X, MT7988A) support comes from mainline (Frank-w) DTS and
# OpenWrt PR #21083, back-ported to kernel 6.12; its A/B logic follows r4.
# pkg_arch is the architecture OpenWrt builds PACKAGES for, which is not the
# board's CPU subtype. filogic uses the lowest common denominator across the
# subtarget -- aarch64_cortex-a53 -- so r4/r4-lite/r4-pro (a73 cores) still get
# a53 packages, and bin/packages/aarch64_cortex-a73/ never exists.
#
# ARCH below is the CPU subtype and is informational. Anything that looks up a
# package path must use pkg_arch rather than the CPU subtype.
#
# Read from the prepared tree rather than hardcoded, so it follows a target
# change instead of needing to be remembered.
pkg_arch() {
    local cfg="${BPIR_WORK_DIR:-$(dirname "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")/openwrt}/.config"
    local a
    a=$(sed -n 's/^CONFIG_TARGET_ARCH_PACKAGES="\(.*\)"$/\1/p' "$cfg" 2>/dev/null | head -1)
    echo "${a:-aarch64_cortex-a53}"
}

# feed_dir resolves the bpirouter feed from feeds.conf, which is the only thing
# OpenWrt actually consults. Deriving it here means the staging path and the
# path the build reads cannot disagree -- they have one source.
#
# src-link values are relative to openwrt/feeds/.
feed_dir() {
    local build_dir conf link
    build_dir="${BPIR_BUILD_DIR:-$(dirname "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")}"
    conf="$build_dir/feeds.conf"
    [ -f "$conf" ] || { echo "feed_dir: no feeds.conf at $conf" >&2; return 1; }
    link=$(sed -n 's/^src-link[[:space:]]\+bpirouter[[:space:]]\+//p' "$conf" | head -1)
    [ -n "$link" ] || { echo "feed_dir: feeds.conf has no bpirouter src-link" >&2; return 1; }
    case "$link" in
        /*) echo "$link" ;;
        *)  python3 -c "import os,sys; print(os.path.normpath(os.path.join(sys.argv[1], sys.argv[2])))" \
                "$build_dir/openwrt/feeds" "$link" ;;
    esac
}

# VALID_BOARDS is the set of boards in the release; each must be buildable.
VALID_BOARDS="bpi-r4  bpi-r4-lite  bpi-r3  bpi-r3-mini  openwrt-one  bpi-r4-pro"

# Boards known to these scripts but not part of the selected release.
# bpir_select_release_boards moves them into the release set by version; the
# lock must match it.
PLANNED_BOARDS="bpi-r4-pro-4e bpi-r4-mini"

# R4-Pro 4E joins at v1.5.0 and R4-Mini A at v1.7.0, including RCs. The set
# only grows, so admission is a version floor, not a list of releases.
bpir_select_release_boards() {
    VALID_BOARDS="bpi-r4 bpi-r4-lite bpi-r3 bpi-r3-mini openwrt-one bpi-r4-pro"
    PLANNED_BOARDS="bpi-r4-pro-4e bpi-r4-mini"
    local n='(0|[1-9][0-9]*)'
    if [[ "$1" =~ ^v$n\.$n\.$n(-rc[1-9][0-9]*)?$ ]] &&
        (( BASH_REMATCH[1] > 1 || (BASH_REMATCH[1] == 1 && BASH_REMATCH[2] >= 5) )); then
        VALID_BOARDS+=" bpi-r4-pro-4e"
        PLANNED_BOARDS="bpi-r4-mini"
        if (( BASH_REMATCH[1] > 1 || BASH_REMATCH[2] >= 7 )); then
            VALID_BOARDS+=" bpi-r4-mini"
            PLANNED_BOARDS=""
        fi
    fi
}

board_init() {
    BOARD="$1"
    # A/B defaults; per-board case overrides. AB_ENABLED=no => env-seed skipped,
    # the case for boards without A/B parameters.
    SOC=""; PROD_MEDIUM=""; AB_SUBSTRATE=""; ENV_LOC=""; PROVISION_SRC=""
    AB_POLICY=""; NAND_SIZE=""; AB_ENABLED="no"
    # A board that answers board_init but cannot yet produce an image says so here,
    # so the refusal does not surface later as a missing config file.
    BOARD_IMPLEMENTED="yes"
    ENV_SIZE=""; ENV_SEED_OFFSET_MB=""; ENV_DEFCONFIG_TAG=""; ENV_DEFENV_NAME=""
    RAM_BL2=""
    case "$BOARD" in
        bpi-r4)
            PROFILE="bananapi_bpi-r4"
            ARCH="aarch64_cortex-a73"
            TARGET="mediatek/filogic"
            # MT7996 tri-band Wi-Fi 7; kmod-mt7996-233-firmware is the 233MHz radio variant
            WIFI_PKGS="kmod-mt7996e kmod-mt7996-firmware kmod-mt7996-233-firmware mt7988-wo-firmware wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7988a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="sd"; AB_POLICY="ab"; NAND_SIZE="128M"
            AB_ENABLED="yes"
            ENV_SIZE="0x40000"; ENV_SEED_OFFSET_MB="25"
            ENV_DEFCONFIG_TAG="bananapi_bpi-r4-emmc"; ENV_DEFENV_NAME="bananapi_bpi-r4_emmc_env"
            ;;
        bpi-r4-lite)
            # BPi-R4 Lite — MT7987A SoC (not MT7988A), Wi-Fi 7, no Aquantia 10G
            PROFILE="bananapi_bpi-r4-lite"
            ARCH="aarch64_cortex-a73"
            TARGET="mediatek/filogic"
            WIFI_PKGS="kmod-mt7996e kmod-mt7996-firmware kmod-mt7996-233-firmware mt7987-2p5g-phy-firmware wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7987a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="sd"; AB_POLICY="ab"; NAND_SIZE="128M"
            AB_ENABLED="yes"
            ENV_SIZE="0x40000"; ENV_SEED_OFFSET_MB="25"   # r4-lite eMMC env = R4/R3 layout (0x40000 @ 0x400000/0x440000)
            ENV_DEFCONFIG_TAG="bananapi_bpi-r4-lite-emmc"; ENV_DEFENV_NAME="bananapi_bpi-r4-lite_emmc_env"
            ;;
        bpi-r3)
            PROFILE="bananapi_bpi-r3"
            ARCH="aarch64_cortex-a53"
            TARGET="mediatek/filogic"
            # MT7986A integrated Wi-Fi 6; kmod-mt7986-firmware + WO offload firmware
            WIFI_PKGS="kmod-mt7915e kmod-mt7986-firmware mt7986-wo-firmware wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7986a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="sd"; AB_POLICY="ab"; NAND_SIZE="128M"
            AB_ENABLED="yes"
            ENV_SIZE="0x40000"; ENV_SEED_OFFSET_MB="25"   # R3 eMMC env = R4 layout (0x40000 @ 0x400000/0x440000)
            ENV_DEFCONFIG_TAG="bananapi_bpi-r3-emmc"; ENV_DEFENV_NAME="bananapi_bpi-r3_emmc_env"
            ;;
        bpi-r3-mini)
            # BPI-R3 Mini (schematic BPI-R3mini-V10) — MT7986A, eMMC + SPI-NAND,
            # NO SD slot; Airoha EN8811H 2.5G PHY. Archetype 2: provisioning via
            # snand-factory (no SD installer hop). Pkgs mirror r3 + en8811.
            PROFILE="bananapi_bpi-r3-mini"
            ARCH="aarch64_cortex-a53"
            TARGET="mediatek/filogic"
            WIFI_PKGS="kmod-mt7915e kmod-mt7986-firmware mt7986-wo-firmware kmod-phy-airoha-en8811h wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7986a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="snand-factory"; AB_POLICY="ab"; NAND_SIZE="128M"
            AB_ENABLED="yes"
            ;;
        openwrt-one)
            PROFILE="openwrt_one"
            ARCH="aarch64_cortex-a53"
            TARGET="mediatek/filogic"
            # MT7981B integrated Wi-Fi 6 dual-band + Airoha EN8811H 2.5G WAN PHY
            WIFI_PKGS="kmod-mt7915e kmod-mt7981-firmware mt7981-wo-firmware kmod-phy-airoha-en8811h wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7981b"; PROD_MEDIUM="nand"; AB_SUBSTRATE="ubi-vol"
            ENV_LOC="ubi"; PROVISION_SRC="factory.ubi"; AB_POLICY="ab"; NAND_SIZE="256M"  # SPI-NAND holds the whole system incl A/B; two 48 MiB overlays and two 64 MiB FIT volumes
            AB_ENABLED="yes"
            ;;
        bpi-r4-pro)
            # BPI-R4 Pro 8X (schematic BPI-R4Pro-V10) — MT7988A like r4, 8GB DDR4,
            # eMMC + 256M SPI-NAND (W25N02GV) + microSD. Archetype 1 (SD->eMMC); A/B
            # logic reuses r4.
            # ATF (PLAT=mt7988, DDR4) and ramoops@0x42ff0000 reuse r4 as-is (vendor
            # BSP boot log confirms 8GB DDR4 trains + pstore at 0x42ff0000).
            # MxL862xx and AS21xxx are modules. START=19 makes a bounded PHY
            # preparation attempt, then loads the switch once, without rebinding it.
            # PHY readiness requires the firmware-backed driver, not just a netdev.
            # Integer-second polling supports BusyBox without FEATURE_FLOAT_SLEEP.
            # LAN: lan1, mxl_lan0..4; WAN: eth1; lan4 is the GbE FPC header.
            # Patch 999 disables unrouted internal-switch ports; 999a adds PWM fan
            # control for the two non-inverted headers on channel 0.
            PROFILE="bananapi_bpi-r4-pro-8x"
            ARCH="aarch64_cortex-a73"
            TARGET="mediatek/filogic"
            # WiFi NIC = BE14/MT7996 family (same as r4). The 2.5G/10G PHY support is
            # in-tree via kernel patches, so no extra WIFI_PKGS entries are needed.
            WIFI_PKGS="kmod-mt7996e kmod-mt7996-firmware kmod-mt7996-233-firmware mt7988-wo-firmware wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7988a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="sd"; AB_POLICY="ab"; NAND_SIZE="256M"
            AB_ENABLED="yes"
            ENV_SIZE="0x40000"; ENV_SEED_OFFSET_MB="25"   # r4-pro eMMC env = R4 layout (0x40000 @ 0x400000/0x440000)
            ENV_DEFCONFIG_TAG="bananapi_bpi-r4-pro-8x-emmc"; ENV_DEFENV_NAME="bananapi_bpi-r4-pro-8x_emmc_env"
            ;;
        bpi-r4-pro-4e)
            # Second SKU of the R4-Pro family, not a runtime variant of the 8X:
            # 4GB DDR4, no AS21010P, and a boot-time static WAN combo. See
            # CM99.Block Diagram 4E, sheet 21 of BPI-R4Pro-V10-SCH-20250806.pdf
            # bpi-r4-pro means the 8X; every R4-Pro artifact name carries 8x or 4e.
            PROFILE="bananapi_bpi-r4-pro-4e"
            ARCH="aarch64_cortex-a73"
            TARGET="mediatek/filogic"
            SOC="mt7988a"
            WIFI_PKGS="kmod-mt7996e kmod-mt7996-firmware kmod-mt7996-233-firmware mt7988-wo-firmware wpad-mbedtls -wpad-basic-mbedtls"
            PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="sd"; AB_POLICY="ab"; NAND_SIZE="256M"
            ENV_SIZE="0x40000"; ENV_SEED_OFFSET_MB="25"
            ENV_DEFCONFIG_TAG="bananapi_bpi-r4-pro-4e-emmc"; ENV_DEFENV_NAME="bananapi_bpi-r4-pro-4e_emmc_env"
            AB_ENABLED="yes"
            BOARD_IMPLEMENTED="yes"
            ;;
        bpi-r4-mini)
            # BPI-R4 Mini A (schematic BPI-R4mini-V11) -- MT7987A like r4-lite,
            # 2GB DDR4, eMMC + 256M SPI-NAND, NO SD slot. Archetype 2 like
            # r3-mini: the snand-factory image installs the eMMC. LAN is an
            # Airoha AN8811HB (kernel patch 995), WAN the SoC's 2.5G PHY.
            # Release builds from v1.7.0 require this board's own flashkit.
            PROFILE="bananapi_bpi-r4-mini"
            ARCH="aarch64_cortex-a53"
            TARGET="mediatek/filogic"
            # Wi-Fi is an on-board MT7990,
            # which mt7996e drives with its own firmware package.
            WIFI_PKGS="kmod-mt7996e kmod-mt7990-firmware mt7987-2p5g-phy-firmware kmod-phy-airoha-an8811hb wpad-mbedtls -wpad-basic-mbedtls"
            SOC="mt7987a"; PROD_MEDIUM="emmc"; AB_SUBSTRATE="mmc-part"
            ENV_LOC="mmc"; PROVISION_SRC="snand-factory"; AB_POLICY="ab"; NAND_SIZE="256M"
            AB_ENABLED="yes"
            RAM_BL2="mt7987-ram-comb"
            ;;
        *)
            echo "Unknown board: $BOARD"
            echo "Valid boards: $VALID_BOARDS"
            echo "Not in this release: $PLANNED_BOARDS"
            exit 1
            ;;
    esac

    [ -n "$RAM_BL2" ] || RAM_BL2="${SOC%[a-z]}-ram-ddr4"

    # Formal completeness is an exact filename contract: an unrelated eMMC FIP
    # or NOR factory image cannot stand in for the provisioning artifact.
    RELEASE_BASE="openwrt-mediatek-filogic-$PROFILE"
    case "$BOARD" in
        bpi-r4)
            RELEASE_REQUIRED_FILES="
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-sdcard.img.gz
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r4-lite)
            RELEASE_REQUIRED_FILES="
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-nor-bl31-uboot.fip
$RELEASE_BASE-nor-preloader.bin
$RELEASE_BASE-sdcard.img.gz
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r4-pro)
            RELEASE_REQUIRED_FILES="
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-sdcard.img.gz
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r3)
            RELEASE_REQUIRED_FILES="
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-nor-bl31-uboot.fip
$RELEASE_BASE-nor-preloader.bin
$RELEASE_BASE-sdcard.img.gz
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r3-mini)
            RELEASE_REQUIRED_FILES="
mt7986-ram-ddr4-bl2.bin
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-flashkit.tar.gz
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-factory.bin
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        openwrt-one)
            RELEASE_REQUIRED_FILES="
mt7981-ram-ddr4-bl2.bin
$RELEASE_BASE-factory.ubi
$RELEASE_BASE-flashkit.tar.gz
$RELEASE_BASE-initramfs.itb
$RELEASE_BASE-nor-bl31-uboot.fip
$RELEASE_BASE-nor-preloader.bin
$RELEASE_BASE-ram-bl31-uboot.fip
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-factory.bin
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r4-pro-4e)
            # Same media roles, independently SKU-named ordinary comb inputs.
            RELEASE_REQUIRED_FILES="
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-sdcard.img.gz
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        bpi-r4-mini)
            RELEASE_REQUIRED_FILES="
mt7987-ram-comb-bl2.bin
$RELEASE_BASE-emmc-bl31-uboot.fip
$RELEASE_BASE-emmc-gpt.bin
$RELEASE_BASE-emmc-preloader.bin
$RELEASE_BASE-flashkit.tar.gz
$RELEASE_BASE-initramfs-kernel.bin
$RELEASE_BASE-snand-bl31-uboot.fip
$RELEASE_BASE-snand-factory.bin
$RELEASE_BASE-snand-preloader.bin
$RELEASE_BASE-squashfs-sysupgrade.itb
$RELEASE_BASE.manifest"
            ;;
        *)
            # Fail closed: an empty required-file set would treat any set of
            # outputs, including none, as a complete release.
            echo "No release file contract for board: $BOARD" >&2
            exit 1
            ;;
    esac
}
