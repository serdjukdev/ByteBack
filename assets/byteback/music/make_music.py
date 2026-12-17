"""Музыка заставки BYTE BACK: пишет title.wav рядом (послушать) и code/byteback/_music.asm (в игру).

Звук считается так, как его сыграет биппер: один бит, четыре голоса по очереди,
громкость голоса = ширина импульса, барабаны забирают биппер целиком.
Запуск: python assets/byteback/music/make_music.py
"""
import os
import wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TICK = 43750            # раз в секунду каждый голос отдаёт бит: 28 МГц / 640 тактов
SLOTS = 4               # голоса: бас, аккорд, мелодия, эхо
FPS = 50                # раз в кадр меняются ноты и громкость
ROW = 5                 # кадров на шестнадцатую: 150 ударов в минуту
TPF = TICK // FPS

NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(n):
    """'E5' -> герцы."""
    return 440 * 2 ** ((NAMES[n[:-1]] + 12 * int(n[-1]) - 57) / 12)


def semi(f, k):
    return f * 2 ** (k / 12)


# --- ноты: "нота:шестнадцатых", r - пауза, ~ перед нотой - въехать с прошлой ---
CHORDS = {"Em": ("E4", "G4", "B4"), "C": ("C4", "E4", "G4"), "G": ("D4", "G4", "B4"), "D": ("D4", "F#4", "A4"),
          "Am": ("C4", "E4", "A4"), "B": ("D#4", "F#4", "B4")}
ROOT = {"Em": "E2", "C": "C2", "G": "G2", "D": "D2", "Am": "A2", "B": "B2"}

# слово BYTE по битам: 1 - высокая нота, 0 - низкая; 4 буквы = 32 шестнадцатых
BITS = "".join(f"{ord(c):08b}" for c in "BYTE")


def bits(hi, lo, part):
    return " ".join(f"{hi if b == '1' else lo}:1" for b in BITS[part * 16:part * 16 + 16])


def run(*notes):
    return " ".join(n + ":1" for n in notes)


SONG = [  # аккорд, бас, барабаны, мелодия
    # вступление: машина передаёт слово BYTE
    ("Em", "hold", "....", bits("B5", "E5", 0)),
    ("Em", "hold", "..hh", bits("B5", "E5", 1)),
    # разгон
    ("Em", "drive", "beat", bits("E6", "E5", 0)),
    ("C", "drive", "beat", bits("E6", "E5", 1)),
    ("D", "drive", "beat", bits("F#6", "F#5", 0)),
    ("B", "drive", "fill", bits("F#6", "F#5", 1)),
    # тема
    ("Em", "drive", "beat", "E5:3 F#5:1 G5:2 F#5:2 E5:2 D5:2 B4:4"),
    ("C", "drive", "beat", "C5:3 D5:1 E5:2 G5:2 ~E5:6 r:2"),
    ("G", "drive", "beat", "D5:3 E5:1 G5:2 A5:2 ~B5:4 A5:2 G5:2"),
    ("D", "drive", "fill", "A5:6 F#5:2 D5:4 E5:2 F#5:2"),
    ("Em", "drive", "beat", "G5:3 F#5:1 G5:2 A5:2 B5:2 A5:2 ~G5:4"),
    ("C", "drive", "beat", "E5:3 G5:1 ~C6:4 B5:2 A5:2 G5:4"),
    ("Am", "drive", "beat", "A5:3 B5:1 C6:2 B5:2 A5:2 G5:2 E5:4"),
    ("B", "drive", "fill", "F#5:4 D#5:2 F#5:2 ~B5:6 r:2"),
    # беготня по регистрам
    ("Em", "jump", "beat", run("E5", "G5", "B5", "E6", "B5", "G5", "E5", "G5", "B5", "E6", "G6", "E6", "B5", "G5", "F#5", "G5")),
    ("C", "jump", "beat", run("C5", "E5", "G5", "C6", "G5", "E5", "C5", "E5", "G5", "C6", "E6", "C6", "G5", "E5", "D5", "E5")),
    ("Am", "jump", "beat", run("A5", "C6", "E6", "A6", "E6", "C6", "A5", "B5", "C6", "B5", "A5", "G5", "E5", "G5", "A5", "B5")),
    ("B", "jump", "fill", run("B5", "F#5", "D#5", "B4", "D#5", "F#5", "B5", "D#6", "F#6", "D#6", "B5", "F#5", "A5", "G5", "F#5", "D#5")),
    # снова BYTE, выше и на полном ходу, потом круг сначала
    ("Em", "drive", "beat", bits("B6", "E5", 0)),
    ("Em", "drive", "fill", bits("B6", "E5", 1)),
]
BASS = {"hold": "0...............", "drive": "0.0+0.0+0.0+0+5+", "jump": "0+.0+.0+0+.0+.5+"}     # + октава выше, 5 квинта
DRUMS = {"....": "................", "..hh": "........h.h.hhhh",
         "beat": "k.h.s.h.k.k.s.hh", "fill": "k.h.s.h.k.s.ssss"}

frames = len(SONG) * 16 * ROW
freq = np.zeros((SLOTS, frames))
duty = np.zeros((SLOTS, frames))
drum = [""] * frames

last = None
for bar, (chord, bass, beat, tune) in enumerate(SONG):
    start = bar * 16 * ROW
    root = hz(ROOT[chord])
    # бас: широкий импульс, быстро сужается
    row = 0
    for i, c in enumerate(BASS[bass]):
        if c == ".":
            continue
        f = {"0": root, "+": root * 2, "5": semi(root, 7)}[c]
        length = 16 if bass == "hold" else 2
        for k in range(min(length, 16 - i) * ROW):
            at = start + i * ROW + k
            freq[0, at] = f
            duty[0, at] = 0.30 if bass == "hold" else max(0.5 - 0.045 * k, 0.12)
    # аккорд: ноты по кругу, каждый кадр новая; ширина дышит
    tones = [hz(n) for n in CHORDS[chord]]
    tones.append(tones[0] * 2)
    for k in range(16 * ROW):
        at = start + k
        freq[1, at] = tones[k % 4]
        swell = k / (16 * ROW)
        if bar < 2:
            duty[1, at] = 0.02 + 0.05 * (bar + swell) / 2
        else:                   # отрывисто: на каждую восьмую заново
            duty[1, at] = max(0.17 - 0.016 * (k % (2 * ROW)), 0.03)
    # мелодия
    row = 0
    for item in tune.split():
        name, n = item.split(":")
        n = int(n)
        if name == "r":
            row += n
            continue
        slide = name[0] == "~"
        f = hz(name.lstrip("~"))
        for k in range(n * ROW):
            at = start + row * ROW + k
            g = f
            if slide and last and k < 5:
                g = last * (f / last) ** ((k + 1) / 5)
            if k > 9:           # дрожание на длинных нотах
                g = semi(g, 0.28 * np.sin((k - 9) * 0.75))
            freq[2, at] = g
            duty[2, at] = max((0.34 if n > 1 else 0.26) - 0.011 * k, 0.09) if k < n * ROW - 1 else 0.03
        last = f
        row += n
    assert row == 16, (bar, row)
    for i, c in enumerate(DRUMS[beat]):
        if c != ".":
            drum[start + i * ROW] = c

# эхо: та же мелодия через 3 шестнадцатых, чуть ниже и тоньше
d = 3 * ROW
freq[3, d:] = freq[2, :-d] * 0.996
duty[3, d:] = duty[2, :-d] * 0.38

# --- биппер: 4 бита подряд за тик ---
rng = np.random.default_rng(1982)
ticks = frames * TPF
out = np.zeros((ticks, SLOTS), dtype=np.uint8)
for s in range(SLOTS):
    inc = np.round(np.repeat(freq[s], TPF) / TICK * 65536)      # как в Z80: 16 бит
    phase = np.cumsum(inc) % 65536
    width = np.round(np.repeat(duty[s], TPF) * 256) * 256
    out[:, s] = phase < width
for at, c in enumerate(drum):
    if not c:
        continue
    a = at * TPF
    if c == "k":                # бочка: падающий тон
        n = int(0.050 * TICK)
        t = np.arange(n) / TICK
        ph = np.cumsum(48 + 260 * np.exp(-t * 60)) / TICK
        hit = (ph % 1 < 0.5).astype(np.uint8)
    else:                       # малый и тарелка: шум, к концу всё реже
        n = int((0.045 if c == "s" else 0.010) * TICK)
        hold = 3 if c == "s" else 1
        noise = np.repeat(rng.random(n // hold + 1), hold)[:n]
        hit = (noise < np.linspace(0.5, 0.06, n)).astype(np.uint8)
        if c == "s":
            t = np.arange(n) / TICK
            hit[: n // 3] ^= (t[: n // 3] * 190 % 1 < 0.5).astype(np.uint8)
    out[a:a + n] = hit[:, None]

# --- динамик: срез верхов и постоянной составляющей, 44100 ---
x = out.reshape(-1).astype(np.float64)
rate = TICK * SLOTS
spec = np.fft.rfft(x)
f = np.fft.rfftfreq(len(x), 1 / rate)
spec *= 1 / np.sqrt(1 + (f / 7500) ** 4) * (f ** 2 / (f ** 2 + 45 ** 2))
m = int(len(x) * 44100 / rate)
y = np.fft.irfft(spec[: m // 2 + 1], m)
y *= 0.89 / np.abs(y).max()
with wave.open(os.path.join(HERE, "title.wav"), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(44100)
    w.writeframes((y * 32767).astype("<i2").tobytes())
print(f"title.wav: {len(y) / 44100:.1f} с, громкость {np.sqrt((y ** 2).mean()):.3f}")

# --- в игру: ноты и таблицы для code/byteback/music.asm ---
W = lambda v: int(round(v * 256))                       # ширина импульса, из 256
INC = lambda v: int(round(v / TICK * 65536))            # шаг фазы
asm = ["; Пишет assets/byteback/music/make_music.py, руками не править.",
       "; Ноты и таблицы музыки заставки, читает music.asm.", "",
       f"MUS_RATE\tequ\t{TICK}", f"MUS_ROW\tequ\t{ROW}\t; frames a row, 16 rows a bar",
       f"MUS_BARS\tequ\t{len(SONG)}", ""]


def words(v):
    return "\tdw\t" + ", ".join(v if isinstance(v[0], str) else [f"#{x:04X}" for x in v])


def data(v):
    return "\n".join("\tdb\t" + ", ".join(str(x) for x in v[i:i + 16]) for i in range(0, len(v), 16))


asm.append("mus_song:\t; bar: bass, drums, chord")
for chord, bass, beat, _ in SONG:
    asm.append(words([f"mus_bass_{bass}", f"mus_drums_{list(DRUMS).index(beat)}", f"mus_chord_{chord}"]))
asm.append("; chord: 4 notes of the arpeggio; bass - root, octave, fifth")
for c in CHORDS:
    t = [hz(n) for n in CHORDS[c]]
    r = hz(ROOT[c])
    asm += [f"mus_chord_{c}:", words([INC(x) for x in t + [t[0] * 2, r, r * 2, semi(r, 7)]])]
asm.append("; 16 rows: 0 - nothing, 1 root, 2 octave, 3 fifth, 4 - root held")
for k, v in BASS.items():
    asm += [f"mus_bass_{k}:", data([4 if c == "0" and k == "hold" else ".0+5".index(c) for c in v])]
asm.append("; 16 rows: 0 - nothing, 1 kick, 2 snare, 3 hat")
for i, v in enumerate(DRUMS.values()):
    asm += [f"mus_drums_{i}:", data([".ksh".index(c) for c in v])]
asm.append("; pulse widths by frames, #FF = the one before stays")
asm += ["mus_width_drive:", data([W(max(0.5 - 0.045 * k, 0.12)) for k in range(2 * ROW)] + [0, 255]),
        "mus_width_hold:", data([W(0.30), 255]),
        "mus_width_arp:", data([W(max(0.17 - 0.016 * k, 0.03)) for k in range(2 * ROW)]),
        "; the tune: width, width of its echo"]
for name, top, n in (("long", 0.34, 24), ("short", 0.26, ROW)):
    v = []
    for k in range(n):
        q = max(top - 0.011 * k, 0.09)
        v += [W(q), W(q * 0.38)]
    asm += [f"mus_width_{name}:", data(v + [255])]
asm += ["MUS_LAST_WIDTH\tequ\t%d" % W(0.03), "MUS_LAST_ECHO\tequ\t%d" % W(0.03 * 0.38)]
# мелодия: кадров, шаг фазы или адрес списка шагов (бит 15); 0 - пауза
strips, tune = {}, []
for bar, row_ in enumerate(SONG):
    at = bar * 16 * ROW
    for item in row_[3].split():
        name, n = item.split(":")
        n = int(n) * ROW
        v = tuple(INC(x) for x in freq[2, at:at + n])
        if len(set(v)) == 1:
            tune.append((n, f"#{v[0]:04X}"))
        else:
            for q in strips:            # начало более длинного списка годится тоже
                if q[: len(v)] == v:
                    v = q
                    break
            strips.setdefault(v, f"mus_strip_{len(strips)}")
            tune.append((n, strips[v]))
        at += n
asm.append("mus_tune:\t; frames, phase step or a list of them; step 0 - rest")
asm += [f"\tdb\t{n}\n\tdw\t{v}" for n, v in tune]
for v, name in strips.items():
    asm.append(name + ":")
    asm += [words(list(v[i:i + 12])) for i in range(0, len(v), 12)]
# барабаны: 1 бит на тик; удар каждого вида один
hits = {}
for at, c in enumerate(drum):
    if c and c not in hits:
        n = {"k": 0.050, "s": 0.045, "h": 0.010}[c]
        b = out[at * TPF: at * TPF + int(n * TICK) // 8 * 8, 0]
        hits[c] = np.packbits(b).tolist()
asm.append("mus_hits:\t; address, bytes")
for c in "ksh":
    asm.append(f"\tdw\tmus_hit_{c}, {len(hits[c])}")
for c in "ksh":
    asm += [f"mus_hit_{c}:", data(hits[c])]
with open(os.path.join(HERE, "..", "..", "..", "code", "byteback", "_music.asm"), "w", encoding="utf-8", newline="\n") as fa:
    fa.write("\n".join(asm) + "\n")
print("code/byteback/_music.asm готов")
