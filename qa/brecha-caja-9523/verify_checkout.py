"""Read-only run guard, for use by a later authorized operator."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys

HERE=Path(__file__).resolve().parent
MANIFEST=json.loads((HERE/'pending-manifest.json').read_text())
HOOK='tests/first_watch_ab_local.gd'

def git(cwd,*args):
    return subprocess.check_output(['git',*args],cwd=cwd)

def assert_blob(cwd,relative,expected):
    p=cwd/relative
    assert p.is_file() and not p.is_symlink(),relative
    assert git(cwd,'hash-object',relative).decode().strip()==expected,relative

def verify(cwd,arm):
    assert git(cwd,'rev-parse','HEAD').decode().strip()==MANIFEST['base']
    assert git(cwd,'rev-parse','HEAD^{tree}').decode().strip()==MANIFEST['base_tree']
    assert git(cwd,'diff','--cached','--name-only','-z')==b'', "apply overlays unstaged"
    actual=set(filter(None,git(cwd,'diff','--name-only','--no-renames','-z','HEAD','--').decode().split('\0')))
    added=set(filter(None,git(cwd,'ls-files','--others','--exclude-standard','-z').decode().split('\0')))
    goals=MANIFEST['combined_expected_blobs'] if arm=='B' else {}
    assert actual|added==set(goals)|{HOOK}, sorted((actual|added)^(set(goals)|{HOOK}))
    for relative,digest in {**MANIFEST['base_anchors'],**goals}.items():
        assert_blob(cwd,relative,digest)
    hook=cwd/HOOK
    assert hook.is_file() and not hook.is_symlink() and hook.read_bytes()==(HERE/'first_watch_ab.gd').read_bytes()
    assert hashlib.sha256((cwd/'scripts/cinema.gd').read_bytes()).hexdigest()==MANIFEST['cinema_sha256'][arm]

if __name__=='__main__':
    if len(sys.argv)!=3 or sys.argv[2] not in ('A','B'):
        raise SystemExit("usage: verify_checkout.py /exact/disposable/checkout A|B")
    verify(Path(sys.argv[1]),sys.argv[2])
    print("SOURCE PASS; no Godot run authorized by this check")
