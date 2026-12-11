#!/bin/bash
# Installs Python from python.org on a Mac, with the person's OK. run.sh and the Mac app window use
# this when no new-enough Python (3.10+) is found; you can also run it yourself:  app/install-python.sh
#
# What it does:
#   1. Finds the newest stable Python installer for macOS on python.org.
#   2. Downloads it and checks it's signed by the Python Software Foundation (Apple's signature check).
#   3. Opens it in Apple's Installer: you click Continue, Agree and Install, and type your Mac password.
#   4. Waits for the install to finish, then says so.
#
#   --yes      don't ask first (the app window asks with its own button)
#   INSTALL_PYTHON_DRY_RUN=1   do everything except open the installer (for testing)
#
# Exit codes: 0 installed (or already there), 1 failed, 2 the person said no or wasn't asked.
cd "$(dirname "$0")/.." || exit 1
source ./config.sh

ok() { "$1" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' >/dev/null 2>&1; }
dry="${INSTALL_PYTHON_DRY_RUN:-0}"

if [ "$(uname)" != Darwin ]; then
  echo "Automatic install is only for Macs. Get Python 3.10 or newer from https://www.python.org/downloads/"
  exit 1
fi

for p in /Library/Frameworks/Python.framework/Versions/Current/bin/python3 /usr/local/bin/python3; do
  if [ "$dry" != 1 ] && [ -x "$p" ] && ok "$p"; then echo "Python is already installed ($p)."; exit 0; fi
done

if [ "${1:-}" != "--yes" ]; then
  if [ ! -t 0 ]; then
    echo "Python needs installing. Run app/install-python.sh in Terminal, or get it from https://www.python.org/downloads/"
    exit 2
  fi
  echo
  echo "  $APP_NAME needs Python 3.10 or newer. I can install it for you from python.org, the official site."
  echo "  Apple's Installer will open: click Continue, Agree and Install, then type your Mac password."
  echo
  read -r -p "  Install Python now? [Y/n] " answer
  case "$answer" in [nN]*) echo "  OK, not installing. You can get it later from https://www.python.org/downloads/"; exit 2 ;; esac
fi

# 1. The newest stable installer listed on python.org (no alphas, betas or release candidates).
echo "Finding the newest Python for Mac on python.org..."
url="$(curl -sL --max-time 30 https://www.python.org/downloads/macos/ \
  | grep -o 'https://www.python.org/ftp/python/[0-9.]*/python-[0-9.]*-macos11\.pkg' \
  | sort -u -t/ -k6,6V | tail -1)"
if [ -z "$url" ]; then
  echo "Couldn't reach python.org (is the internet connected?). Get Python from https://www.python.org/downloads/"
  exit 1
fi
version="$(basename "$url" | sed 's/python-\([0-9.]*\)-macos11\.pkg/\1/')"
short="$(echo "$version" | cut -d. -f1,2)"

# 2. Download and check the signature.
pkg="${TMPDIR:-/tmp}/python-$version-macos11.pkg"
echo "Downloading Python $version (about 70 MB)..."
curl -L --fail --progress-bar --max-time 900 -o "$pkg" "$url" || { echo "The download failed. Try again, or get it from https://www.python.org/downloads/"; exit 1; }
if ! pkgutil --check-signature "$pkg" 2>/dev/null | grep -q "Developer ID Installer: Python Software Foundation"; then
  echo "The download isn't signed by the Python Software Foundation, so I won't open it."
  echo "Get Python from https://www.python.org/downloads/ instead."
  rm -f "$pkg"
  exit 1
fi
echo "Checked: it's the official installer, signed by the Python Software Foundation."

if [ "$dry" = 1 ]; then
  echo "[dry run] Would now open $pkg in Apple's Installer and wait for Python $short."
  rm -f "$pkg"
  exit 0
fi

# 3. Apple's Installer takes it from here.
echo
echo "Opening Apple's Installer. Click Continue, Agree and Install, then type your Mac password."
open -W "$pkg" &
installer_pid=$!

# 4. Wait for it (up to 20 minutes).
target="/Library/Frameworks/Python.framework/Versions/$short/bin/python3"
for _ in $(seq 1 600); do
  if [ -x "$target" ] && ok "$target"; then
    sleep 3   # let the Installer finish its last steps
    rm -f "$pkg"
    echo "Python $version is installed."
    exit 0
  fi
  if ! kill -0 "$installer_pid" 2>/dev/null; then
    [ -x "$target" ] && ok "$target" && { rm -f "$pkg"; echo "Python $version is installed."; exit 0; }
    echo "The Installer was closed before Python was installed. Start $APP_NAME again to try once more."
    exit 1
  fi
  sleep 2
done
echo "Still waiting for the Installer after 20 minutes; giving up. Start $APP_NAME again when it's done."
exit 1
