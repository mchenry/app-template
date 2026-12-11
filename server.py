#!/usr/bin/env python3
"""The back end (server) of a small web app.

It does two jobs:
  1. Serves the page you see: the files in static/ (index.html, style.css, app.js).
  2. Answers the page's requests for data, at addresses starting with /api/.
     The example is a to-do list, saved in data/items.json so it survives restarts.

Start it with ./run.sh (it sets everything up the first time), then open http://localhost:8200
    ./run.sh --port 9000          # a different port
    .venv/bin/python server.py --host 0.0.0.0 --port 8200

API keys: put each one in a file named like gemini_key.txt in this folder. setup.sh turns it into
the environment variable GEMINI_API_KEY, which code here can read with os.environ.get(...).
Key files are never saved to git (see .gitignore).
"""

import argparse
import asyncio
import json
import logging
import os
import threading
import time
import uuid
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse, StreamingResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

APP_NAME = os.environ.get("APP_NAME", "My App")

ROOT = Path(__file__).resolve().parent
STATIC = ROOT / "static"
DATA = ROOT / "data"
ITEMS_FILE = DATA / "items.json"

log = logging.getLogger("app")
lock = threading.Lock()  # one change to items.json at a time

app = FastAPI(title=APP_NAME)


# --------------------------------------------------------------------------- saving and loading

def load_items():
    if not ITEMS_FILE.exists():
        return []
    try:
        return json.loads(ITEMS_FILE.read_text())
    except (OSError, json.JSONDecodeError):
        log.warning("couldn't read %s; starting with an empty list", ITEMS_FILE)
        return []


def save_items(items):
    DATA.mkdir(exist_ok=True)
    tmp = ITEMS_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(items, indent=2))
    tmp.replace(ITEMS_FILE)  # write then swap, so a crash never leaves half a file


# --------------------------------------------------------------------------- the API (data for the page)

class NewItem(BaseModel):
    text: str


class ItemChange(BaseModel):
    done: bool | None = None
    text: str | None = None


@app.get("/api/status")
def status():
    """What the page shows in its footer: the app's name and which keys were loaded (names only)."""
    keys = sorted(k for k in os.environ if k.endswith("_API_KEY") and os.environ[k])
    return {"app": APP_NAME, "keys": keys}


@app.get("/api/items")
def list_items():
    return load_items()


@app.post("/api/items")
def add_item(new: NewItem):
    text = new.text.strip()
    if not text:
        raise HTTPException(400, "The item is empty.")
    item = {"id": uuid.uuid4().hex[:8], "text": text[:500], "done": False, "created": time.time()}
    with lock:
        items = load_items()
        items.append(item)
        save_items(items)
    return item


@app.patch("/api/items/{item_id}")
def change_item(item_id: str, change: ItemChange):
    with lock:
        items = load_items()
        for item in items:
            if item["id"] == item_id:
                if change.done is not None:
                    item["done"] = change.done
                if change.text is not None and change.text.strip():
                    item["text"] = change.text.strip()[:500]
                save_items(items)
                return item
    raise HTTPException(404, "No such item.")


@app.delete("/api/items/{item_id}")
def delete_item(item_id: str):
    with lock:
        items = load_items()
        kept = [i for i in items if i["id"] != item_id]
        if len(kept) == len(items):
            raise HTTPException(404, "No such item.")
        save_items(kept)
    return {"deleted": item_id}


# --------------------------------------------------------------------------- app-window support
# Each open page keeps one of these connections open. `./run.sh --app` counts them, so it can stop
# the server when the app window is closed. You don't need to change this.

live_pages = 0


@app.get("/api/app/live")
async def app_live():
    async def stream():
        global live_pages
        live_pages += 1
        try:
            while True:
                yield ": still here\n\n"
                await asyncio.sleep(15)
        finally:
            live_pages -= 1
    return StreamingResponse(stream(), media_type="text/event-stream", headers={"Cache-Control": "no-cache"})


@app.get("/api/app/pages")
def app_pages():
    return {"open": live_pages}


# --------------------------------------------------------------------------- the page itself

@app.get("/")
def index():
    return FileResponse(STATIC / "index.html", headers={"Cache-Control": "no-cache"})


class NoCacheStatic(StaticFiles):
    """Always re-check the page's files, so edits show up when you reload."""

    def file_response(self, *args, **kwargs):
        resp = super().file_response(*args, **kwargs)
        resp.headers["Cache-Control"] = "no-cache"
        return resp


app.mount("/static", NoCacheStatic(directory=STATIC), name="static")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--host", default=os.environ.get("APP_HOST", "127.0.0.1"),
                    help="127.0.0.1 = this computer only (default); 0.0.0.0 = reachable from other machines")
    ap.add_argument("--port", type=int, default=int(os.environ.get("APP_PORT", "8200")))
    a = ap.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
    DATA.mkdir(exist_ok=True)
    import uvicorn
    log.info("%s running at http://%s:%d", APP_NAME, "localhost" if a.host == "127.0.0.1" else a.host, a.port)
    # Open pages hold a connection open (/api/app/live); don't wait for them when stopping.
    uvicorn.run(app, host=a.host, port=a.port, timeout_graceful_shutdown=1)
