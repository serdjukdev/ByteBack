# Собирает буклет docs/booklet.pdf (A4, английский): правила и числа берёт из кода, картинки - из assets.
# Run: python booklet.py [--out file.pdf] [--html]  (needs Pillow and Google Chrome or Microsoft Edge)
# The build (.vscode/tasks.json) writes it next to ByteBack.nex too.
import base64, io, os, random, re, shutil, subprocess, sys, tempfile
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "docs", "booklet.pdf")
BROWSERS = [r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"]

# ---------- numbers from the code ----------
def equs():
    v = {}
    d = os.path.join(ROOT, "code", "byteback")
    for name in sorted(os.listdir(d)):
        if not name.endswith(".asm"):
            continue
        for line in open(os.path.join(d, name), encoding="utf-8", errors="replace"):
            m = re.match(r"\s*(\w+):?\s+equ\s+(#[0-9A-Fa-f]+|%[01]+|\d+)\s*(;|$)", line)
            if m:
                t = m.group(2)
                v[m.group(1)] = int(t[1:], 16) if t[0] == "#" else int(t[1:], 2) if t[0] == "%" else int(t)
    return v
E = equs()
FPS = 50
def sec(frames):
    s = frames / FPS
    return f"{s:.1f}".rstrip("0").rstrip(".")
DIFFS = ["EASY", "NORMAL", "HARD"]
D = {k: [E[f"DIFF_{n}_{k}"] for n in DIFFS] for k in ("LOOPS", "NODES", "MOBS", "FOODS", "LAMPS", "CAPS")}
CELL = E["BBK_CELL"]
hero_step = CELL // E["BBK_SPEED"]
mob_step = CELL // E["BBK_MOB_SPEED"]
wait_steps = E["BBK_MOB_WAIT"] // mob_step
bored_steps = E["BBK_MOB_BORED"] // mob_step
MAXE, MOVES = E["BBK_ENERGY_MAX"], E["BBK_ENERGY_MOVES"]
def moves(energy):
    return round(energy * MOVES / MAXE)
N = dict(
    see=E["BBK_MOB_SEE"], zone=E["BBK_MOB_SEE"] * 2 + 1, span=E["BBK_MOB_SPAN"],
    chase=round(100 - E["BBK_MOB_LAZY"] * 100 / 256),
    wait=sec(wait_steps * mob_step), bored=sec(bored_steps * mob_step),
    hero_cell=sec(hero_step), mob_cell=sec(mob_step),
    hero_cps=f"{FPS / hero_step:.1f}".rstrip("0").rstrip("."), mob_cps=f"{FPS / mob_step:.1f}".rstrip("0").rstrip("."),
    faster=f"{mob_step / hero_step:g}",
    sit=sec(E["BBK_SIT"]), f_sword=sec(E["BBK_FIGHT_SWORD"]), f_hands=sec(E["BBK_FIGHT_HANDS"]),
    f_sit=sec(E["BBK_FIGHT_SIT"]), luck=round(256 / E["BBK_LUCK"]),
    c_sword=moves(E["BBK_COST_SWORD"]), c_hands=moves(E["BBK_COST_HANDS"]),
    battery=moves(E["BBK_FOOD_ENERGY"]), full=MOVES,
    path=sec(E["BBK_PATH_TIME"]), path_cps=FPS // E["BBK_PATH_STEP"],
    path_max=E["BBK_PATH_TIME"] // E["BBK_PATH_STEP"],
    free=E["BBK_MOB_FREE"] * 2, apart=E["BBK_MOB_APART"],
    view_w=E["VIEW_W"], view_h=E["VIEW_H"], near_x=E["NEAR_X"], near_y=E["NEAR_Y"],
    low=moves(E["LOW_ENERGY"]),
    freeze=sec(E["CAP_FREEZE"]), warn=sec(E["CAP_WARN"]), charge=sec(E["CAP_CHARGE"]),
    calm=sec(E["CAP_FREEZE"] - E["CAP_WARN"]), run=E["CAP_FREEZE"] // hero_step,
)

# ---------- pictures ----------
def png(rel):
    return Image.open(os.path.join(HERE, rel)).convert("RGBA")
def frame0(rel, w=16):
    return png(rel).crop((0, 0, w, 16))
def big(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)
def uri(img):
    b = io.BytesIO()
    img.save(b, "PNG")
    return "data:image/png;base64," + base64.b64encode(b.getvalue()).decode()
def tag(img, k, cls="px", w=None):
    if w:
        return f'<img class="{cls}" src="{uri(big(img, k))}" style="width:{w}mm;height:auto">'
    return f'<img class="{cls}" src="{uri(big(img, k))}" width="{img.width * k}" height="{img.height * k}">'

SPR = {n: frame0(f"sprites/{n}.png") for n in ("hero", "byte", "bug", "bug_hunt", "iron", "battery", "lamp", "capacitor", "capacitor_empty", "bug_frozen", "sit", "fight")}
MEDALS = {n: png(f"medals/{n}.png").crop((0, 0, 32, 32)) for n in ("iron", "lamp", "battery", "time")}
MEDAL_DARK = png("medals/time.png").crop((128, 0, 160, 32))
CELLS = {n: png(f"cells/{n}.png") for n in ("floor", "wall", "start")}
VIEW = {n: png(f"view/{n}.png") for n in ("floor", "wall", "start", "hero", "bug", "byte", "iron", "battery", "lamp")}

def maze(w, h, seed, loops):
    """cells w x h (odd), 1 = floor"""
    rnd = random.Random(seed)
    g = [[0] * w for _ in range(h)]
    stack = [(1, 1)]
    g[1][1] = 1
    while stack:
        x, y = stack[-1]
        ways = [(dx, dy) for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2))
                if 0 < x + dx < w - 1 and 0 < y + dy < h - 1 and not g[y + dy][x + dx]]
        if not ways:
            stack.pop()
            continue
        dx, dy = rnd.choice(ways)
        g[y + dy // 2][x + dx // 2] = 1
        g[y + dy][x + dx] = 1
        stack.append((x + dx, y + dy))
    for _ in range(loops):
        x, y = rnd.randrange(1, w - 1), rnd.randrange(1, h - 1)
        if (x + y) % 2 and not g[y][x]:
            g[y][x] = 1
    return g

def paste(dst, img, x, y):
    dst.alpha_composite(img, (x, y))

def field_scene():
    """the window: hero, a bug, items in the walls"""
    m = ["#########",
         "#...#.I.#",
         "#.C.#.#.#",
         "#.#...#.B",
         "#.###.#.#",
         "#...L...#",
         "###.###.#"]
    img = Image.new("RGBA", (9 * CELL, 7 * CELL), (0, 0, 0, 255))
    for y, row in enumerate(m):
        for x, c in enumerate(row):
            paste(img, CELLS["floor" if c == "." else "wall"], x * CELL, y * CELL)
            if c in "IBLC":
                paste(img, {"I": SPR["iron"], "B": SPR["battery"], "L": SPR["lamp"], "C": SPR["capacitor"]}[c], x * CELL + 4, y * CELL + 4)
    paste(img, SPR["hero"], 5 * CELL + 4, 3 * CELL + 4)
    paste(img, SPR["bug"], 1 * CELL + 4, 5 * CELL + 4)
    return img

def room_scene(m, hero):
    """a room 3x3 and the tracks around; S - the port, T - the byte on the floor"""
    img = Image.new("RGBA", (7 * CELL, 7 * CELL), (0, 0, 0, 255))
    for y, row in enumerate(m):
        for x, c in enumerate(row):
            paste(img, CELLS[{"#": "wall", ".": "floor", "S": "start", "T": "floor"}[c]], x * CELL, y * CELL)
            if c == "T":
                paste(img, SPR["byte"], x * CELL + 4, y * CELL + 4)
    paste(img, SPR["hero"], hero[0] * CELL + 4, hero[1] * CELL + 4)
    return img

def start_scene():
    return room_scene([".....#.",
                       ".###.#.",
                       ".#...#.",
                       ".#.S.#.",
                       ".....#.",
                       ".#####.",
                       "......."], (2, 3))

def byte_scene():
    return room_scene([".#.....",
                       ".#.###.",
                       ".#...#.",
                       ".#.T.#.",
                       ".#.....",
                       ".#####.",
                       "......."], (4, 3))

def freeze_scene():
    """a used capacitor, the bit walks through frozen bugs"""
    m = ["#############",
         "#...#.......#",
         "#.#.#.###.#.#",
         "#...........#",
         "###C#.#.###.#"]
    img = Image.new("RGBA", (13 * CELL, 5 * CELL), (0, 0, 0, 255))
    for y, row in enumerate(m):
        for x, c in enumerate(row):
            paste(img, CELLS["floor" if c == "." else "wall"], x * CELL, y * CELL)
            if c == "C":
                paste(img, SPR["capacitor_empty"], x * CELL + 4, y * CELL + 4)
    for x, y in ((6, 3), (9, 3), (7, 1)):
        paste(img, SPR["bug_frozen"], x * CELL + 4, y * CELL + 4)
    paste(img, SPR["hero"], 6 * CELL - 10, 3 * CELL + 4)
    return img

def view_maze(w, h, seed, loops):
    g = maze(w, h, seed, loops)
    img = Image.new("RGBA", (w * 8, h * 8), (0, 0, 0, 255))
    for y in range(h):
        for x in range(w):
            paste(img, VIEW["floor" if g[y][x] else "wall"], x * 8, y * 8)
    return g, img

def sense_scene():
    w, h = 27, 19
    g, img = view_maze(w, h, 7, 30)
    bx, by = 9, 9
    hx, hy = 13, 5
    ox, oy = 23, 13
    for x, y in ((bx, by), (hx, hy), (ox, oy)):
        g[y][x] = 1
        paste(img, VIEW["floor"], x * 8, y * 8)
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    s = N["see"]
    d.rectangle(((bx - s) * 8, (by - s) * 8, (bx + s + 1) * 8 - 1, (by + s + 1) * 8 - 1),
                fill=(255, 90, 71, 70), outline=(255, 90, 71, 255), width=2)
    img.alpha_composite(over)
    paste(img, VIEW["bug"], bx * 8, by * 8)
    paste(img, VIEW["bug"], ox * 8, oy * 8)
    paste(img, VIEW["hero"], hx * 8, hy * 8)
    return img

def path_scene():
    w, h = 27, 15
    g, img = view_maze(w, h, 21, 12)
    a, b = (1, 7), (25, 7)
    from collections import deque
    prev = {a: None}
    q = deque([a])
    while q:
        c = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + dx, c[1] + dy)
            if 0 <= n[0] < w and 0 <= n[1] < h and g[n[1]][n[0]] and n not in prev:
                prev[n] = c
                q.append(n)
    d = ImageDraw.Draw(img)
    c = b
    while c in prev and c is not None:
        d.rectangle((c[0] * 8, c[1] * 8, c[0] * 8 + 7, c[1] * 8 + 7), fill=(215, 215, 0, 255))
        c = prev[c]
    paste(img, VIEW["hero"], a[0] * 8, a[1] * 8)
    paste(img, VIEW["byte"], b[0] * 8, b[1] * 8)
    paste(img, VIEW["lamp"], a[0] * 8, (a[1] - 1) * 8) if not g[a[1] - 1][a[0]] else None
    return img

def hud():
    full, empty = png("sprites/bar_full.png"), png("sprites/bar_empty.png")
    fr = png("sprites/frame.png")
    segs = MAXE // 16
    img = Image.new("RGBA", (24 + 8 + segs * 16, 24), (0, 0, 0, 255))
    paste(img, fr, 0, 0)
    paste(img, SPR["iron"], 4, 4)
    for i in range(segs):
        paste(img, full if i < segs * 2 // 3 else empty, 32 + i * 16, 4)
    return img

def pointer_scene():
    fs = field_scene().crop((0, 0, 9 * CELL, 7 * CELL))
    img = Image.new("RGBA", (fs.width + 48, fs.height + 48), (40, 42, 54, 255))
    paste(img, fs, 24, 24)
    paste(img, png("sprites/pointer_22.png"), img.width - 20, 40)
    return img

def rgb8(c):
    return ((c >> 5) * 255 // 7, ((c >> 2) & 7) * 255 // 7, (c & 3) * 255 // 3, 255)

def route_scene():
    """the map after a game, as route.asm draws it"""
    from collections import deque
    n = 63
    g = maze(n, n, 5, 300)
    k = 3
    img = Image.new("RGBA", (64 * k, 64 * k), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    def cell(x, y, c):
        d.rectangle((x * k, y * k, x * k + k - 1, y * k + k - 1), fill=rgb8(c))
    for y in range(64):
        for x in range(64):
            if y >= n or x >= n or not g[y][x]:
                cell(x, y, 0x49)
    start, byte = (31, 31), (55, 9)
    for x, y in (start, byte):
        g[y][x] = 1
    def way(a, b):
        prev = {a: None}
        q = deque([a])
        while q:
            c = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                m = (c[0] + dx, c[1] + dy)
                if 0 <= m[0] < n and 0 <= m[1] < n and g[m[1]][m[0]] and m not in prev:
                    prev[m] = c
                    q.append(m)
        out, c = [], b
        while c is not None:
            out.append(c)
            c = prev[c]
        return out[::-1]
    detour = (9, 49)
    route = way(start, detour) + way(detour, byte)[1:] + way(byte, start)[1:]
    for x, y in route:
        cell(x, y, 0x1F)
    cell(*start, 0x1C)
    cell(*byte, 0xF4)
    for i, c in ((len(route) // 5, 0xFC), (len(route) // 2, 0xE7), (len(route) * 4 // 5, 0xFC)):
        cell(*route[i], c)
    return img

def fight_strip():
    out = Image.new("RGBA", (16 * 3 + 16, 16), (0, 0, 0, 0))
    paste(out, SPR["hero"], 0, 0)
    paste(out, SPR["fight"], 24, 0)
    paste(out, SPR["bug"], 48, 0)
    return out

# ---------- the text ----------
CSS = """
@page { size: A4; margin: 0; }
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; }
body { font-family: 'Segoe UI', system-ui, sans-serif; color: #1b1d26; font-size: 10.5pt; line-height: 1.5;
  -webkit-print-color-adjust: exact; print-color-adjust: exact; }
.page { width: 210mm; height: 297mm; padding: 16mm 17mm 14mm; position: relative; overflow: hidden; page-break-after: always; }
.page:last-child { page-break-after: auto; }
h1, h2, h3, .num, .chip, .kicker { font-family: 'Bahnschrift', 'Segoe UI', sans-serif; }
h2 { font-size: 26pt; font-weight: 700; margin: 0 0 2mm; letter-spacing: -0.3pt; }
h3 { font-size: 13pt; margin: 6mm 0 1.5mm; }
p { margin: 0 0 2.5mm; }
.kicker { text-transform: uppercase; letter-spacing: 2.5pt; font-size: 8.5pt; color: var(--acc, #6c4cf5); font-weight: 600; }
.lead { font-size: 12pt; color: #4a4f60; margin-bottom: 6mm; }
.px { image-rendering: pixelated; display: block; }
.shot { border-radius: 4mm; overflow: hidden; display: inline-block; box-shadow: 0 3mm 8mm rgba(20,22,40,.18); line-height: 0; }
.cap { font-size: 8.5pt; color: #6b7080; margin-top: 2mm; }
.grid2 { display: grid; grid-template-columns: 1fr 1fr; gap: 6mm; }
.grid3 { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 4mm; }
.card { background: #f4f5f9; border-radius: 4mm; padding: 4.5mm 5mm; }
.card h3 { margin-top: 0; }
.item { display: grid; grid-template-columns: 18mm 1fr; gap: 4mm; align-items: start; background: #f4f5f9; border-radius: 4mm; padding: 3mm 4mm; }
.item p { margin: 0; }
.tile { width: 18mm; height: 18mm; border-radius: 3.5mm; background: #15171f; display: flex; align-items: center; justify-content: center; }
.item h3 { margin: 0 0 1mm; }
.item .role { font-size: 8.5pt; color: #6b7080; margin-bottom: 1.5mm; }
.stats { display: flex; gap: 3mm; margin-top: 2mm; flex-wrap: wrap; }
.stat { background: #fff; border-radius: 3mm; padding: 2mm 3mm; min-width: 26mm; }
.card .stat { background: #fff; }
.num { font-size: 17pt; font-weight: 700; line-height: 1.1; color: var(--acc, #6c4cf5); }
.stat small { display: block; font-size: 7.5pt; color: #6b7080; line-height: 1.3; }
ul, ol { margin: 0 0 2.5mm; padding-left: 5mm; }
li { margin-bottom: 1.2mm; }
table { width: 100%; border-collapse: separate; border-spacing: 0; font-size: 10pt; }
th, td { padding: 2.2mm 3mm; text-align: left; }
th { font-family: 'Bahnschrift', sans-serif; font-weight: 600; }
thead th { background: #15171f; color: #fff; }
thead th:first-child { border-top-left-radius: 3mm; }
thead th:last-child { border-top-right-radius: 3mm; }
tbody tr:nth-child(odd) td { background: #f4f5f9; }
td.c, th.c { text-align: center; }
.flow { display: flex; align-items: stretch; gap: 0; margin: 4mm 0 2mm; }
.state { flex: 1; border-radius: 4mm; padding: 3.5mm 4mm; color: #fff; }
.state b { font-family: 'Bahnschrift', sans-serif; font-size: 11.5pt; display: block; margin-bottom: 1mm; }
.state span { font-size: 8.8pt; line-height: 1.4; display: block; opacity: .92; }
.arrow { width: 7mm; display: flex; align-items: center; justify-content: center; color: #9aa0b0; font-size: 14pt; }
.tip { border-left: 1.2mm solid var(--acc, #6c4cf5); background: #f4f5f9; border-radius: 0 3mm 3mm 0; padding: 3mm 4mm; margin: 3mm 0; font-size: 10pt; }
.foot { position: absolute; bottom: 9mm; left: 17mm; right: 17mm; display: flex; justify-content: space-between; font-size: 8pt; color: #9aa0b0; }
.bar { height: 1.6mm; width: 22mm; border-radius: 1mm; background: var(--acc, #6c4cf5); margin-bottom: 5mm; }
"""

def foot(n):
    return f'<div class="foot"><span>BYTE BACK &middot; Player\'s guide</span><span>{n}</span></div>'

def stat(num, label):
    return f'<div class="stat"><div class="num">{num}</div><small>{label}</small></div>'

def item(img, k, name, role, text, stats=""):
    return (f'<div class="item"><div class="tile">{tag(img, k)}</div><div><h3>{name}</h3>'
            f'<div class="role">{role}</div>{text}{stats}</div></div>')

def pages():
    P = []
    # 1 cover
    title = png("title.png")
    P.append(f"""
<div class="page" style="padding:0;background:linear-gradient(160deg,#f6f3ff 0%,#ffffff 45%,#eefaf4 100%)">
  <div style="position:absolute;top:-40mm;right:-50mm;width:150mm;height:150mm;border-radius:50%;background:radial-gradient(circle,#6c4cf533,#6c4cf500 70%)"></div>
  <div style="position:absolute;bottom:-50mm;left:-40mm;width:160mm;height:160mm;border-radius:50%;background:radial-gradient(circle,#18b87a2e,#18b87a00 70%)"></div>
  <div style="position:relative;padding:24mm 20mm 0">
    <div class="kicker">ZX Spectrum Next &middot; Player's guide</div>
    <h1 style="font-size:58pt;margin:3mm 0 0;letter-spacing:-1.5pt;line-height:1">BYTE BACK</h1>
    <p style="font-size:14pt;color:#4a4f60;max-width:140mm;margin-top:4mm">The program failed to load: one byte got lost in the circuit board.
    You are a single bit. Find the byte and carry it home.</p>
  </div>
  <div style="position:relative;text-align:center;margin-top:12mm">
    <div class="shot" style="border-radius:6mm;box-shadow:0 8mm 22mm rgba(40,30,90,.28)">{tag(title, 2)}</div>
  </div>
  <div style="position:absolute;bottom:22mm;left:20mm;right:20mm;display:flex;gap:6mm;align-items:center">
    {''.join(f'<div class="tile" style="width:18mm;height:18mm">{tag(SPR[n], 3)}</div>' for n in ("hero", "byte", "bug", "iron", "battery", "lamp", "capacitor"))}
    <div style="margin-left:auto;text-align:right;font-size:9pt;color:#6b7080">Inspired by <b>Maziacs</b><br>by Don Priestley, 1983</div>
  </div>
</div>""")

    # 2 goal & controls
    P.append(f"""
<div class="page">
  <div class="kicker">The game</div><div class="bar"></div>
  <h2>Bring the byte back</h2>
  <p class="lead">The maze is a circuit board: chips are the walls, tracks are the floor. Somewhere far away lies the lost byte.
  Find it, pick it up and carry it back to the green port in the room where you started.</p>
  <div style="display:grid;grid-template-columns:65mm 50.5mm 50.5mm;gap:5mm">
    <div>
      <div class="shot">{tag(field_scene(), 3, w=65)}</div>
      <div class="cap">The window always keeps you in the middle. Items sit inside the walls; bugs walk the tracks.</div>
    </div>
    <div>
      <div class="shot">{tag(byte_scene(), 3, w=50.5)}</div>
      <div class="cap"><b>1. Take it.</b> The lost byte: a chip in the middle of a 3&times;3 room. Push towards it.</div>
    </div>
    <div>
      <div class="shot">{tag(start_scene(), 3, w=50.5)}</div>
      <div class="cap"><b>2. Bring it home.</b> Step onto the green port in the start room with the byte &mdash; and you win.</div>
    </div>
  </div>
  <h3>How you win and how you lose</h3>
  <div class="grid3">
    <div class="card" style="--acc:#18b87a"><div class="num">WIN</div><p style="margin:1mm 0 0">Stand on the green port holding the byte.<br><i>THE BYTE IS BACK</i></p></div>
    <div class="card" style="--acc:#ff5a47"><div class="num">LOSE</div><p style="margin:1mm 0 0">A bug wins a fight.<br><i>A BUG GOT YOU</i></p></div>
    <div class="card" style="--acc:#ffb020"><div class="num">LOSE</div><p style="margin:1mm 0 0">Your battery runs flat.<br><i>BATTERY IS DEAD</i></p></div>
  </div>
  <h3>Controls</h3>
  <table>
    <thead><tr><th>Action</th><th>Keyboard</th><th>Joystick 1 (Kempston or Mega Drive)</th></tr></thead>
    <tbody>
      <tr><td>Walk</td><td>W A S D</td><td>Directions</td></tr>
      <tr><td>Take an item</td><td>Push towards it</td><td>Push towards it</td></tr>
      <tr><td>Look at the map</td><td>Hold Space</td><td>Hold Fire</td></tr>
      <tr><td>Difficulty or level code (title)</td><td>W / S</td><td>Up / Down</td></tr>
      <tr><td>Choose difficulty (title)</td><td>A / D</td><td>Left / Right</td></tr>
      <tr><td>Start the game</td><td>Space</td><td>Fire</td></tr>
    </tbody>
  </table>

  {foot(2)}
</div>""")

    # 3 items
    P.append(f"""
<div class="page" style="--acc:#2f6bff">
  <div class="kicker">Who is who</div><div class="bar"></div>
  <h2>Things on the board</h2>
  <p class="lead">Push towards a thing to use it: you stay in your cell. Hold a key while walking, and you use a thing in every new cell, but only one per push.</p>
  <div style="display:grid;gap:2.6mm">
    {item(SPR["hero"], 3, "Bit", "That's you", f"<p>Moves {N['hero_cps']} cells a second &mdash; {N['faster']}&times; as fast as a bug. "
      f"Stand idle for {N['sit']} s and the bit sits down to sleep: a bug that finds you sleeping wins at once.</p>")}
    {item(SPR["byte"], 3, "Lost byte", "The goal", "<p>Lies in the middle of its own 3&times;3 room, far from the start. "
      "Carry it to the green port. You can hold only one thing, so the byte and a soldering iron swap places when you push one while holding the other.</p>")}
    {item(SPR["iron"], 3, "Soldering iron", "Your weapon", f"<p>Wins one fight for sure, then it is used up. There is one iron for every bug on the board.</p>",
      '<div class="stats">' + stat(f"{N['f_sword']} s", "fight") + stat(f"{N['c_sword']}", "moves of energy") + stat("100%", "win") + "</div>")}
    {item(SPR["battery"], 3, "Battery", "Energy", f"<p>Recharges you by {N['battery']} moves (up to full). If you are already full, the battery stays in the wall for later.</p>")}
    {item(SPR["lamp"], 3, "Lamp", "Shows the way", f"<p>Lights the way in yellow: to the byte, or &mdash; once you carry it &mdash; to the port. "
      f"The lamp is gone after one use. The light grows from you at {N['path_cps']} cells a second and stays for {N['path']} s.</p>")}
    {item(SPR["capacitor"], 3, "Capacitor", "Stops the bugs", f"<p>Push it: every bug in the maze freezes and turns blue for {E['CAP_FREEZE'] // 50} s. Walk right through them, no fight. "
      f"They blink just before they wake up. It is never used up: grey means empty, ready again {E['CAP_CHARGE'] // 50} s after the push. More on page 7.</p>")}
  </div>
  {foot(3)}
</div>""")

    # 4 the bit
    P.append(f"""
<div class="page" style="--acc:#ffb020">
  <div class="kicker">The bit</div><div class="bar"></div>
  <h2>Energy, sleep and the map</h2>
  <p class="lead">Every step costs energy. Fights cost more. Plan your way between batteries.</p>
  <div class="shot" style="background:#000;padding:4mm 5mm">{tag(hud(), 3, w=166)}</div>
  <div class="cap">Top of the screen: the frame shows what you carry, the bar shows your energy.</div>
  <div class="stats" style="margin-top:5mm">
    {stat(N['full'], "moves on a full bar")}{stat(f"+{N['battery']}", "moves from a battery")}
    {stat(N['c_sword'], "moves: fight with an iron")}{stat(N['c_hands'], "moves: fight bare-handed")}
  </div>
  <div class="tip">If a fight needs as much energy as you have left, or more, you lose it no matter what.
  When fewer than {N['low']} moves are left, the bar blinks and ticks.</div>
  <div class="grid2" style="margin-top:5mm">
    <div class="card">
      <h3>Don't fall asleep</h3>
      <div style="display:flex;gap:3mm;margin-bottom:2mm"><div class="tile" style="width:16mm;height:16mm">{tag(SPR["sit"], 3)}</div></div>
      <p>Stand still for {N['sit']} s and the bit sits down. Looking at the map counts as standing still too.
      A bug that reaches a sleeping bit wins in {N['f_sit']} s, no fight at all. Any direction key wakes you up.</p>
    </div>
    <div class="card">
      <h3>The map</h3>
      <p>Hold Fire while standing to see {N['view_w']}&times;{N['view_h']} cells around you. Hold it while walking and it opens at the end of the step.</p>
      <p>The bit stands still, but the bugs keep walking. If one reaches you, the map closes and the fight begins.</p>
    </div>
  </div>
  <h3>The lamp's light</h3>
  <div style="display:grid;grid-template-columns:auto 1fr;gap:5mm;align-items:start">
  <div><div class="shot">{tag(path_scene(), 3, w=95)}</div>
  <div class="cap">The map with a lit way: from the bit to the byte.</div></div>
  <ul style="margin-top:0">
    <li>The light shows the shortest way from where you stand, at most {N['path_max']} cells long.</li>
    <li>If the byte has been moved, the light leads to its new place.</li>
    <li>Ask another lamp while a way is lit: the old way fades and the new one grows.</li>
  </ul></div>
  {foot(4)}
</div>""")

    # 5 bugs
    P.append(f"""
<div class="page" style="--acc:#ff5a47">
  <div class="kicker">Know your enemy</div><div class="bar"></div>
  <h2>How bugs think</h2>
  <p class="lead">Bugs are not clever. They smell you through walls, walk straight at you, and give up when a wall stops them.</p>
  <div class="flow">
    <div class="state" style="background:#5b6070"><b>Wander</b><span>Walks on, turns at random, goes back only from a dead end.</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#ff5a47"><b>Hunt</b><span>You are within {N['see']} cells on both axes. {N['chase']}% of its steps go straight at you. A hunting bug turns red.</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#c43a2c"><b>Give up</b><span>Got nowhere for {N['wait']} s: it loses you.</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#8a8fa0"><b>Ignore</b><span>Wanders for {N['bored']} s and does not notice you at all.</span></div>
  </div>
  <div class="cap">After ignoring you it is back to wandering &mdash; and if you are still close, it hunts again at once.</div>
  <div style="display:grid;grid-template-columns:auto 1fr;gap:5mm;align-items:end;margin-top:3mm">
    <div class="shot">{tag(sense_scene(), 3, w=84)}</div>
    <div>
      <div style="display:flex;gap:3mm;margin-bottom:2mm">
        <div style="text-align:center"><div class="tile" style="width:15mm;height:15mm">{tag(SPR['bug'], 2)}</div><div class="cap" style="margin:1mm 0 0">calm</div></div>
        <div style="text-align:center"><div class="tile" style="width:15mm;height:15mm">{tag(SPR['bug_hunt'], 2)}</div><div class="cap" style="margin:1mm 0 0">hunting</div></div>
        <div style="text-align:center"><div class="tile" style="width:15mm;height:15mm">{tag(SPR['bug_frozen'], 2)}</div><div class="cap" style="margin:1mm 0 0">frozen</div></div>
      </div>
      <p style="font-size:9pt;margin:0 0 3mm"><b>Watch the colour.</b> A bug turns red the moment it smells you and stays red while it hunts.
      When it gives up or ignores you, its own colour comes back: you see at once which bugs are after you.
      <b>Blue with sparks</b> is frozen by a capacitor: walk right through it. Blinking? It is about to wake up.</p>
      <div class="cap">The red square: {N['zone']}&times;{N['zone']} cells a bug can smell. The bit is inside &mdash; walls do not help. The other bug is too far away.</div>
    </div>
  </div>
  <h3>The details</h3>
  <ul>
    <li><b>Smell.</b> A bug notices you when you are no more than {N['see']} cells away across and {N['see']} cells away up or down. Walls don't block it.</li>
    <li><b>Hunting.</b> It steps along the longer distance first, then the shorter one. If both are blocked, or in {100 - N['chase']}% of steps anyway, it takes a random way.</li>
    <li><b>Giving up.</b> While hunting, a bug that stays within {N['span']} cells of one spot for {N['wait']} s ({wait_steps} of its steps) loses you. Getting further away starts the count again; so does you leaving its square.</li>
    <li><b>Ignoring.</b> For the next {N['bored']} s ({bored_steps} steps) it wanders and does not smell you, even right next to you.</li>
    <li><b>Speed.</b> A bug walks {N['mob_cps']} cells a second, you walk {N['hero_cps']}. You can always outrun it.</li>
    <li><b>Frozen.</b> A capacitor stops every bug for {N['freeze']} s. A frozen bug does not walk, smell or fight. Then it goes on with what it was doing.</li>
    <li><b>Crowds.</b> Two bugs never share a cell, so they block each other in narrow tracks. Bugs can enter the start room.</li>
    <li><b>At the start</b> no bug stands closer than {N['free']} moves to you, and bugs stand at least {N['apart']} cells apart.</li>
  </ul>
  <div class="tip">Lead a hunting bug to the other side of a wall. Stuck behind it for {N['wait']} s, it gives up and leaves you alone for {N['bored']} s.</div>
  {foot(5)}
</div>""")

    # 6 fights
    P.append(f"""
<div class="page" style="--acc:#ff5a47">
  <div class="kicker">Close contact</div><div class="bar"></div>
  <h2>Fights</h2>
  <p class="lead">When a bug touches you, a fight starts &mdash; unless the bug is frozen. The result is decided in the first moment; the rest is a show.
  While a fight goes on, every other bug stands still.</p>
  <div class="shot" style="background:#000;padding:3mm 10mm">{tag(fight_strip(), 5)}</div>
  <table style="margin-top:6mm;white-space:nowrap">
    <thead><tr><th>You are</th><th class="c">Fight lasts</th><th class="c">Energy</th><th class="c">You win</th><th>After</th></tr></thead>
    <tbody>
      <tr><td><b>Holding an iron</b></td><td class="c">{N['f_sword']} s</td><td class="c">{N['c_sword']} moves</td><td class="c">always</td><td>The iron is used up</td></tr>
      <tr><td><b>Bare-handed</b> (or holding the byte)</td><td class="c">{N['f_hands']} s</td><td class="c">{N['c_hands']} moves</td><td class="c">1 in {N['luck']}</td><td>Lost: game over</td></tr>
      <tr><td><b>Asleep</b></td><td class="c">{N['f_sit']} s</td><td class="c">&mdash;</td><td class="c">never</td><td>Game over</td></tr>
      <tr><td><b>Touching a frozen bug</b></td><td class="c">no fight</td><td class="c">&mdash;</td><td class="c">&mdash;</td><td>You walk through it</td></tr>
    </tbody>
  </table>
  <ul style="margin-top:5mm">
    <li>A won fight removes the bug for good. A frozen bug cannot be beaten: wait till it wakes up.</li>
    <li>Not enough energy for the fight &mdash; you lose it, even with an iron.</li>
    <li>Carrying the byte means your hands are not free for the iron: the byte and an iron swap places when you take one.</li>
  </ul>
  <div class="tip">Before you pick up the byte, look for an iron near its room. On the way back you will meet the bugs you ran from.</div>
  <h3 style="margin-top:5mm">Good to know</h3>
  <div class="grid2" style="gap:3.5mm">
    <div class="card"><h3>Walls for bugs</h3><p style="margin:0">Items are part of the walls: bugs walk past them and never take them.</p></div>
    <div class="card"><h3>Hold two keys</h3><p style="margin:0">Hold a turn while walking, and the bit turns at the first opening; otherwise it keeps going straight.</p></div>
    <div class="card"><h3>Swap, don't drop</h3><p style="margin:0">Push an iron while carrying the byte: you take the iron, the byte stays in that wall, and the lamps lead to it.</p></div>
    <div class="card"><h3>Save the batteries</h3><p style="margin:0">With a full bar a battery stays where it is. Come back when you need it.</p></div>
  </div>
  {foot(6)}
</div>""")

    # 7 capacitors
    caps = stat(" / ".join(str(n) for n in D["CAPS"]), "on EASY / NORMAL / HARD")
    def look(name, label):
        return (f'<div style="text-align:center"><div class="tile">{tag(SPR[name], 3)}</div>'
                f'<div class="cap" style="margin:1mm 0 0">{label}</div></div>')
    P.append(f"""
<div class="page" style="--acc:#8a3cf0">
  <div class="kicker">Stop the bugs</div><div class="bar"></div>
  <h2>Capacitors</h2>
  <p class="lead">Push a capacitor: a flash, a crack, and every bug in the whole maze freezes for {N['freeze']} s.
  Tracks are one cell wide, so this is how you get past a bug without a fight.</p>
  <div class="shot">{tag(freeze_scene(), 2, w=150)}</div>
  <div class="cap">The capacitor in the wall has just been used and is grey. The bit walks right through the frozen bugs.</div>
  <div class="flow">
    <div class="state" style="background:#8a3cf0"><b>Push</b><span>All bugs stop, near and far, hunting or not.</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#1f7fe0"><b>{N['calm']} s: blue</b><span>Walk through them. Nobody can hurt you, even asleep.</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#ff5a47"><b>{N['warn']} s: blinking</b><span>They are about to wake up. Get away from them!</span></div>
    <div class="arrow">&rarr;</div>
    <div class="state" style="background:#5b6070"><b>Awake</b><span>A bug that touches you now starts a normal fight.</span></div>
  </div>
  <div style="display:grid;grid-template-columns:auto 1fr;gap:6mm;align-items:center;margin-top:4mm">
    <div style="display:flex;gap:3mm">{look("capacitor", "ready")}{look("capacitor_empty", "empty")}{look("bug_frozen", "frozen bug")}</div>
    <div class="stats" style="margin:0">{stat(f"{N['run']}", "cells you walk while they stand")}{stat(f"{N['charge']} s", "from the push to ready again")}{caps}</div>
  </div>
  <h3>The details</h3>
  <ul>
    <li><b>It stays in the wall.</b> Use it as often as you like. While it is grey, pushing it does nothing.</li>
    <li><b>Each one charges by itself.</b> Reach another one in time and the {N['freeze']} s start again from the beginning; they do not add up.</li>
    <li><b>It is free.</b> It costs no energy and does not need your hands: push it with the byte or an iron, you keep what you carry.</li>
    <li><b>No fight, no win.</b> You cannot beat a frozen bug, and your iron is not used up.</li>
    <li><b>The clock does not wait.</b> The bugs wake up on time even while you look at the map, and you still fall asleep after {N['sit']} s.</li>
    <li><b>Find them on the map.</b> Hold Fire: capacitors are drawn there too. They stand far from each other.</li>
  </ul>
  <div class="tip">Do not push it too early. Let the bug come close, push, walk through it and run: you are faster.</div>
  {foot(7)}
</div>""")

    # 8 difficulty
    rows = [("Bugs (and irons)", "MOBS"), ("Batteries", "FOODS"), ("Lamps", "LAMPS"), ("Capacitors", "CAPS"), ("Extra openings in walls", "LOOPS")]
    trs = "".join(f"<tr><td>{n}</td>" + "".join(f'<td class="c">{v}</td>' for v in D[k]) + "</tr>" for n, k in rows)
    trs += "<tr><td>Byte at least this many moves away</td>" + "".join(f'<td class="c">{v * 2}</td>' for v in D["NODES"]) + "</tr>"
    trs += '<tr><td>Pointer to the goal</td><td class="c">yes</td><td class="c">&mdash;</td><td class="c">&mdash;</td></tr>'
    P.append(f"""
<div class="page" style="--acc:#6c4cf5">
  <div class="kicker">Three ways to play</div><div class="bar"></div>
  <h2>Difficulty</h2>
  <p class="lead">Pick it on the title screen with left and right. The game remembers your choice. The maze is new every game, unless you enter a level code:
  64&times;64 cells with no edges &mdash; walk off one side and you come back on the other.</p>
  <table>
    <thead><tr><th></th><th class="c">EASY</th><th class="c">NORMAL</th><th class="c">HARD</th></tr></thead>
    <tbody>{trs}</tbody>
  </table>
  <p class="cap">More openings mean more loops and more short cuts. Fewer mean longer dead ends.</p>
  <div class="grid2" style="margin-top:6mm;grid-template-columns:auto 1fr;align-items:center">
    <div class="shot">{tag(pointer_scene(), 2, w=95)}</div>
    <div>
      <h3 style="margin-top:0">The pointer on EASY</h3>
      <p>A small arrowhead glides along the screen border, on the side where the goal lies: the byte, or the port once you carry the byte.</p>
      <p>It hides when the goal is close enough to see (within {N['near_x']} cells across and {N['near_y']} up or down) and while the map is open.</p>
      <div class="tile" style="display:inline-flex;width:auto;padding:2mm 3mm;gap:2mm">{''.join(tag(png(f"sprites/pointer_{a}.png"), 2) for a in ("0", "22", "45", "67", "90"))}</div>
    </div>
  </div>
  <h3>Level code</h3>
  <p>Every maze has a code, like <b>E04217</b>: the difficulty letter and the number of the maze. The end screen shows it. Give it to a friend: on the title pick LEVEL CODE, press Fire,
  set it with the directions, then PLAY. Same maze, same items, same bugs at the start.</p>
  {foot(8)}
</div>""")

    # 9 score, credits
    def clock(s):
        return f"{s // 60}:{s % 60:02d}"
    medals = "".join(
        f'<div class="item"><div class="tile">{tag(MEDALS[n], 2)}</div><div><h3>{h}</h3><p>{t}</p></div></div>'
        for n, h, t in (
            ("iron", "No iron", "Do not beat a single bug with a soldering iron. You may carry one; bare hands and capacitors are fine."),
            ("lamp", "No lamps", "Do not push a single lamp. Find the way yourself."),
            ("battery", "No batteries", "Do not take a single battery. Save your energy: the first charge is all you have. EASY and NORMAL only."),
            ("time", "Quick", "Be faster than the time of the difficulty. The clock runs while you look at the map, too.")))
    medal_rows = "".join(
        f"<tr><td><b>{h}</b></td>" + "".join(f'<td class="c">{c}</td>' for c in cs) + "</tr>"
        for h, cs in (("Quick: faster than", [clock(E[f"MEDAL_{n}_TIME"]) for n in DIFFS]),))
    look = "".join(
        f'<div style="text-align:center"><div class="tile">{tag(m, 2)}</div><div class="cap" style="margin:1mm 0 0">{t}</div></div>'
        for m, t in ((MEDAL_DARK, "not yet"), (MEDALS["time"], "yours")))
    P.append(f"""
<div class="page" style="--acc:#18b87a">
  <div class="kicker">Hall of fame</div><div class="bar"></div>
  <h2>Score and medals</h2>
  <p class="lead">Each difficulty keeps its own record. The title screen shows it on the left; the file <b>byteback.sav</b> next to the game keeps it between sessions.</p>
  <div class="grid3">
    <div class="card"><h3>WON / LOST</h3><p>Games won and lost, and RATE &mdash; the share of wins.</p></div>
    <div class="card"><h3>BEST</h3><p>Your fastest win, in minutes and seconds. It shows <b>-:--</b> until you win once.</p></div>
    <div class="card"><h3>STREAK</h3><p>Your longest run of wins in a row. A loss starts the run from zero.</p></div>
  </div>
  <h3>Four medals on EASY and NORMAL, three on HARD</h3>
  <div class="grid2" style="gap:3mm">{medals}</div>
  <table style="margin-top:4mm">
    <thead><tr><th></th><th class="c">EASY</th><th class="c">NORMAL</th><th class="c">HARD</th></tr></thead>
    <tbody>{medal_rows}</tbody>
  </table>
  <div style="display:grid;grid-template-columns:auto 1fr;gap:6mm;align-items:center;margin-top:4mm">
    <div style="display:flex;gap:3mm">{look}</div>
    <ul style="margin:0">
      <li>Only a win brings medals, and one win can bring several.</li>
      <li>They stand on the right of the title screen. A dark one is still to be won.</li>
      <li>Once won, a medal is yours for good: a loss does not take it away.</li>
      <li>REPLAY and level codes count too.</li>
    </ul>
  </div>
  <div class="tip">Go for one medal at a time. Lost a good try? REPLAY the same maze: now you know where the byte lies.</div>
  {foot(9)}
</div>""")

    # 10 after the game
    P.append(f"""
<div class="page" style="--acc:#18b87a">
  <div class="kicker">What now?</div><div class="bar"></div>
  <h2>After the game</h2>
  <p>The end screen shows your time, your moves and the bugs you beat, in a win and in a loss. A new best time flashes <b>NEW BEST</b>, and a new medal is shown at the top.
  Then choose: <b>REPLAY</b> &mdash; the same maze again, <b>MAP</b> &mdash; your route, <b>MENU</b> &mdash; the title.</p>
  <div style="display:grid;grid-template-columns:auto 1fr;gap:6mm;align-items:center;margin-top:3mm">
    <div class="shot">{tag(route_scene(), 2, w=50)}</div>
    <div><p>MAP is the map of your game: the whole maze, and your route growing step by step, just as you walked it.
    The map says it too: <b>&lt;WALK&gt;</b> &mdash; hold left or right to walk the route back and forth yourself.
    Fire shows all of it at once; Fire at the end goes back to the buttons.</p>
    <div style="background:#15171f;border-radius:3mm;padding:2.5mm 3.5mm;margin-top:2mm;display:grid;grid-template-columns:auto 1fr auto 1fr;column-gap:3mm;row-gap:1mm;font-size:8.3pt">
      <b style="color:#1c9c3c;font-family:Consolas,monospace;letter-spacing:.5px">START</b><span style="color:#d8dbe4">where you started, the port</span>
      <b style="color:#f4a000;font-family:Consolas,monospace;letter-spacing:.5px">BYTE</b><span style="color:#d8dbe4">where the byte lay at the start</span>
      <b style="color:#00b4ff;font-family:Consolas,monospace;letter-spacing:.5px">PATH</b><span style="color:#d8dbe4">your route</span>
      <b style="color:#ffe000;font-family:Consolas,monospace;letter-spacing:.5px">FIGHT</b><span style="color:#d8dbe4">a bug beaten with the iron</span>
      <b style="color:#ff60ff;font-family:Consolas,monospace;letter-spacing:.5px">HANDS</b><span style="color:#d8dbe4">a bug beaten bare-handed</span>
      <b style="color:#9a48cc;font-family:Consolas,monospace;letter-spacing:.5px">IRON</b><span style="color:#d8dbe4">a soldering iron you took</span>
      <b style="color:#90e000;font-family:Consolas,monospace;letter-spacing:.5px">BATT</b><span style="color:#d8dbe4">a battery you ate</span>
      <b style="color:#ffffff;font-family:Consolas,monospace;letter-spacing:.5px">LAMP</b><span style="color:#d8dbe4">a lamp you asked the way</span>
      <b style="color:#4a6dff;font-family:Consolas,monospace;letter-spacing:.5px">CAP</b><span style="color:#d8dbe4">a capacitor you used</span>
      <b style="color:#ff2020;font-family:Consolas,monospace;letter-spacing:.5px">LOST</b><span style="color:#d8dbe4">where the game was lost</span>
    </div></div>
  </div>
  <div style="margin-top:4mm" class="card">
    <h3>Credits</h3>
    <p><b>Created by</b> Mr.Claude, carefully guided by Serdjuk.</p>
    <p><b>Inspired by</b> <i>Maziacs</i> by Don Priestley (1940&ndash;2024), published by DK'Tronics in 1983. This game is our tribute to him.</p>
    <p style="margin:0"><b>Title music:</b> <i>Carry the Byte</i>.</p>
  </div>
  {foot(10)}
</div>""")
    return P

def readme_pics():
    """the same pictures for README.md: docs/img"""
    d = os.path.join(ROOT, "docs", "img")
    os.makedirs(d, exist_ok=True)
    row = Image.new("RGBA", (4 * 32 + 5 * 8, 32 + 16), (0, 0, 0, 255))
    for i, m in enumerate(MEDALS.values()):
        paste(row, m, 8 + i * 40, 8)
    for name, img, k in (("title", png("title.png"), 2), ("maze", field_scene(), 2), ("byte", byte_scene(), 2),
                         ("port", start_scene(), 2), ("frozen", freeze_scene(), 2), ("lamp", path_scene(), 3),
                         ("route", route_scene(), 2), ("medals", row, 3)):
        big(img, k).convert("RGB").save(os.path.join(d, name + ".png"), optimize=True)

def main():
    readme_pics()
    outs = [OUT]
    if "--out" in sys.argv:
        outs.append(os.path.abspath(sys.argv[sys.argv.index("--out") + 1]))
    html = f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>BYTE BACK</title><style>{CSS}</style></head><body>{"".join(pages())}</body></html>'
    browser = next((b for b in BROWSERS if os.path.exists(b)), None)
    if not browser:
        sys.exit("No Chrome or Edge found")
    with tempfile.TemporaryDirectory() as tmp:
        src = os.path.join(tmp, "booklet.html")
        open(src, "w", encoding="utf-8").write(html)
        if "--html" in sys.argv:
            open(os.path.join(HERE, "booklet.html"), "w", encoding="utf-8").write(html)
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                        f"--user-data-dir={os.path.join(tmp, 'profile')}",
                        f"--print-to-pdf={OUT}", "file:///" + src.replace("\\", "/")],
                       check=True, capture_output=True, timeout=120)
    for out in outs[1:]:
        os.makedirs(os.path.dirname(out), exist_ok=True)
        shutil.copyfile(OUT, out)
    print("Done:", ", ".join(outs))

if __name__ == "__main__":
    main()
