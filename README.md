# App template: a small web app to build on

A working app, ready to change. It has the three parts most apps need, already connected:

- **A page** (the front end) in `static/`: what you see and click.
- **A server** (the back end) in `server.py`, written in Python: it does the work and saves data.
- **Ways to start it**: double-click, one command, or Docker.

The example app is a to-do list. It's there to be replaced: describe the app you want to Claude, and
it changes these files for you.

**This folder is a template: copy it, don't edit it.** Make a copy for each new app (see
"Make it yours" below), so this one stays a clean starting point for next time.

## Start it

**On a Mac, the easiest way:** double-click **`Start.command`**. The app opens in its own window.
Close the window to stop it. The first start sets up Python and takes a minute or two.

> If the Mac says it can't open `Start.command` because it's from an unidentified developer:
> right-click it, choose **Open**, then **Open** again. You only need to do this once.
>
> The first time the app window opens, your Mac may ask whether it can **access files in your
> Documents folder** (or Desktop, or Downloads: wherever this folder is). Click **Allow**: the app
> needs to read its own files. The window reminds you if it's waiting on this.

**From a terminal**, in this folder:

| Command | What happens |
|---|---|
| `./run.sh` | Starts the server. Open http://localhost:8200 in your browser. Ctrl-C to stop. |
| `./run.sh --open` | The same, and opens your browser for you. |
| `./run.sh --app` | Opens the app in its own window; closing the window stops the server. |
| `./run.sh --port 9000` | Uses a different port (if 8200 is busy). |

**With Docker** (the same on any computer that has Docker):

```bash
source setup.sh
docker compose up --build
```

**In the Claude desktop app:** ask Claude to *"start the app preview"*; it uses `.claude/launch.json`.

### What you need

- **Python 3.10 or newer**, from [python.org](https://www.python.org/downloads/). Macs come with an
  older Python (3.9) that's too old. If the app can't find a new-enough one, it says so in plain words
  and opens the download page for you; install it, then start the app again.
- **A Mac or Linux computer** for the start options above. On Windows, use Docker.
- **For the app window on a Mac** (optional): Xcode's command-line tools. Without them, `--app`
  uses Chrome, Edge or Brave in "app" mode instead, or just your browser.
- **For Docker** (optional): Docker Desktop.

Everything else is installed automatically into a private folder, `.venv`, the first time (about
10 seconds). Nothing is installed system-wide, and deleting `.venv` removes it all. It's the Python
packages listed in `requirements.txt`:

- **FastAPI:** the toolkit the server is written with. It sends each request from the page to the
  right piece of code in `server.py`, and checks the data coming in.
- **Uvicorn:** the program that runs the server: it listens for the browser's requests and hands
  them to FastAPI.

## What's where

| File | What it is | Change it to… |
|---|---|---|
| `static/index.html` | The page's structure | add or rearrange what's on the page |
| `static/style.css` | The look. Colors and sizes are named at the top | restyle the app |
| `static/app.js` | What the page does when you click, and how it talks to the server | change behavior |
| `server.py` | The server: the `/api/...` addresses the page uses, and saving data | add features that need data, files or other services |
| `data/` | Your app's saved data (made when first needed) | — |
| `config.sh` | The app's **name** and **port** | rename your app |
| `requirements.txt` | Python packages the server uses | (Claude adds to this when needed) |
| `*_key.txt` | API keys, one per file, e.g. `gemini_key.txt` | (never shared; see below) |
| `setup.sh`, `run.sh`, `Start.command` | Setting up and starting | usually nothing |
| `app/` | The Mac app window, and its icon (`app/icon.png`) | usually nothing; replace `icon.png` with your own square PNG (1024×1024), or ask Claude to redraw it |
| `Dockerfile`, `docker-compose*.yml` | Docker, and putting it on a server with HTTPS | — |
| `CLAUDE.md` | Instructions Claude reads when working on this app | your own preferences |

## Make it yours

1. **Copy this whole folder** and give the copy your app's name (for example `reading-list`).
2. **Name the app** in the copy's `config.sh`: change `My App` to your app's name. That's the name
   on the window, in the Dock and at the top of the page.
3. **Open the folder in the Claude desktop app** (Code tab) and describe what you want, for example:
   - *"Turn this into a reading list: title, author, link and a 'read' checkbox."*
   - *"Add a page where I can upload a CSV and see a summary."*
   - *"Use the Gemini API to suggest a title for each item."* (needs a key; see below)
4. **Check it in the app**, and tell Claude what's wrong in plain words.

Keep a copy that works before big changes (or ask Claude to set up git for you, which keeps every
version).

## API keys

Some features need a key for an outside service (for example Gemini or ElevenLabs). Put each key in
its own file in this folder, named after the service:

```
gemini_key.txt     ->  GEMINI_API_KEY
elevenlabs_key.txt ->  ELEVENLABS_API_KEY
```

The file holds just the key. `setup.sh` loads them when the app starts; the footer of the page shows
which were loaded (names only, never the keys). Key files are never saved to git or put into Docker
images. **Never paste a key into a chat, a code file or an email.**

## Sharing it

- **On your own computer**, the app is only reachable from your computer (that's the default).
- **On a server, for others:** see `docker-compose.https.yml`. It adds real HTTPS, but **the template
  has no logins**: anyone who can reach the address can use it. Add sign-in (with help from a
  developer or IT) before putting anything private on a server.
