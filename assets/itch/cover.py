"""Рисует обложку для itch.io, 630x500: assets/itch/cover.png. Нужны Python, Pillow и Chrome или Edge."""
import os, random, subprocess, tempfile
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
BROWSERS = [r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"]
W, H = 630, 500
F, HOR, CAM = 330, 205, 1.75        # perspective: focus, horizon, height of the camera
rnd = random.Random(5)

def pr(x, y, z):
    return W / 2 + F * x / z, HOR + F * (CAM - y) / z

def poly(pts, fill, extra=""):
    return f'<polygon points="{" ".join(f"{a:.1f},{b:.1f}" for a, b in pts)}" fill="{fill}" {extra}/>'

def mix(a, b, t):
    return "#%02x%02x%02x" % tuple(round(p + (q - p) * t) for p, q in zip(a, b))

FOG = (24, 10, 52)

def block(x, z):
    """a chip of the wall: a box with glowing edges and pins"""
    w, h = .45, .62
    t = min(1, max(0, (z - 2) / 8))
    top, side, front = mix((20, 92, 120), FOG, t), mix((8, 40, 66), FOG, t), mix((12, 58, 84), FOG, t)
    edge = mix((70, 240, 255), (90, 50, 160), t)
    z0, z1 = z - w, z + w
    if z0 < .75:
        return ""
    o = f'stroke="{edge}" stroke-width="{max(.6, 3.4 / z):.2f}" stroke-linejoin="round"'
    s = ""
    inner = x - w if x > 0 else x + w
    if x:
        s += poly([pr(inner, 0, z0), pr(inner, h, z0), pr(inner, h, z1), pr(inner, 0, z1)], side, o)
    s += poly([pr(x - w, 0, z0), pr(x + w, 0, z0), pr(x + w, h, z0), pr(x - w, h, z0)], front, o)
    for i in range(4):
        px = x - w + .15 + i * .2
        s += poly([pr(px, 0, z0), pr(px + .08, 0, z0), pr(px + .08, .2, z0), pr(px, .2, z0)], edge, 'opacity=".8"')
    s += poly([pr(x - w, h, z0), pr(x + w, h, z0), pr(x + w, h, z1), pr(x - w, h, z1)], top, o)
    q = .3
    s += poly([pr(x - q, h, z - q), pr(x + q, h, z - q), pr(x + q, h, z + q), pr(x - q, h, z + q)], "none",
              f'stroke="{edge}" stroke-width="{1.4 / z:.2f}" opacity=".6"')
    return s

def walls(z_from, z_to):
    gaps = {(-1, 4), (1, 3), (1, 6), (-1, 7), (2, 3), (-2, 4), (3, 5), (-3, 3), (2, 6), (-2, 7)}
    s = ""
    for z in range(z_from, z_to - 1, -1):
        for x in sorted(range(-9, 10), key=lambda v: -abs(v)):
            if x and (x, z) not in gaps and (abs(x) == 1 or rnd.random() < .72):
                s += block(x, z)
    return s

def floor():
    s = ""
    for x in range(-9, 10):
        a, b = pr(x, 0, .9), pr(x, 0, 14)
        s += f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#2a6cff" stroke-width="1.6" opacity=".45"/>'
    for z in range(1, 14):
        a, b = pr(-10, 0, z + .5), pr(10, 0, z + .5)
        s += f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#2a6cff" stroke-width="{2.4 / z:.2f}" opacity=".45"/>'
    return s

def leg(pts, w):
    d = "M" + " L".join(f"{x},{y}" for x, y in pts)
    r = "".join(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{k}" stroke-linecap="round" stroke-linejoin="round"/>'
                for c, k in (("#1a0426", w + 5), ("url(#leg)", w), ("#ff9bff", w * .22)))
    return r

def both(pts, w):
    return leg(pts, w) + leg([(W - x, y) for x, y in pts], w)

BUG = f"""
<ellipse cx="315" cy="250" rx="215" ry="130" fill="url(#aura)"/>
{both([(255, 250), (165, 178), (92, 262)], 13)}{both([(250, 275), (142, 232), (64, 330)], 14)}{both([(262, 225), (200, 140), (128, 178)], 11)}
{both([(288, 185), (262, 146), (228, 142)], 5)}
<circle cx="228" cy="142" r="7" fill="#ff6bff"/><circle cx="402" cy="142" r="7" fill="#ff6bff"/>
<ellipse cx="315" cy="272" rx="92" ry="78" fill="url(#shell)" stroke="#1a0426" stroke-width="4"/>
<g fill="#3d0660" opacity=".85"><circle cx="252" cy="262" r="13"/><circle cx="378" cy="262" r="13"/><circle cx="262" cy="300" r="10"/><circle cx="368" cy="300" r="10"/></g>
<path d="M240,240 Q262,205 300,202" stroke="#ffd0ff" stroke-width="7" stroke-linecap="round" fill="none" opacity=".55"/>
<ellipse cx="315" cy="217" rx="67" ry="47" fill="url(#head)" stroke="#1a0426" stroke-width="4"/>
<path d="M268,203 Q282,178 312,175" stroke="#ffe0ff" stroke-width="5" stroke-linecap="round" fill="none" opacity=".6"/>
<g filter="url(#glow)"><path d="M264,203 L307,220 Q296,237 278,230 Q266,222 264,203Z" fill="#e80f0f" stroke="#3a0010" stroke-width="2.5"/><path d="M366,203 L323,220 Q334,237 352,230 Q364,222 366,203Z" fill="#e80f0f" stroke="#3a0010" stroke-width="2.5"/></g>
<circle cx="287" cy="221" r="4.5" fill="#fff3a0"/><circle cx="343" cy="221" r="4.5" fill="#fff3a0"/>
<path d="M282,243 Q315,262 348,243 Q336,258 315,259 Q294,258 282,243Z" fill="#16021f"/>
<path d="M291,247 l9,3 l-3,13z M339,247 l-9,3 l3,13z" fill="#fff"/>
"""

def chip():
    s = '<g filter="url(#glowg)"><rect x="-42" y="-27" width="84" height="54" rx="6" fill="#0b2a12" stroke="url(#gold)" stroke-width="7"/></g>'
    for i in range(5):
        for y in (-40, 30):
            s += f'<rect x="{-34 + i * 15}" y="{y}" width="7" height="10" rx="1.5" fill="#dfe6ee"/>'
    for i in range(4):
        for j in range(2):
            on = (i, j) not in ((1, 0), (2, 1))
            s += f'<rect x="{-30 + i * 16}" y="{-16 + j * 18}" width="12" height="14" rx="2" fill="{"#5dff5a" if on else "#16702a"}"/>'
    return s

HERO = f"""
<ellipse cx="315" cy="478" rx="92" ry="13" fill="#000" opacity=".55"/>
<g stroke="#0a1020" stroke-width="4">
<rect x="275" y="446" width="33" height="27" rx="11" fill="#8fe9ff"/><rect x="322" y="446" width="33" height="27" rx="11" fill="#8fe9ff"/>
<rect x="272" y="395" width="86" height="64" rx="22" fill="url(#white)"/>
<rect x="303" y="296" width="24" height="26" rx="7" fill="#ff9a1f"/>
<rect x="252" y="312" width="126" height="94" rx="34" fill="url(#white)"/></g>
<rect x="268" y="327" width="94" height="62" rx="24" fill="#0c1428"/>
<g filter="url(#glowc)" fill="#8ff6ff"><rect x="287" y="340" width="13" height="23" rx="6.5"/><rect x="330" y="340" width="13" height="23" rx="6.5"/></g>
<path d="M300,372 Q315,383 330,372" stroke="#8ff6ff" stroke-width="5" stroke-linecap="round" fill="none"/>
<path d="M272,322 Q288,315 305,316" stroke="#fff" stroke-width="5" stroke-linecap="round" fill="none"/>
<g transform="translate(315 430) rotate(-5)">{chip()}</g>
<g fill="url(#white)" stroke="#0a1020" stroke-width="4"><circle cx="269" cy="436" r="14"/><circle cx="361" cy="428" r="14"/></g>
"""

def title(text, y, size):
    f = f'font-family="Arial Black, Segoe UI Black, Impact" font-weight="900" font-size="{size}" text-anchor="middle" letter-spacing="-2"'
    s = f'<text x="315" y="{y}" {f} fill="#ff7a00" filter="url(#tglow)" opacity=".75">{text}</text>'
    for i in range(9, 0, -1):
        s += f'<text x="315" y="{y + i}" {f} fill="{mix((122, 20, 60), (60, 6, 50), i / 9)}" stroke="#16021f" stroke-width="{7 if i == 9 else 1}">{text}</text>'
    s += f'<text x="315" y="{y}" {f} fill="none" stroke="#16021f" stroke-width="9" stroke-linejoin="round">{text}</text>'
    return s + f'<text x="315" y="{y}" {f} fill="url(#fire)">{text}</text>'

def sparks():
    s = ""
    for _ in range(70):
        x, y, r = rnd.uniform(0, W), rnd.uniform(110, 480), rnd.uniform(.6, 2.1)
        s += f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="{rnd.choice(("#7ff5ff", "#ff8bff", "#ffe27a"))}" opacity="{rnd.uniform(.25, .9):.2f}"/>'
    return s

def glow(name, color, r):
    return (f'<filter id="{name}" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur in="SourceAlpha" stdDeviation="{r}" result="b"/>'
            f'<feFlood flood-color="{color}"/><feComposite in2="b" operator="in" result="c"/><feMerge><feMergeNode in="c"/><feMergeNode in="c"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')

def lin(name, *stops):
    return f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1">' + "".join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops) + "</linearGradient>"

def rad(name, *stops, at="cx='50%' cy='50%'"):
    return f'<radialGradient id="{name}" {at}>' + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</radialGradient>"

SVG = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>
{lin("sky", (0, "#0a0420"), (.42, "#4a1180"), (.5, "#1b0b3c"), (1, "#050818"))}
{lin("fire", (0, "#ffffff"), (.35, "#fff07a"), (.62, "#ffc21a"), (1, "#ff5a1a"))}
{lin("gold", (0, "#fff07a"), (1, "#ff9a1f"))}{lin("white", (0, "#ffffff"), (.6, "#eaf6ff"), (1, "#86c9e8"))}{lin("leg", (0, "#f03cf0"), (1, "#7a12a8"))}
{rad("shell", (0, "#ff7dff", 1), (.5, "#d420d8", 1), (1, "#5c0a86", 1), at="cx='40%' cy='25%' r='80%'")}
{rad("head", (0, "#ff9bff", 1), (.55, "#dd2be0", 1), (1, "#6c0e98", 1), at="cx='42%' cy='20%' r='85%'")}
{rad("aura", (0, "#ff3cf0", .75), (1, "#ff3cf0", 0))}{rad("light", (0, "#6dff8a", .6), (1, "#6dff8a", 0))}
{rad("vig", (.55, "#000", 0), (1, "#000", .7), at="cx='50%' cy='52%' r='72%'")}
{glow("glow", "#ff5a00", 2.5)}{glow("glowg", "#58ff62", 8)}{glow("glowc", "#39dfff", 3)}<filter id="tglow" x="-20%" y="-60%" width="140%" height="220%"><feGaussianBlur stdDeviation="13"/></filter>
</defs>
<rect width="{W}" height="{H}" fill="url(#sky)"/>{floor()}{walls(12, 4)}{BUG}{walls(3, 2)}
<ellipse cx="315" cy="440" rx="210" ry="95" fill="url(#light)"/>{sparks()}
<rect width="{W}" height="{H}" fill="url(#vig)"/>{HERO}{title("BYTE BACK", 100, 91)}
</svg>"""

def main():
    browser = next(b for b in BROWSERS if os.path.exists(b))
    out = os.path.join(HERE, "cover.png")
    with tempfile.TemporaryDirectory() as tmp:
        src, shot = os.path.join(tmp, "c.html"), os.path.join(tmp, "c.png")
        open(src, "w", encoding="utf-8").write(f'<!DOCTYPE html><meta charset="utf-8"><style>*{{margin:0}}svg{{display:block}}</style>{SVG}')
        subprocess.run([browser, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=2",
                        f"--user-data-dir={os.path.join(tmp, 'p')}", "--window-size=800,800", f"--screenshot={shot}",
                        "file:///" + src.replace("\\", "/")], check=True, capture_output=True, timeout=90)
        Image.open(shot).convert("RGB").crop((0, 0, W * 2, H * 2)).resize((W, H), Image.LANCZOS).save(out, optimize=True)
    print("Done:", out)

if __name__ == "__main__":
    main()
