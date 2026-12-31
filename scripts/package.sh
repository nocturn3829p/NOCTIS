#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(realpath "$0")")/.."
archive=NOCTIS-Rust-3.1.0-alpha.1-qt6-x86_64.tar.gz
[[ $(uname -m) == x86_64 ]]
./scripts/build.sh
tar --sort=name --owner=0 --group=0 --numeric-owner --exclude=__pycache__ --exclude='*.pyc' \
    --transform='s,^,NOCTIS-Rust/,' -czf "$archive" \
    .config .local/bin/noctis .gitignore assets docs Cargo.toml Cargo.lock src rust.sh packages scripts tests VERSION README.md CHANGELOG.md LICENSE install.sh uninstall.sh update.sh
python3 - "$archive" <<'PY'
import sys,tarfile
from pathlib import Path
with tarfile.open(sys.argv[1]) as tar:
    files=[m for m in tar if m.isfile()]
    for m in files:
        local=Path(m.name).relative_to("NOCTIS-Rust")
        assert local.read_bytes()==tar.extractfile(m).read()
        assert local.stat().st_mode&0o111==m.mode&0o111
    assert not any(m.issym() or ".lab" in m.name or ".." in Path(m.name).parts for m in tar.getmembers())
    print(len(files),"arquivos conferidos")
PY
sha256sum "$archive" > "$archive.sha256"
sha256sum --check "$archive.sha256"
