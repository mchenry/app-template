#!/bin/bash
# Opens a new Claude Code session (in the Claude desktop app) on a folder, with a first message typed
# in, ready to send. Used by:
#   - "Open in Claude.app" (double-click it to work on this app with Claude, any time; it also works
#     copied into any other folder of software), and
#   - run.sh, the first time an app made from the template starts (with --first).
#
#   app/open-claude.sh FOLDER [--first]
#
# The message depends on the folder:
#   - an app made from the app template (it has config.sh and run.sh): "let's work on this app"
#     (--first: "I just made this app from the template")
#   - any other folder: "this is existing software I'd like to change", with care not to run anything
#     without asking, and a safety net before changes.
# Uses the documented link claude://code/new?folder=...&q=... : Claude asks you to confirm the folder,
# and nothing is sent until you press Enter. Exit codes: 0 opened, 3 no Claude desktop app.
folder="${1:?usage: open-claude.sh FOLDER [--first]}"
first="${2:-}"

# Percent-encode, byte by byte, with nothing but bash (no Python needed).
enc() {
  local LC_ALL=C s="$1" out="" c i n
  for ((i = 0; i < ${#s}; i++)); do
    c="${s:i:1}"
    case "$c" in
      [a-zA-Z0-9.~_-]) out+="$c" ;;
      *) n=$(printf '%d' "'$c"); ((n < 0)) && n=$((n + 256)); out+=$(printf '%%%02X' "$n") ;;
    esac
  done
  printf '%s' "$out"
}

if [ -f "$folder/config.sh" ] && [ -f "$folder/run.sh" ]; then
  name="$(sed -n 's/^export APP_NAME="\${APP_NAME:-\(.*\)}"$/\1/p' "$folder/config.sh" | head -1)"
  name="${name:-this app}"
  if [ "$first" = "--first" ]; then
    message="I just made this app, \"$name\", from the app template, and I'm not a programmer. \
Please read README.md and CLAUDE.md, then ask me what I'd like this app to do."
  else
    message="Let's keep working on my app, \"$name\". I'm not a programmer. \
Please read README.md and CLAUDE.md, have a look at what the app does now, \
then ask me what I'd like to change or add."
  fi
else
  message="This folder has existing software that I'd like to change. I'm not a programmer. \
First, look through it and explain in plain words what it is, what it does and how it's put together. \
Don't change or run anything yet: before running anything, tell me what it would do and ask me. \
Then, before we change anything, help me set up a safety net so I can always get back to how it is now \
(a saved copy, or git), and ask me what I'd like to change."
fi

# Is the Claude desktop app installed? (open -Ra finds an app without launching it.)
if ! open -Ra Claude >/dev/null 2>&1; then
  exit 3
fi

open "claude://code/new?folder=$(enc "$folder")&q=$(enc "$message")"
