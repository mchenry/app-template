# The app's name and port, in one place. setup.sh, run.sh, the Mac app and Docker all read these.
# Change them here (then the Mac app rebuilds itself next time you start it with ./run.sh --app).
export APP_NAME="${APP_NAME:-My App}"
export APP_PORT="${APP_PORT:-8200}"
