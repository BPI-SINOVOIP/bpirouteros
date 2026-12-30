#!/bin/bash
# The multi-WAN switch hook must make dnsmasq read its server list again.
#
# dnsmasq watches the list's directory with inotify and reacts to a close after
# writing of that very file. This is what the hook has to cause: a changed mtime
# alone goes unnoticed. BusyBox touch changes only the mtime while GNU touch also
# causes the event, so the hook runs here without any external command.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
BUILD_DIR=${BPIR_BUILD_DIR:-$(dirname "$SCRIPT_DIR")}
FEEDS_DIR=${BPIR_FEEDS_DIR:-$BUILD_DIR/feeds/bpirouter}

python3 - "$FEEDS_DIR/net/bpirouter-base/files/etc/hotplug.d/iface/17-bpirouter-dns" <<'PY'
import ctypes
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

IN_CLOSE_WRITE = 0x8
EVENT = struct.Struct('iIII')
LIST = b'nameserver 192.0.2.1\nnameserver 192.0.2.2\n'
hook = Path(sys.argv[1])
if not hook.is_file():
    raise SystemExit(f'FAIL: missing hook: {hook}')
libc = ctypes.CDLL(None, use_errno=True)


def written(action, servers):
    """Run the hook as hotplug-call does; name the files closed after writing."""
    fd = libc.inotify_init1(os.O_NONBLOCK)
    if fd < 0 or libc.inotify_add_watch(fd, os.fsencode(servers.parent), IN_CLOSE_WRITE) < 0:
        raise OSError(ctypes.get_errno(), 'inotify')
    try:
        subprocess.run(['/bin/sh', '-c', '. "$0"', hook], timeout=10,
                       env={'PATH': '/nonexistent', 'ACTION': action, 'BPIR_RESOLV_FILE': str(servers)})
        try:
            events = os.read(fd, 4096)
        except BlockingIOError:
            return set()
    finally:
        os.close(fd)
    names = set()
    while events:
        end = EVENT.size + EVENT.unpack_from(events)[3]
        names.add(events[EVENT.size:end].rstrip(b'\0').decode())
        events = events[end:]
    return names


with tempfile.TemporaryDirectory() as tmp:
    servers = Path(tmp) / 'resolv.conf.auto'
    for action, renewed in (('connected', True), ('disconnected', True), ('connecting', False),
                            ('disconnecting', False), ('ifup', False), ('ifdown', False)):
        servers.write_bytes(LIST)
        names = written(action, servers)
        if names != ({servers.name} if renewed else set()):
            raise SystemExit(f'FAIL: {action}: files written: {sorted(names) or "none"}')
        if servers.read_bytes() != LIST:
            raise SystemExit(f'FAIL: {action}: server list changed')
    servers.unlink()
    written('connected', servers)
    if servers.exists():
        raise SystemExit('FAIL: a missing server list was created')
print('PASS: a multi-WAN switch makes dnsmasq read its server list again')
PY
