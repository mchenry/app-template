#!/bin/bash
# SOURCE this (don't run it) so its settings reach your shell:
#
#     source setup.sh
#     python server.py          # http://localhost:8200   (./run.sh does all of this for you)
#
# It does three things:
#   1. Reads config.sh (the app's name and port).
#   2. Loads API keys: every file named <something>_key.txt in this folder becomes the environment
#      variable <SOMETHING>_API_KEY. For example gemini_key.txt -> GEMINI_API_KEY.
#      Key files are kept out of git (.gitignore) and out of Docker images (.dockerignore).
#   3. Creates the Python environment (.venv) the first time, installs requirements.txt into it,
#      and switches to it. It updates .venv when requirements.txt changes.

# This script's folder, so it works wherever you source it from (BASH_SOURCE in bash, $0 in zsh).
_ST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"

source "$_ST_DIR/config.sh"

# 2. Keys
_ST_LOADED=""
for _st_f in "$_ST_DIR"/*_key.txt; do
  [ -f "$_st_f" ] || continue
  _st_name="$(basename "$_st_f" _key.txt | tr '[:lower:]-' '[:upper:]_')_API_KEY"
  export "$_st_name=$(tr -d '\r\n' < "$_st_f")"
  _ST_LOADED="$_ST_LOADED $_st_name"
done
if [ -n "$_ST_LOADED" ]; then
  echo "$APP_NAME: loaded$_ST_LOADED"
fi

# 3. Python environment. A .venv remembers the folder it was made in, so one that came along when
# the folder was moved or copied is rebuilt. Problems are reported, never fatal: this file is
# sourced, so it must never close your terminal.
export PIP_DISABLE_PIP_VERSION_CHECK=1   # no "new version of pip" notices during setup
unset APP_NEEDS_PYTHON

# Is this Python new enough (3.10 or later)?
_st_ok() { "$1" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)' >/dev/null 2>&1; }

# Find a Python that's new enough: the usual one first, then the places installers put it.
# Every Mac has a stand-in at /usr/bin/python3. Without Apple's developer tools, running it pops up
# an install dialog, so it's skipped then; with them, it's Python 3.9, which is too old anyway.
_ST_PY=""
for _st_c in python3 python3.15 python3.14 python3.13 python3.12 python3.11 python3.10 \
             /opt/homebrew/bin/python3 /usr/local/bin/python3 \
             /Library/Frameworks/Python.framework/Versions/Current/bin/python3; do
  _st_p="$(command -v "$_st_c" 2>/dev/null)" || continue
  [ -n "$_st_p" ] || continue
  if [ "$_st_p" = /usr/bin/python3 ] && [ "$(uname)" = Darwin ] && ! xcode-select -p >/dev/null 2>&1; then
    continue
  fi
  if _st_ok "$_st_p"; then _ST_PY="$_st_p"; break; fi
done

# A .venv made in another folder (it came along when the folder was moved or copied), or with a
# Python that's too old, is rebuilt.
if [ -f "$_ST_DIR/.venv/bin/activate" ] && ! grep -qF "$_ST_DIR/.venv" "$_ST_DIR/.venv/bin/activate"; then
  echo "$APP_NAME: .venv was made in another folder; rebuilding it here"
  rm -rf "$_ST_DIR/.venv"
elif [ -f "$_ST_DIR/.venv/bin/activate" ] && ! _st_ok "$_ST_DIR/.venv/bin/python"; then
  echo "$APP_NAME: .venv was made with an older Python; rebuilding it"
  rm -rf "$_ST_DIR/.venv"
fi

if [ ! -f "$_ST_DIR/.venv/bin/activate" ]; then
  if [ -z "$_ST_PY" ]; then
    export APP_NEEDS_PYTHON=1
    if [ -n "$APP_OFFER_PYTHON_INSTALL" ]; then
      # run.sh is about to offer to install it, and explains how.
      echo "$APP_NAME needs Python 3.10 or newer, and this computer doesn't have it yet. (Macs come with an older one.)" >&2
    else
    cat >&2 <<EOF

  $APP_NAME needs Python 3.10 or newer, and this computer doesn't have it yet.
  (Macs come with an older Python that's too old for this app.)

    1. Download Python from https://www.python.org/downloads/
    2. Open the downloaded file and follow the installer.
    3. Start $APP_NAME again.

EOF
    fi
  else
    echo "$APP_NAME: setting up Python in .venv (first time only, under a minute)"
    "$_ST_PY" -m venv "$_ST_DIR/.venv" && "$_ST_DIR/.venv/bin/pip" install -q -r "$_ST_DIR/requirements.txt" \
      || { echo "$APP_NAME: couldn't set up .venv (see the message above)" >&2; rm -rf "$_ST_DIR/.venv"; }
  fi
elif [ "$_ST_DIR/requirements.txt" -nt "$_ST_DIR/.venv/bin/activate" ]; then
  echo "$APP_NAME: requirements.txt changed; updating .venv"
  "$_ST_DIR/.venv/bin/pip" install -q -r "$_ST_DIR/requirements.txt" && touch "$_ST_DIR/.venv/bin/activate" \
    || echo "$APP_NAME: couldn't update .venv" >&2
fi
if [ -f "$_ST_DIR/.venv/bin/activate" ]; then
  source "$_ST_DIR/.venv/bin/activate"
fi

unset -f _st_ok
unset _ST_DIR _ST_LOADED _ST_PY _st_f _st_name _st_c _st_p
