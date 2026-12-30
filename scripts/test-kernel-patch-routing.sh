#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/lib/kernel-patch-routing.sh"

REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
R4_PRO_KERNEL_DIR="$REPO_ROOT/patches/bpi-r4-pro/kernel"

# Keep the vendored series complete in the filesystem used by a build.
# The two series counts are part of the upstream import documented by
# MXL862XX-UPSTREAM.md.
shopt -s nullglob
backport_patches=("$R4_PRO_KERNEL_DIR"/930-*.patch)
pending_patches=("$R4_PRO_KERNEL_DIR"/931-*.patch)
[ "${#backport_patches[@]}" -eq 22 ] || {
    echo "FAIL: R4-Pro MxL backport inventory has ${#backport_patches[@]} patches, expected 22" >&2
    exit 1
}
[ "${#pending_patches[@]}" -eq 19 ] || {
    echo "FAIL: R4-Pro MxL pending inventory has ${#pending_patches[@]} patches, expected 19" >&2
    exit 1
}
[ -f "$REPO_ROOT/patches/bpi-r4-pro/MXL862XX-UPSTREAM.md" ] || {
    echo "FAIL: R4-Pro MxL source/provenance document is missing" >&2
    exit 1
}
[ ! -e "$R4_PRO_KERNEL_DIR/994-mxl862xx-dsa-driver.patch" ] || {
    echo "FAIL: retired vendor MxL driver patch 994 is still present" >&2
    exit 1
}
[ ! -e "$R4_PRO_KERNEL_DIR/995-net-dsa-mxl862xx-core.patch" ] || {
    echo "FAIL: retired vendor MxL core patch 995 is still present" >&2
    exit 1
}

board_kernel_dir="/fixture/patches/bpi-r4-pro/kernel"
common_kernel_dir="/fixture/patches/common/kernel"

assert_route() {
    local expected="$1"
    local source_dir="$2"
    local basename="$3"
    local got

    got="$(bpir_kernel_patch_route "$source_dir" "$board_kernel_dir" "$basename")"
    [ "$got" = "$expected" ] || {
        echo "FAIL: $basename routed to '$got', expected '$expected'" >&2
        exit 1
    }
}

assert_route backport "$board_kernel_dir" 930-upstream.patch
assert_route pending "$board_kernel_dir" 931-upstream.patch
assert_route target "$board_kernel_dir" 996-board-dts.patch
assert_route target "$common_kernel_dir" 010-common-fix.patch

if bpir_kernel_patch_route "$common_kernel_dir" "$board_kernel_dir" 930-misplaced.patch >/dev/null; then
    echo "FAIL: a generic 930 patch outside the board stack was accepted" >&2
    exit 1
fi
if bpir_kernel_patch_route "$common_kernel_dir" "$board_kernel_dir" 931-misplaced.patch >/dev/null; then
    echo "FAIL: a generic 931 patch outside the board stack was accepted" >&2
    exit 1
fi

echo "PASS: kernel patch routing is layer-aware, complete and fail-closed"
