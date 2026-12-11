#!/bin/bash
# Builds "Open in Claude.app" in the project folder from open-in-claude.applescript and
# open-claude.sh, with macOS's own osacompile. Run it again after changing either file.
# (The built app is kept in the template, so people can double-click it straight away.)
set -e
cd "$(dirname "$0")"
out="../Open in Claude.app"
rm -rf "$out"
osacompile -o "$out" open-in-claude.applescript
cp open-claude.sh "$out/Contents/Resources/open-claude.sh"
chmod +x "$out/Contents/Resources/open-claude.sh"
codesign --force --sign - "$out" >/dev/null 2>&1 || true   # ad-hoc signature
echo "built $(cd .. && pwd)/Open in Claude.app"
