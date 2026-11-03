#!/bin/bash
# Build this fork and install it over the user's Astra Monitor extension.
# Same UUID as upstream, so existing settings are kept. The version is set to
# 9999 so that extensions.gnome.org never offers an "update" that would
# overwrite the fork. A re-login is needed on Wayland to load the new code.
set -euo pipefail

cd "$(dirname "$0")"
EXTENSION_NAME="monitor@astraext.github.io"
DIST_DIR="$(mktemp -d)"
trap 'rm -rf "$DIST_DIR"' EXIT

glib-compile-schemas --strict ./schemas

rm -rf build
# Upstream's type definitions float with npm; tsc reports type errors that
# do not stop it from emitting JavaScript. Fail only if nothing was emitted.
npx tsc -p . >/dev/null || true
[ -f build/extension.js ] || { echo "TypeScript build emitted nothing" >&2; exit 1; }

cp -r build/* "$DIST_DIR/"
for file in metadata.json stylesheet.css README.md RELEASES.md LICENSE schemas icons po; do
    cp -r "$file" "$DIST_DIR/"
done
python3 - "$DIST_DIR/metadata.json" <<'EOF'
import json, sys
p = sys.argv[1]
m = json.load(open(p))
m["version"] = 9999
m["version-name"] = m["version-name"] + "-hrtk91"
json.dump(m, open(p, "w"), indent=4, ensure_ascii=False)
EOF

(cd "$DIST_DIR" && gnome-extensions pack --force --podir=./po \
    --extra-source=./src --extra-source=./icons \
    --extra-source=./LICENSE --extra-source=./README.md --extra-source=./RELEASES.md \
    . >/dev/null)

gnome-extensions install --force "$DIST_DIR/$EXTENSION_NAME.shell-extension.zip"
echo "Installed $EXTENSION_NAME ($(python3 -c "import json;print(json.load(open('$DIST_DIR/metadata.json'))['version-name'])")). Log out and back in to load it."
