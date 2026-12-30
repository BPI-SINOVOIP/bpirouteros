#!/usr/bin/env python3
"""Run with Python and a prepared fw4 ruleset.uc. Requires native ucode, nft and unshare."""
import os
from pathlib import Path
import socket
import subprocess
import sys


def exercise(chain):
    # A fresh network namespace contains only loopback. Rename it between
    # probes to vary the ingress name without emitting any external traffic.
    def ip(*args):
        subprocess.run(['ip', 'link', 'set', *args], check=True)

    rules = """table inet test {
        chain input {
            type filter hook input priority filter; policy accept;
            udp dport 38125 jump syn_flood
        }
    """ + chain + '\n}\n'
    subprocess.run(['nft', '-f', '-'], input=rules, text=True, check=True)
    name = 'lo'
    for ingress, allowed in [('wan', True), ('br-lan', True),
                             ('br-guest', False), ('br-lan', False)]:
        ip(name, 'down')
        ip(name, 'name', ingress)
        name = ingress
        ip(name, 'up')
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(0.2)
            s.bind(('127.0.0.1', 38125))
            s.sendto(b'test', s.getsockname())
            try:
                received = s.recv(16) == b'test'
            except socket.timeout:
                received = False
            if received != allowed:
                raise SystemExit(f'{ingress}: expected allowed={allowed}, got {received}')


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage: python3 test-lan-syn-limit.py <ruleset.uc>')
    if sys.argv[1] == '--isolated':
        if (os.readlink('/proc/self/ns/net') == os.environ['BPIR_PARENT_NETNS'] or
                socket.if_nameindex() != [(1, 'lo')]):
            raise SystemExit('expected a private network namespace with only loopback')
        exercise(sys.stdin.read())
    else:
        template = Path(sys.argv[1]).read_text()
        start = template.index('chain syn_flood {')
        end = template.index('\n\t}', start) + 3
        rendered = subprocess.check_output(
            ['ucode', '-T', '-D', 'r={"rate":1,"unit":"minute"}', '-D', 'b=1', '-'],
            input=template[start:end], text=True)
        result = subprocess.run(['unshare', '-Urn', sys.executable, __file__, '--isolated'],
                                input=rendered, text=True,
                                env={**os.environ, 'BPIR_PARENT_NETNS': os.readlink('/proc/self/ns/net')})
        if result.returncode:
            raise SystemExit(result.returncode)
        print('PASS: independent main LAN limit, shared limit for other ingress')
