# The app's name and port, in one place. setup.sh, run.sh, the Mac app and Docker all read these.
# Change them here (then the Mac app rebuilds itself next time you start it with ./run.sh --app).
export APP_NAME="${APP_NAME:-My App}"
export APP_PORT="${APP_PORT:-8200}"

# The first time this folder starts on a Mac, open a Claude session on it (in the Claude desktop
# app) with a first message ready to send. Set to 0 to turn this off.
export OPEN_CLAUDE_ON_FIRST_START="${OPEN_CLAUDE_ON_FIRST_START:-1}"
