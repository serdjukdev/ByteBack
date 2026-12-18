"""Звуки BYTE BACK, как у биппера: один голос, один бит.
Пишет wav рядом (послушать; all.wav - все подряд) и code/byteback/_fx.asm (в игру).
Кусок звука: P(кадров, частота в начале, в конце, ширина импульса в начале, в конце),
N(кадров, частота в начале, в конце) - шум, R(кадров) - тишина. Кадр = 1/50 секунды.
Частота до 4000 Гц, ширина 1..128 (128 - громче всего). LOOP в конце - по кругу."""
import os
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
RATE = 875000 // 55             # как SND_PRESCALER в code/base/sound.asm
FRAME = RATE * 312 // 15625     # SND_FRAME
LEVEL = 48                      # FX_LEVEL в code/byteback/fx.asm
NOISE, REST = 0, 255
LOOP = "loop"

E4, G4, B4, D5, E5, GS5, G5, A5, B5, D6, E6, GS6, G6, B6 = (
    330, 392, 494, 587, 659, 831, 784, 880, 988, 1175, 1319, 1661, 1568, 1976)


def P(n, f0, f1=None, w0=96, w1=None):
    return n, f0, f0 if f1 is None else f1, w0, w0 if w1 is None else w1


def N(n, f0, f1=None):
    return n, f0, f0 if f1 is None else f1, NOISE, NOISE


def R(n):
    return n, 0, 0, REST, REST


# Порядок = важность: звук не перебивает тот, что стоит ниже него.
SOUNDS = [
    ("STEP_1", "шаг", [P(1, 150, 150, 40)]),
    ("STEP_2", "шаг другой ногой", [P(1, 112, 112, 40)]),
    ("SLEEP", "герой сел и заснул", [P(10, 300, 180, 48, 16), R(6), P(14, 240, 110, 40, 6)]),
    ("TAKE", "взял паяльник", [P(2, E5), P(2, B5), P(7, E6, E6, 80, 8)]),
    ("FOOD", "батарейка: зарядка", [P(10, 160, 1100, 40, 110), R(1), P(2, B5, B5, 64), P(7, E6, E6, 80, 8)]),
    ("LAMP", "лампочка: щёлкнула и зажглась", [N(1, 7000), R(2), P(2, B5, B5, 40), P(2, E6, E6, 48), P(14, B6, B6, 64, 4)]),
    ("BYTE", "взял байт", [P(3, E5), P(3, G5), P(3, B5), P(2, E6), P(2, B5), P(2, E6), P(2, G6), P(12, B6, B6, 90, 6)]),
    ("ZAP", "конденсатор: разряд, жуки замерли",
     [N(2, 9000, 4000), P(3, 2600, 500, 100, 60), N(2, 7000, 2500), P(4, 1500, 180, 90, 50), N(1, 5000), P(14, 130, 60, 60, 8)]),
    ("FIGHT", "драка, пока идёт бой",
     [N(2, 6000, 1500), P(2, 95, 60, 110), N(1, 9000), P(3, 420, 90, 80), N(2, 3000, 1200),
      P(3, 70, 130, 100), P(1, 700, 700, 40), N(2, 8000, 2500), P(2, 220, 60, 110), LOOP]),
    ("WON", "жук побеждён", [N(3, 7000, 900), P(3, G5), P(3, B5), P(2, D6), P(10, E6, E6, 100, 6)]),
    ("DEAD", "жук победил",
     [N(4, 9000, 2500), P(7, 620, 300), P(7, 470, 210), P(7, 350, 130), P(18, 260, 36, 120, 60), N(14, 1500, 200)]),
    ("STARVED", "батарейка села",
     [P(45, 760, 38, 90, 120), R(4), P(1, 60), R(7), P(1, 50), R(11), P(1, 42)]),
    ("WIN", "байт на месте, программа загрузилась",
     [P(4, B4), P(4, E5), P(4, G5), P(8, B5, B5, 110, 50), P(4, A5), P(4, B5), P(8, D6, D6, 110, 50)]
     + [P(1, f, f, w) for w in (110, 80, 55, 35, 20, 10) for f in (E5, GS5, B5, E6)]
     + [P(16, E6, E6, 60, 3)]),
    ("TICK", "энергия на исходе, тикает; только второй голос", [P(1, 1800, 1800, 24)]),
]


def seg(s):
    """кадров, шаг фазы, прибавка шага за кадр, ширина, прибавка ширины"""
    n, f0, f1, w0, w1 = s
    assert 1 <= n <= 254 and max(f0, f1) < RATE, s
    a, b = (round(f * 65536 / RATE) for f in (f0, f1))
    k = max(n - 1, 1)
    si, sw = int((b - a) / k), int((w1 - w0) / k)
    assert w0 in (NOISE, REST) or (1 <= w0 <= 128 and 1 <= w0 + sw * (n - 1) <= 128), s
    return n, a, si, w0, sw


def render(parts, frames):
    """то же, что fx_mix"""
    segs = [seg(s) for s in parts if s != LOOP]
    out, phase, lfsr, level, i, got = [], 0, 1, 0, 0, 0
    while got < frames:
        if i == len(segs):
            if LOOP not in parts:
                break
            i = 0
        n, inc, si, w, sw = segs[i]
        i += 1
        for _ in range(n):
            level = 128 - LEVEL
            for _ in range(FRAME):
                phase += inc
                if w == NOISE:
                    if phase > 65535:
                        lfsr <<= 1
                        level = 128 - LEVEL
                        if lfsr > 65535:
                            lfsr = lfsr & 65535 ^ 0x2D
                            level = 128 + LEVEL
                    out.append(level)
                elif w == REST:
                    out.append(128)
                else:
                    out.append(128 + LEVEL if (phase & 65535) >> 8 < w else 128 - LEVEL)
                phase &= 65535
            inc = inc + si & 65535
            w += sw
            got += 1
    return bytes(out)


def save(name, data):
    with wave.open(os.path.join(HERE, name + ".wav"), "wb") as f:
        f.setparams((1, 1, RATE, 0, "NONE", ""))
        f.writeframes(data)


def main():
    asm = ["; Пишет assets/byteback/sounds/make_sounds.py, руками не править.",
           "; Звуки BYTE BACK, играет fx.asm. Больше номер - важнее.", ""]
    asm += [f"FX_{n}\tequ\t{i}\t; {what}" for i, (n, what, _) in enumerate(SOUNDS, 1)]
    asm += ["", "fx_table:"] + [f"\tdw\tfx_{n.lower()}" for n, _, _ in SOUNDS]
    asm.append("; frames, phase step, its change a frame, width, its change; 0 - end, #FF - again")
    total = b""
    for name, _, parts in SOUNDS:
        asm.append(f"fx_{name.lower()}:")
        for s in parts:
            if s != LOOP:
                n, a, si, w, sw = seg(s)
                asm.append(f"\tdb\t{n}\n\tdw\t#{a:04X}, #{si & 65535:04X}\n\tdb\t{w}, {sw & 255}")
        asm.append("\tdb\t" + ("#FF" if LOOP in parts else "0"))
        data = render(parts, 50) if LOOP in parts else render(parts, 10 ** 6)
        save(name.lower(), data)
        total += data + bytes([128]) * (RATE // 2)
    save("all", total)
    with open(os.path.join(HERE, "..", "..", "..", "code", "byteback", "_fx.asm"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(asm) + "\n")
    print("готово: wav и code/byteback/_fx.asm")


if __name__ == "__main__":
    main()
