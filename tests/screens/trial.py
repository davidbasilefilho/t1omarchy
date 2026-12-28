import json, os, re, subprocess, threading, time

D = "/tmp/screens"
RUN = f"/run/user/{os.getuid()}"
HOST = {**os.environ, "OMARCHY_PATH": "/usr/share/omarchy", "XDG_RUNTIME_DIR": RUN, "WAYLAND_DISPLAY": "wayland-1", "DBUS_SESSION_BUS_ADDRESS": f"unix:path={RUN}/bus",
        "HYPRLAND_INSTANCE_SIGNATURE": os.listdir(RUN + "/hypr")[0]}
SCREEN = {}

def sh(env, *a, t=40):
    try: r = subprocess.run(a, capture_output=True, text=True, env=env, timeout=t)
    except subprocess.TimeoutExpired: return "TIMEOUT"
    return (r.stdout + r.stderr).strip()
def hypr(env, what): return json.loads(sh(env, "hyprctl", "-j", what) or "null")
def lua(env, code): return sh(env, "hyprctl", "dispatch", code)
def agent(env, *a): return sh(env, "omarchy", "agent", "computer", *a, "--foreground")
def say(*a): print(f"[{time.time()-T:5.1f}]", *a, flush=True)
def short(s, n=300): return re.sub(r"\s+", " ", s)[:n]
def mem(): return int(re.search(r"MemAvailable:\s+(\d+)", open("/proc/meminfo").read()).group(1)) // 1024
T = time.time()
print(sh(HOST, 'sh', '-c', 'command -v omarchy omarchy-agent-computer; env | grep OMARCHY; file -L $(command -v omarchy-agent-computer) | cut -c1-120'))

def wait(what, check, t=20):
    end = time.time() + t
    while time.time() < end:
        v = check()
        if v: return v
        time.sleep(.2)
    say("NEVER:", what)

def window(env, title): return next((c for c in hypr(env, "clients") if title in c["title"] or title in c["class"]), None)

def step(name, f):
    try: f()
    except Exception as e: say(name, "ERROR", type(e).__name__, e)

# The person: a terminal that keeps everything they type.
say("person's screen", [(m["name"], m["width"], m["height"], m["scale"]) for m in hypr(HOST, "monitors")], "free MiB", mem())
lua(HOST, "hl.dsp.exec_cmd([[foot -T person sh -c 'stty -echo; cat > /tmp/screens/person.txt']])")
wait("person's window", lambda: window(HOST, "person"))
focus, typed, stop = [], [], threading.Event()
def person():
    n = 0
    while not stop.is_set():
        w = hypr(HOST, "activewindow") or {}
        v = (w.get("title"), hypr(HOST, "cursorpos"))
        if not focus or focus[-1] != v: focus.append(v)
        sh(HOST, "wtype", f"line {n} of the person\n"); typed.append(n); n += 1
        time.sleep(.1)

# The same typing with no agent at all, to know what the typing tool loses by itself.
import difflib
for i in range(170): sh(HOST, "wtype", f"line {i} of the person\n"); time.sleep(.1)
time.sleep(1); text = open(D + "/person.txt").read(); want = "".join(f"line {i} of the person\n" for i in range(170)); base = len(text)
say("alone:", "all there" if text == want else [l for l in difflib.unified_diff(want.splitlines(), text.splitlines(), lineterm="", n=0)][:20])
# The screen of the agents.
free = mem(); t = time.time()
cmd = f"env -u NOTIFY_SOCKET dbus-run-session -- sh -c 'exec Hyprland -c {D}/screen.lua >{D}/log 2>&1'"
say("start", lua(HOST, f'hl.dsp.exec_cmd([==[{cmd}]==], {{ workspace = "special:agents silent", focus_on_activate = false, no_initial_focus = true, render_unfocused = true }})'))
if not wait("agents' screen", lambda: os.path.exists(D + "/env.json")):
    print(open(D + "/log").read()[-3000:]); print(hypr(HOST, "clients")); raise SystemExit
SCREEN = {**HOST, **json.load(open(D + "/env.json"))}
say(f"agents' screen ready in {time.time()-t:.1f}s", [(m["name"], m["width"], m["height"], m["scale"]) for m in hypr(SCREEN, "monitors")], "MiB used", free - mem())
threading.Thread(target=person, daemon=True).start()

# Each agent's workspace on an output of its own, so that all of them are always drawn.
for n in (1, 2):
    say("output", n, sh(SCREEN, "hyprctl", "output", "create", "headless", f"agent-{n}"))
    say(lua(SCREEN, f'hl.dsp.workspace.move({{ workspace = "{n}", monitor = "agent-{n}" }})'))
    say(lua(SCREEN, f'hl.dsp.focus({{ monitor = "agent-{n}" }})'), lua(SCREEN, f'hl.dsp.focus({{ workspace = "{n}" }})'), lua(SCREEN, f'hl.dsp.workspace.move({{ workspace = "{n}", monitor = "agent-{n}" }})'))
say("outputs", [(m["name"], m["width"], m["height"], m["x"], m["y"], m["activeWorkspace"]["name"]) for m in hypr(SCREEN, "monitors")])

def each(f):
    ts = [threading.Thread(target=step, args=(f.__name__, lambda n=n: f(n))) for n in (1, 2)]
    [x.start() for x in ts]; [x.join() for x in ts]

def opens(n):
    say(n, "opens", lua(SCREEN, f'hl.dsp.exec_cmd([[google-chrome-stable --user-data-dir={D}/profile-{n} --no-first-run --no-default-browser-check --password-store=basic --force-renderer-accessibility --ozone-platform=wayland --class=browser-{n} file://{D}/page.html]], {{ workspace = "{n} silent" }})'))
    lua(SCREEN, f'hl.dsp.exec_cmd([[foot -T notes-{n} -a notes-{n} sh -c "stty -echo; cat > {D}/notes-{n}.txt"]], {{ workspace = "{n} silent" }})')
    wait(f"browser {n}", lambda: window(SCREEN, f"browser-{n}")); wait(f"notes {n}", lambda: window(SCREEN, f"notes-{n}")); time.sleep(3)
each(opens)
def show_windows(): say("windows", [(c["class"], c["title"], c["workspace"]["name"], c["at"], c["size"]) for c in hypr(SCREEN, "clients")], "shown", hypr(SCREEN, "activeworkspace")["name"], "free MiB", mem())
show_windows()

def by_name(n):
    for a in (["controls", "--window", f"browser-{n}", "--find", "Name"], ["press", "Name", "--window", f"browser-{n}", "--text", f"ação {n}"], ["press", "Greet", "--window", f"browser-{n}"]):
        s = time.time(); r = agent(SCREEN, *a); say(n, f"{time.time()-s:.1f}s", " ".join(a[:2]), "->", short(r))
each(by_name); show_windows()

def pictures(n): say(n, "picture", short(agent(SCREEN, "screenshot", "--window", f"browser-{n}", "--out", f"{D}/window-{n}.png")))
each(pictures); show_windows()

def types(n):
    for i in range(3): say(n, "types", short(agent(SCREEN, "type", f"agent {n} line {i}", "--window", f"notes-{n}"), 160)); 
each(types)
time.sleep(.5)
for n in (1, 2): agent(SCREEN, "key", "Return", "--window", f"notes-{n}")
time.sleep(.5)
for n in (1, 2): say("typed without turns", n, repr(open(f"{D}/notes-{n}.txt").read()))
show_windows()


# The same keys again, one agent at a time.
turn = threading.Lock()
def turns(n):
    for i in range(3):
        with turn: agent(SCREEN, "type", f"turn {n} line {i}", "--window", f"notes-{n}"); agent(SCREEN, "key", "Return", "--window", f"notes-{n}")
each(turns); time.sleep(.5)
for n in (1, 2): say("typed with turns", n, repr(open(f"{D}/notes-{n}.txt").read()[-60:]))

# The browser, as an agent would use it: a long page with every kind of control.
def browser(n):
    w = ["--window", f"browser-{n}"]
    for a in (["press", "Address and search bar", *w, "--text", f"file://{D}/shop.html", "--enter"], ["controls", *w, "--limit", "60"],
              ["read", *w, "--limit", "700"], ["press", "Size", *w, "--text", "Large"], ["press", "Gift wrap", *w], ["press", "Notes", *w, "--text", "olá, café"],
              ["press", "Editor", *w, "--text", "rich text"], ["press", "Not a button", *w], ["press", "Ask", *w], ["press", "OK", *w], ["press", "Inside frame", *w], ["press", "Shadow button", *w], ["press", "Load more", *w], ["controls", *w, "--find", "Item 80", "--scroll"], ["press", "Item 80", *w],
              ["controls", *w, "--find", "Open tab", "--scroll"], ["press", "Open tab", *w],
              ["screenshot", *w, "--out", f"{D}/shop-{n}.png"], ["read", *w, "--limit", "1500"]):
        s = time.time(); r = agent(SCREEN, *a); say(n, f"{time.time()-s:.1f}s", " ".join(a[:2]), "->", short(r, 1500 if a[0] in ("controls", "read") and n == 1 else 330))
each(browser); show_windows()

# The person opens the agents' screen and tries to use it, first read-only and then not.
stop.set(); time.sleep(1)
screen = next(c for c in hypr(HOST, "clients") if c["workspace"]["name"] == "special:agents")
agent(SCREEN, "press", "Address and search bar", "--window", "browser-1", "--text", f"file://{D}/page.html", "--enter"); time.sleep(1)
def shot(name): sh(HOST, "grim", f"{D}/{name}.png"); sh(SCREEN, "grim", "-o", "WAYLAND-1", f"{D}/{name}-inside.png")
shot("a-before")
say("shows workspace 1 to the person", lua(SCREEN, 'hl.dsp.workspace.move({ workspace = "1", monitor = "WAYLAND-1" })'), lua(SCREEN, 'hl.dsp.focus({ workspace = "1" })')); time.sleep(1)
def tries(what):
    c = window(SCREEN, "browser-1"); m = next(m for m in hypr(SCREEN, "monitors") if m["name"] == "WAYLAND-1")
    h = next(x for x in hypr(HOST, "clients") if x["address"] == screen["address"])
    x, y = h["at"][0] + c["at"][0] - m["x"] + 200, h["at"][1] + c["at"][1] - m["y"] + 600
    say(what, "click", short(agent(HOST, "click", str(x), str(y)))); time.sleep(.5)
    say(what, "page says", window(SCREEN, "browser-1")["title"], "| person's focus", (hypr(HOST, "activewindow") or {}).get("title"))
prop = lambda name, v: say(name, v, lua(HOST, f'hl.dsp.window.set_prop({{ window = "address:{screen["address"]}", prop = "{name}", value = "{v}" }})'))
prop("no_focus", 1)
say("opens it", lua(HOST, 'hl.dsp.workspace.toggle_special("agents")')); time.sleep(1)
shot("b-open"); tries("watching"); shot("c-watching"); time.sleep(3); shot("d-later")
say("agent works while watched", short(agent(SCREEN, "press", "Name", "--window", "browser-1", "--text", "x")), "| agent 2", short(agent(SCREEN, "press", "Address and search bar", "--window", "browser-2", "--text", f"file://{D}/page.html", "--enter"), 120))
shot("e-worked"); prop("no_focus", 0); tries("using"); shot("f-using")
say("layers", list((hypr(HOST, "layers") or {}).values())[0]["levels"].keys(), [(l["namespace"], k) for m in hypr(HOST, "layers").values() for k, v in m["levels"].items() for l in v])
lua(HOST, 'hl.dsp.workspace.toggle_special("agents")'); time.sleep(1); shot("g-closed")
say("focus of the person", focus)
text = open(D + "/person.txt").read()[base:]; import difflib; want = "".join(f"line {i} of the person\n" for i in typed)
say("person's lines", len(typed), "all there" if text == want else "DIFFERENT " + repr([l for l in difflib.unified_diff(want.splitlines(), text.splitlines(), lineterm="", n=0)][:20]))
