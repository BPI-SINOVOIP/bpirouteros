#!/usr/bin/env python3
"""Check package reapplication in disposable copies of the pinned checkouts."""
from pathlib import Path
import subprocess
import sys
import tempfile

build = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1]).resolve()
patches = build / 'patches/common'
helper = build / 'scripts/lib/openwrt-source.sh'


def checkout(repo, root, *paths):
    subprocess.run(['git', 'clone', '-q', '--shared', '--no-checkout', str(repo), str(root)], check=True)
    subprocess.run(['git', 'sparse-checkout', 'set', *paths], cwd=root, check=True)
    subprocess.run(['git', 'switch', '--detach', '-q', 'HEAD'], cwd=root, check=True)


def reset(root, function):
    subprocess.run(['bash', '-eo', 'pipefail', '-c', '. "$1"; "$2" "$3"',
                    '_', helper, function, root], check=True)


def apply(root, patch):
    cmd = ['git', 'apply', '--whitespace=nowarn']
    if subprocess.run(cmd + ['--check', patch], cwd=root, stderr=subprocess.DEVNULL).returncode:
        subprocess.run(cmd + ['--reverse', '--check', patch], cwd=root, check=True)
    else:
        subprocess.run(cmd + [patch], cwd=root, check=True)


with tempfile.TemporaryDirectory(prefix='bpir-package-') as directory:
    root = Path(directory) / 'core'
    checkout(source, root, 'package/utils/busybox', 'package/network/services/dnsmasq',
             'package/system/procd', 'package/libs/ustream-ssl', 'package/libs/libubox',
             'package/network/services/hostapd', 'package/network/services/odhcpd',
             'package/libs/openssl', 'package/network/utils/iwinfo',
             'package/network/services/uhttpd', 'package/system/ca-certificates',
             'package/utils/ucode', 'package/kernel/mt76')
    local = root / 'package/utils/busybox/patches/local.patch'
    local.write_text('keep')
    for _ in range(2):
        for patch in sorted(p for pattern in ('01[569]-*.patch', '02[0-9]-*.patch')
                            for p in (patches / 'base-files').glob(pattern)):
            apply(root, patch)
        for name in ('011-mt76-mt7990-tx-rate', '012-mt76-mt7915-rx-search'):
            apply(root, patches / f'openwrt/{name}.patch')
        reset(root, 'bpir_reset_openwrt_source')
        status = subprocess.check_output(['git', 'status', '--porcelain', '-uall'], cwd=root, text=True)
        if status.strip() != '?? ' + str(local.relative_to(root)) or local.read_text() != 'keep':
            raise SystemExit('unexpected files after source reset: ' + status)

    feed = Path(directory) / 'packages'
    checkout(source / 'feeds/packages', feed, 'net/tailscale', 'lang/golang')
    selected = ['000', '005', '006', '007', '008', '009', '010', '011']
    if len(sys.argv) > 2:
        # Optional previous packages patch directory for in-place upgrades.
        for number in selected:
            apply(feed, next(Path(sys.argv[2]).resolve().glob(number + '-*.patch')))
    local = feed / 'net/tailscale/local'
    local.write_text('keep')
    for _ in range(2):
        reset(feed, 'bpir_unapply_legacy_packages')
        for number in selected:
            apply(feed, next((patches / 'packages').glob(number + '-*.patch')))
        subprocess.run(['git', 'diff', '--exit-code', 'HEAD', '--', 'lang/golang/golang1.26'],
                       cwd=feed, check=True)
        if local.read_text() != 'keep':
            raise SystemExit('lost unrelated feed file')
    print('PASS: package reset, reapplication and preservation of unrelated files')
