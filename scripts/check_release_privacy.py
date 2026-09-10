#!/usr/bin/env python3
"""Fail closed on local build paths or credential files in a release bundle.
Only file names and finding categories are printed, never matching content.
"""
import re
import sys
from pathlib import Path

app = Path(sys.argv[1])
if not app.is_dir():
    raise SystemExit('Release bundle does not exist')
private_path = str(Path.home()).encode()
credential = re.compile(rb'(?:sk-(?:proj-|ant-)?[A-Za-z0-9_-]{24,}|gh[pousr]_[A-Za-z0-9]{30,}|-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----)')
failures = []
count = 0
for path in app.rglob('*'):
    if not path.is_file() or path.is_symlink():
        continue
    count += 1
    relative = str(path.relative_to(app))
    if path.name in ('.env', '.dev.vars', 'MEMORY.md') or path.suffix in ('.p12', '.p8', '.key'):
        failures.append((relative, 'private configuration'))
    data = path.read_bytes()
    if private_path in data:
        failures.append((relative, 'local home path'))
    if credential.search(data):
        failures.append((relative, 'credential pattern'))
for path, kind in failures:
    print(f'FAIL {path}: {kind}')
if failures:
    raise SystemExit(1)
print(f'PASS release privacy check: {count} files')
