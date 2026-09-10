#!/usr/bin/env python3
"""Scan reachable Git objects without printing credential values."""
import json
import re
import subprocess
import sys
from pathlib import Path

revisions = sys.argv[1:] or ['HEAD']
objects = subprocess.check_output(['git', 'rev-list', '--objects', *revisions]).splitlines()
secret = re.compile(rb'(?:sk-(?:proj-|ant-)?[A-Za-z0-9_-]{24,}|gh[pousr]_[A-Za-z0-9]{30,}|-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----)')
private = re.compile(r'(^|/)(worker|work|\.wrangler)/|(^|/)(\.env(?:\..*)?|\.dev\.vars|MEMORY\.md)$|\.(p12|p8|key)$')
deny_file = Path(subprocess.check_output(['git', 'rev-parse', '--git-path', 'privacy-deny.json'], text=True).strip())
deny = [str(Path.home()).encode()]
if deny_file.is_file():
    deny += [value.encode() for value in json.loads(deny_file.read_text())]
process = subprocess.Popen(['git', 'cat-file', '--batch'], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
failures = []
count = 0
for entry in objects:
    oid, _, raw_path = entry.partition(b' ')
    path = raw_path.decode(errors='replace')
    process.stdin.write(oid + b'\n'); process.stdin.flush()
    header = process.stdout.readline().split()
    data = process.stdout.read(int(header[2])); process.stdout.read(1)
    if header[1] not in (b'blob', b'commit', b'tag'):
        continue
    count += 1
    if header[1] == b'blob' and private.search(path):
        failures.append((path, 'private file path'))
    if secret.search(data) or any(value in data for value in deny):
        failures.append((path or oid.decode(), 'private content'))
process.stdin.close(); process.wait()
for path, kind in failures:
    print(f'FAIL {path}: {kind}')
if failures:
    raise SystemExit(1)
print(f'PASS public source check: {count} objects')
