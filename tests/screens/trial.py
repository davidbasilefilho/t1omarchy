import json, os, re, subprocess, threading, time

D = "/tmp/screens"
RUN = f"/run/user/{os.getuid()}"
HOST = {**os.environ, "XDG_RUNTIME_DIR": RUN, "WAYLAND_DISPLAY": "wayland-1", "DBUS_SESSION_BUS_ADDRESS": f"unix:path={RUN}/bus",
        "HYPRLAND_INSTANCE_SIGNATURE": os.listdir(RUN + "/hypr")[0], "PATH": "/usr/share/omarchy/bin:" + os.environ["PATH"]}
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

# The screen of the agents.
free = mem(); t = time.time()
cmd = f"env -u NOTIFY_SOCKET dbus-run-session -- sh -c 'exec Hyprland -c {D}/screen.lua >{D}/log 2>&1'"
say("start", lua(HOST, f'hl.dsp.exec_cmd([==[{cmd}]==], {{ workspace = "special:agents silent", focus_on_activate = false, no_initial_focus = true, render_unfocused = true }})'))
if not wait("agents' screen", lambda: os.path.exists(D + "/env.json")):
    print(open(D + "/log").read()[-3000:]); print(hypr(HOST, "clients")); raise SystemExit
SCREEN = {**HOST, **json.load(open(D + "/env.json"))}
say(f"agents' screen ready in {time.time()-t:.1f}s", [(m["name"], m["width"], m["height"], m["scale"]) for m in hypr(SCREEN, "monitors")], "MiB used", free - mem())
threading.Thread(target=person, daemon=True).start()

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

say("agents' screen from outside:", short(sh(HOST, "omarchy", "agent", "computer", "screenshot", "--foreground", "--out", D + "/person.png")))
stop.set(); time.sleep(1)
say("focus of the person", focus)
text = open(D + "/person.txt").read(); want = "".join(f"line {i} of the person\n" for i in typed)
say("person's lines", len(typed), "all there" if text == want else "DIFFERENT " + repr(text[-300:]))
