# App built from the Literator app template

A small web app built from the Literator app template: a Python FastAPI server (`server.py`) and a plain
HTML/CSS/JavaScript front end (`static/`). The example feature is a to-do list saved in
`data/items.json`; it's meant to be replaced with whatever the owner wants.

When you build the owner's app, **replace the placeholder**: remove the "This is a placeholder" intro
card and the to-do example (page, `app.js` code, `/api/items` routes) unless the owner wants to keep
or reshape them, and give the page their app's own title and content. Keep the plumbing
(`/api/status`, `/api/app/live`, `/api/app/pages`, the theme toggle, the CSS variables).

## Who you're working with

The owner is likely **not a programmer**. Their job is to say what they want and check that it works;
yours is to build it and explain it.
- Use plain language. Explain technical terms briefly the first time.
- Describe changes by what they'll see and be able to do, not by code structure. Don't paste code
  unless asked.
- Before a big change, explain the plan in a few plain sentences and wait for a go-ahead.
- After a change, show it working (start the preview) and suggest what to check.
- If something fails, say what went wrong in plain words and fix it; don't hand them a stack trace.

## How it's put together

- `server.py`: FastAPI. API routes under `/api/...`; serves `static/` with caching off so edits show
  on reload. `/api/status` (name and loaded key names), `/api/app/live` and `/api/app/pages` are used
  by `run.sh --app` and the Mac app to detect the window closing: keep them.
- `static/index.html`, `style.css` (design values as CSS variables in `:root`, dark mode in
  `:root.dark`), `app.js` (talks to the API with `fetch`). No build step and no front-end framework:
  keep it that way unless the owner agrees otherwise, so there's nothing to install.
- `data/`: saved data, JSON files written atomically under a lock. Fine for one person's app; if it
  needs many users or lots of data, suggest SQLite (built into Python) and explain why.
- `config.sh`: `APP_NAME` and `APP_PORT`, read by setup.sh, run.sh, the Mac app build and Docker.
- `setup.sh` (sourced): loads `*_key.txt` files as `<NAME>_API_KEY` environment variables, and
  creates/updates `.venv` from `requirements.txt`. `run.sh`: starts it (`--open`, `--app`, `--port`).
  `Start.command`: double-click on a Mac. `app/`: the Mac window (Swift, built by `app/build.sh`).
- Docker: `Dockerfile`, `docker-compose.yml` (keys passed by name, `data/` mounted),
  `docker-compose.https.yml` (Traefik + Let's Encrypt for a server).

## Rules of thumb

- **Run it with `./run.sh`** (or the `app` preview in `.claude/launch.json`); don't install packages
  system-wide. New Python packages go in `requirements.txt` (setup.sh installs them into `.venv` next
  start). Tell the owner before adding one, in a sentence, and why.
- **Keys:** read them with `os.environ.get("<NAME>_API_KEY")`. Never put a key in code, in a file
  that's committed, or in the page. If a key is missing, show a clear message saying which
  `*_key.txt` file to create. If a new key is needed in Docker, add its name to
  `docker-compose.yml`'s environment list.
- **Front end:** reuse the CSS variables; keep it accessible (real buttons, labels, focus styles,
  enough contrast) and working on phones.
- **Keep it starting:** after changes, make sure `./run.sh` still starts it and the page loads
  without errors. Keep `README.md`'s "What's where" table accurate.
- **Safety:** it listens on 127.0.0.1 only by default. It has no logins: say so before anyone
  puts it on a server for others, and suggest getting help to add sign-in.
