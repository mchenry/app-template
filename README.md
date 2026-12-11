# App template: a small web app to build on

A working app, ready to change. It has the three parts most apps need, already connected:

- **A page** (the front end) in `static/`: what you see and click.
- **A server** (the back end) in `server.py`, written in Python: it does the work and saves data.
- **Ways to start it**: double-click, one command, or Docker.

The example app is a to-do list. It's there to be replaced: describe the app you want to Claude, and
it changes these files for you.

**This folder is a template: copy it, don't edit it.** Make a copy for each new app (see
"Make it yours" below), so this one stays a clean starting point for next time.

## Get it

**Download:** <https://github.com/mchenry/app-template/archive/refs/heads/main.zip>

Open the downloaded file to unzip it. You get a folder called `app-template-main`: that's the
template. Move it somewhere handy (for example a folder called `Apps` in your home folder), then
follow "Make it yours" below.

(Or, if you use git: `git clone https://github.com/mchenry/app-template.git`.)

## Start it

**On a Mac, the easiest way:** double-click **`Start.command`**. The app opens in its own window.
Close the window to stop it. The first start sets up Python and takes a minute or two.

> **If the Mac says it can't open `Start.command`** (it "can't be verified" or is "from an
> unidentified developer"): that's because it came from the internet and isn't registered with
> Apple. Click **Done**, then open **System Settings › Privacy & Security**, scroll down, and click
> **Open Anyway** next to `Start.command`. Confirm, and it opens. You only need to do this once per
> file. (On macOS 14 or older: right-click it, choose **Open**, then **Open** again.)
>
> The first time the app window opens, your Mac may ask whether it can **access files in your
> Documents folder** (or Desktop, or Downloads: wherever this folder is). Click **Allow**: the app
> needs to read its own files. The window reminds you if it's waiting on this.

**No Python yet?** On a Mac the app offers to install it for you from python.org: it downloads the
official installer, checks it's genuine, and opens Apple's Installer, where you click Continue,
Agree and Install and type your Mac password. (In Terminal it asks first; in the app window it's the
**Install Python** button.) You can also run `app/install-python.sh` yourself.

**The first time your app starts, Claude opens on it.** If you have the Claude desktop app, a new
Claude session opens on this folder with a first message already typed. Confirm the folder, press
Enter, and Claude asks what you'd like your app to do. (This happens once per app. Turn it off with
`OPEN_CLAUDE_ON_FIRST_START=0` in `config.sh`. The template itself doesn't do it: make a copy first.)

**To work on your app with Claude again later,** double-click **`Open in Claude`** in this folder
(`Open in Claude.app` on a Mac, `Open in Claude.bat` on Windows). A new Claude session opens on the
folder with a first message ready: *"Let's keep working on my app…"*. Confirm the folder, then press
Enter. See [Open in Claude](#open-in-claude) below.

**From a terminal**, in this folder:

| Command | What happens |
|---|---|
| `./run.sh` | Starts the server. Open http://localhost:8200 in your browser. Ctrl-C to stop. |
| `./run.sh --open` | The same, and opens your browser for you. |
| `./run.sh --app` | Opens the app in its own window; closing the window stops the server. |
| `./run.sh --port 9000` | Uses a different port (if 8200 is busy). |

**On Windows:** double-click **`Start.bat`**. The app opens in its own window (Microsoft Edge's app
mode, with no tabs or address bar), and a black window alongside it runs the server. Close the app
window to stop it. If Python 3.10 or newer is missing, it offers to install it from python.org for
your Windows account only, so no administrator password is needed. The first time an app copy starts,
Claude opens on it, as on a Mac. In PowerShell, `.\run.ps1` takes the same options as `./run.sh`.

> Windows may warn that `Start.bat` came from the internet: click **More info**, then **Run anyway**.
> **Not yet tested on a real Windows computer.** Please report what happens.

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
- **A Mac, Windows 10/11 or Linux computer.** The app window is a small Mac app on a Mac and Edge on
  Windows; Linux uses Chrome/Edge/Brave or your browser.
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
| `app/install-python.sh` | Installs Python from python.org on a Mac, if it's missing (asks first) | nothing |
| `Start.bat`, `run.ps1`, `app/install-python.ps1` | The same for Windows | nothing |
| `Open in Claude.app`, `Open in Claude.bat` | Open a Claude session on this folder (Mac, Windows) | nothing; copy into other projects too |
| `app/open-claude.sh`, `app/open-in-claude.applescript`, `app/build-opener.sh` | What's behind `Open in Claude.app`, and how to rebuild it | the messages, if you like |
| `app/` | The Mac app window, and its icon (`app/icon.png`) | usually nothing; replace `icon.png` with your own square PNG (1024×1024), or ask Claude to redraw it |
| `Dockerfile`, `docker-compose*.yml` | Docker, and putting it on a server with HTTPS | — |
| `CLAUDE.md` | Instructions Claude reads when working on this app | your own preferences |

## Make it yours

1. **Copy this whole folder** and give the copy your app's name (for example `reading-list`).
2. **Name the app** in the copy's `config.sh`: change `My App` to your app's name. That's the name
   on the window, in the Dock and at the top of the page.
3. **Start the copy** (double-click its `Start.command`). Claude opens on the folder by itself; press
   Enter to send the first message. (Or open the folder in the Claude desktop app's Code tab yourself.)
   Then describe what you want, for example:
   - *"Turn this into a reading list: title, author, link and a 'read' checkbox."*
   - *"Add a page where I can upload a CSV and see a summary."*
   - *"Use the Gemini API to suggest a title for each item."* (needs a key; see below)
4. **Check it in the app**, and tell Claude what's wrong in plain words.

Keep a copy that works before big changes (or ask Claude to set up git for you, which keeps every
version).

## Open in Claude

`Open in Claude.app` (Mac) and `Open in Claude.bat` (Windows) open a new Claude session on the
folder they're in, in the Claude desktop app, with a first message already typed. Claude asks you to
confirm the folder, and nothing is sent until you press Enter.

**In your app's folder**, the message is *"Let's keep working on my app, "Reading List". I'm not a
programmer. Please read README.md and CLAUDE.md, have a look at what the app does now, then ask me
what I'd like to change or add."*

**It also works for software that didn't come from this template.** Copy `Open in Claude` into the
top folder of any project you want to change (a tool someone gave you, an old app of your team's) and
double-click it. There the message is more careful, because that software could do anything when
it runs:

> This folder has existing software that I'd like to change. I'm not a programmer. First, look
> through it and explain in plain words what it is, what it does and how it's put together. Don't
> change or run anything yet: before running anything, tell me what it would do and ask me. Then,
> before we change anything, help me set up a safety net so I can always get back to how it is now
> (a saved copy, or git), and ask me what I'd like to change.

Good to know:
- **It doesn't change the folder.** The only thing added is the file itself.
- **First time on a Mac:** if it says it can't be verified, click **Done**, then **System Settings ›
  Privacy & Security › Open Anyway** (as for `Start.command` above). On Windows, if it warns the file
  came from the internet, click **More info**, then **Run anyway**.
- **You need the Claude desktop app** ([claude.ai/download](https://claude.ai/download)); if it's
  missing, it offers to take you there.
- To change the messages: `app/open-claude.sh` (Mac; then run `app/build-opener.sh` to rebuild the
  app) and `Open in Claude.bat` (Windows). Keep them in step.
- **Not yet tried on screen:** the link and messages were checked, but not seen opening in Claude, and
  the Windows file hasn't been run on Windows.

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
