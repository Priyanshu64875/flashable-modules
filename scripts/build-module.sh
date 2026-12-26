#!/usr/bin/env bash
set -euo pipefail

MODULE_DIR="${1:-}"
OUT_DIR="${2:-dist}"

if [ -z "$MODULE_DIR" ] || [ ! -d "$MODULE_DIR" ]; then
  echo "Usage: $0 <modules/module-name> [out-dir]" >&2
  exit 1
fi

if [ ! -f "$MODULE_DIR/module.prop" ]; then
  echo "ERROR: Missing $MODULE_DIR/module.prop" >&2
  exit 1
fi

MODULE_NAME="$(basename "$MODULE_DIR")"
VERSION="$(grep -E '^version=' "$MODULE_DIR/module.prop" | head -n1 | cut -d= -f2- | tr -cd 'A-Za-z0-9._-')"
[ -z "$VERSION" ] && VERSION="v1.0"

mkdir -p "$OUT_DIR"
OUT_ZIP="$(cd "$OUT_DIR" && pwd)/${MODULE_NAME}-${VERSION}.zip"
rm -f "$OUT_ZIP"

# Syntax check all shell scripts inside module
while IFS= read -r -d '' script; do
  echo "Checking syntax: $script"
  sh -n "$script"
done < <(find "$MODULE_DIR" -type f \( -name '*.sh' -o -name 'update-binary' \) -print0)

# Package module with Unix permissions preserved
python3 - "$MODULE_DIR" "$OUT_ZIP" <<'PYEOF'
import os
import stat
import sys
import zipfile

src = os.path.abspath(sys.argv[1])
out = os.path.abspath(sys.argv[2])

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as zf:
    for root, dirs, files in os.walk(src):
        dirs.sort()
        for f in sorted(files):
            if f in (".DS_Store", "Thumbs.db") or f.endswith(".log"):
                continue
            full = os.path.join(root, f)
            arc = os.path.relpath(full, src)
            info = zipfile.ZipInfo(arc)
            info.compress_type = zipfile.ZIP_DEFLATED
            # Ensure scripts and update-binary are always 0755 inside the zip
            if f.endswith(".sh") or f == "update-binary":
                mode = 0o100755
            else:
                st = os.stat(full).st_mode
                mode = 0o100755 if (st & stat.S_IXUSR) else 0o100644
            info.external_attr = (mode & 0xFFFF) << 16
            with open(full, "rb") as fp:
                zf.writestr(info, fp.read())

print(f"BUILT={out}")
PYEOF

echo "Built $OUT_ZIP"
