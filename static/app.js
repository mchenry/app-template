// The front end. It shows the to-do list and asks the server (server.py) to load and
// save it, using the addresses that start with /api/.

const $ = (id) => document.getElementById(id);

// ---------------------------------------------------------------- talking to the server

async function api(method, path, body) {
  const res = await fetch(path, {
    method,
    headers: body ? { "Content-Type": "application/json" } : {},
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!res.ok) {
    let message = `The server said ${res.status}.`;
    try { message = (await res.json()).detail || message; } catch (e) { /* not JSON */ }
    throw new Error(message);
  }
  return res.json();
}

function showError(err) {
  $("error").textContent = err ? (err.message || String(err)) : "";
  $("error").hidden = !err;
}

// ---------------------------------------------------------------- showing the list

function render(items) {
  const list = $("items");
  list.innerHTML = "";
  for (const item of items) {
    const li = document.createElement("li");
    li.className = item.done ? "done" : "";

    const box = document.createElement("input");
    box.type = "checkbox";
    box.checked = item.done;
    box.setAttribute("aria-label", `Done: ${item.text}`);
    box.addEventListener("change", () => update(item.id, { done: box.checked }));

    const text = document.createElement("span");
    text.className = "text";
    text.textContent = item.text;

    const del = document.createElement("button");
    del.type = "button";
    del.className = "delete";
    del.textContent = "Delete";
    del.setAttribute("aria-label", `Delete: ${item.text}`);
    del.addEventListener("click", () => remove(item.id));

    li.append(box, text, del);
    list.append(li);
  }
  $("empty").hidden = items.length > 0;
}

async function refresh() {
  try {
    render(await api("GET", "/api/items"));
    showError(null);
  } catch (err) {
    showError(new Error("Couldn't reach the server. Is it running?"));
  }
}

// ---------------------------------------------------------------- changing the list

async function add(text) {
  $("newText").value = "";  // clear right away, so the next item can be typed while this one saves
  try {
    await api("POST", "/api/items", { text });
    await refresh();
  } catch (err) {
    if (!$("newText").value) $("newText").value = text;  // give it back so nothing is lost
    showError(err);
  }
}

async function update(id, change) {
  try { await api("PATCH", `/api/items/${id}`, change); await refresh(); } catch (err) { showError(err); }
}

async function remove(id) {
  try { await api("DELETE", `/api/items/${id}`); await refresh(); } catch (err) { showError(err); }
}

// ---------------------------------------------------------------- light and dark mode (remembered on this computer)

function applyTheme(theme) {
  document.documentElement.classList.toggle("dark", theme === "dark");
}
applyTheme(localStorage.getItem("theme") ||
  (window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light"));
$("themeToggle").addEventListener("click", () => {
  const next = document.documentElement.classList.contains("dark") ? "light" : "dark";
  localStorage.setItem("theme", next);
  applyTheme(next);
});

// ---------------------------------------------------------------- start up

$("addForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const text = $("newText").value.trim();
  if (text) add(text);
});

(async () => {
  try {
    const s = await api("GET", "/api/status");
    document.title = s.app;
    $("appName").textContent = s.app;
    $("status").textContent = s.keys.length ? `Keys loaded: ${s.keys.join(", ")}` : "Running. No API keys loaded.";
  } catch (err) {
    $("status").textContent = "Not connected to the server.";
  }
  refresh();
})();

// Lets `./run.sh --app` notice when the app window is closed (and stop the server).
try { new EventSource("/api/app/live"); } catch (e) { /* only needed in app mode */ }
