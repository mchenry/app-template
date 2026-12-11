#!/bin/bash
# Double-click this in Finder (Mac) to start the app in its own window.
# A Terminal window opens alongside it: that's the server. Closing the app window stops it.
# The first start sets up Python and can take a minute or two.
cd "$(dirname "$0")" && exec ./run.sh --app
