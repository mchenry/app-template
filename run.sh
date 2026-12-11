#!/bin/bash
# Starts the app. The first time, it also sets up Python (via setup.sh).
#
#   ./run.sh                 server only; open http://localhost:8200 in your browser.
#                            Press Ctrl-C to stop.
#   ./run.sh --open          the same, and opens it in your normal browser.
#   ./run.sh --app           opens the app in its own window. Closing the window stops the server.
#                            On a Mac that's a small native app (built the first time, if Xcode's
#                            tools are installed); otherwise Chrome/Edge/Brave in "app" mode.
#   ./run.sh --app=chrome    always use the Chrome-style window.
#   ./run.sh --port 9000     use another port. Other options go to server.py (see server.py --help).
#
# If a server is already running on the port, --app and --open just open a window on it.
cd "$(dirname "$0")" || exit 1

source ./config.sh
config_port="$APP_PORT"   # the usual port; the Mac app is always built with this one
mode=server args=() port="$APP_PORT" prev=""
for a in "$@"; do
  case "$a" in
    --app) mode=app; continue ;;
    --app=chrome) mode=chrome; continue ;;
    --open) mode=open; continue ;;
    --port=*) port="${a#--port=}" ;;
  esac
  [ "$prev" = "--port" ] && port="$a"
  prev="$a"
  args+=("$a")
done
export APP_PORT="$port"

# On a Mac with someone at the keyboard, a missing Python is offered as an install (from python.org)
# rather than a list of steps. Started from the app window, the window offers it instead.
offer=""
[ "$(uname)" = Darwin ] && [ -t 0 ] && offer=1
APP_OFFER_PYTHON_INSTALL="$offer" source ./setup.sh
if [ ! -x .venv/bin/python ] && [ -n "$APP_NEEDS_PYTHON" ] && [ -n "$offer" ]; then
  if app/install-python.sh; then
    echo
    source ./setup.sh   # now set up .venv with the new Python
  fi
fi
if [ ! -x .venv/bin/python ]; then
  [ -n "$APP_NEEDS_PYTHON" ] || echo "Python isn't set up, so $APP_NAME can't start (see the message above)."
  exit 1
fi

url="http://localhost:$port"
up() { curl -s -o /dev/null --max-time 1 "$url/api/status"; }

# The first time this app's folder starts (on a Mac with the Claude desktop app), open a new Claude
# Code session on it, with a first message typed in for the person to send (app/open-claude.sh, the
# same thing "Open in Claude.app" does). A copy of the folder counts as a new app, so the marker
# records which folder it was. Never for the template itself (a folder named *app-template, or
# *app-template-* such as app-template-main from a GitHub download).
# Turn off in config.sh. Later, double-click "Open in Claude.app" to open Claude again.
open_claude_once() {
  [ "${OPEN_CLAUDE_ON_FIRST_START:-1}" = 1 ] && [ "$(uname)" = Darwin ] || return 0
  case "$(basename "$PWD")" in
    *app-template | *app-template-*)
      echo "Tip: this is the template itself. Copy the folder and give the copy your app's name;"
      echo "starting the copy opens Claude on it, ready for you to describe your app."
      return 0 ;;
  esac
  [ "$(cat .claude-opened 2>/dev/null)" = "$PWD" ] && return 0
  echo "$PWD" > .claude-opened
  app/open-claude.sh "$PWD" --first
  case $? in
    0) echo "Opened a new Claude session on this folder: confirm the folder, then press Enter to send the first message."
       echo "To open Claude on this app again later, double-click \"Open in Claude\" in this folder." ;;
    3) echo "Next: open this folder in the Claude desktop app (Code tab) and describe the app you want."
       echo "Get Claude at https://claude.ai/download" ;;
  esac
}

if [ "$mode" = server ]; then
  # In the background: once the server answers, open Claude the first time.
  ( for _ in $(seq 1 120); do up && { open_claude_once; break; }; sleep 0.5; done ) &
  exec .venv/bin/python server.py "${args[@]}"
fi

server=""
stop() {
  if [ -n "$server" ] && kill -0 "$server" 2>/dev/null; then
    echo "Stopping $APP_NAME."
    kill "$server" 2>/dev/null
    wait "$server" 2>/dev/null
  fi
}
trap 'stop; exit 130' INT TERM

if up; then
  echo "$APP_NAME is already running on $url; opening a window on it (closing it won't stop that server)."
else
  .venv/bin/python server.py "${args[@]}" &
  server=$!
  for _ in $(seq 1 60); do
    up && break
    kill -0 "$server" 2>/dev/null || { echo "The server didn't start (see the messages above)."; exit 1; }
    sleep 0.5
  done
  up || { echo "The server didn't answer on $url."; stop; exit 1; }
fi
open_claude_once

open_in_browser() {
  open "$url" 2>/dev/null || xdg-open "$url" 2>/dev/null || echo "Open $url in your browser."
}

if [ "$mode" = open ]; then
  open_in_browser
  echo "$APP_NAME is running at $url. Press Ctrl-C here to stop it."
  [ -n "$server" ] && wait "$server"
  exit 0
fi

# The native window (Mac): built when missing, or when its source, icon or config.sh has changed.
native="$APP_NAME.app/Contents/MacOS/$APP_NAME"
if [ "$mode" = app ] && [ "$(uname)" = Darwin ]; then
  stale=0
  [ -x "$native" ] || stale=1
  for f in app/App.swift app/build.sh app/icon.png config.sh; do [ -e "$f" ] && [ "$f" -nt "$native" ] && stale=1; done
  if [ "$stale" = 1 ]; then
    if command -v swiftc >/dev/null; then
      echo "Building the app window for $APP_NAME (once)..."
      APP_PORT="$config_port" app/build.sh >/dev/null || { echo "Couldn't build it; using a Chrome-style window."; rm -f "$native"; }
    else
      echo "No swiftc (Xcode tools), so no Mac app; using a Chrome-style window."
    fi
  fi
  if [ -x "$native" ]; then
    "$native" "$url" >/dev/null 2>&1 &
    win=$!
    trap 'kill "$win" 2>/dev/null; stop; exit 130' INT TERM
    echo "$APP_NAME is open in its own window. Close the window (or press Ctrl-C here) to stop."
    while kill -0 "$win" 2>/dev/null; do sleep 1; done   # the app quits when its window closes
    stop
    exit 0
  fi
fi

browser=""
for b in "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
         "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser" \
         "/Applications/Chromium.app/Contents/MacOS/Chromium" \
         "$(command -v google-chrome chromium chromium-browser 2>/dev/null | head -1)"; do
  [ -n "$b" ] && [ -x "$b" ] && { browser="$b"; break; }
done

if [ -z "$browser" ]; then
  echo "No Chrome, Edge, Brave or Chromium found, so no app window: opening $url in your browser."
  open_in_browser
  echo "Press Ctrl-C here to stop."
  [ -n "$server" ] && wait "$server"
  exit 0
fi

# A browser profile of its own, so your normal browser's windows and tabs aren't touched.
profile="$HOME/.$(echo "$APP_NAME" | tr '[:upper:] ' '[:lower:]-')-app"
"$browser" --app="$url" --user-data-dir="$profile" --no-first-run --no-default-browser-check \
  --start-maximized >/dev/null 2>&1 &
win=$!
trap 'kill "$win" 2>/dev/null; stop; exit 130' INT TERM
echo "$APP_NAME is open in its own window. Close the window (or press Ctrl-C here) to stop."

# On a Mac the browser keeps running after its last window closes, so watch the page instead:
# every open page keeps a connection to the server (/api/app/live). Once a page has been seen,
# no open page for ~3 s (a reload reconnects well within that) means the window was closed.
pages() { curl -s --max-time 1 "$url/api/app/pages" | sed -n 's/.*"open": *\([0-9]*\).*/\1/p'; }
seen=0 gone=0
while kill -0 "$win" 2>/dev/null; do
  sleep 1
  n=$(pages)
  [ -z "$n" ] && { [ -n "$server" ] && ! kill -0 "$server" 2>/dev/null && break; continue; }
  if [ "$n" -gt 0 ]; then seen=1 gone=0
  elif [ "$seen" = 1 ]; then
    gone=$((gone + 1))
    [ "$gone" -ge 3 ] && break
  fi
done
kill "$win" 2>/dev/null  # quits only this app's browser profile
stop
exit 0
