"""Картинки BYTE BACK: PNG из этой папки -> data/byteback/*.bin, дальше их берёт сборка.

Запуск: convert.bat рядом. Формат каждой картинки: docs/guide.html, раздел BYTE BACK.
  cells/*.png    24x24: wall, floor, start; цвета Спектрума, в каждом квадрате 8x8 не больше двух -> cells.bin
  view/*.png     8x8, то же самое, для обзора                                 -> view.bin
  sprites/*.png  16x16, любые цвета, прозрачность                            -> sprites.bin
  view/hero.png, view/bug.png - тоже спрайты, только 8x8
  medals/*.png   160x32: 5 картинок 32x32 в ряд, любые цвета, прозрачность    -> medals.bin
  title.png      256x192, заставка; те же цвета и правило двух цветов          -> title.scr
  Кадры спрайта - в ряд в одном PNG: 32x16 = 2 кадра. Без кадров: frame 24x24, bar_*.
  Номера картинок и число кадров - в code/byteback/_pics.asm, его пишет этот скрипт.
  font.png       128x48, шрифт: 16x6 знаков 8x8 с пробела, белым по чёрному   -> font.bin
                 он же с обводкой для тайлмапа, 4 бита на точку            -> tiles.bin
Все картинки сразу для просмотра: check.png.
"""
import os
import sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "data", "byteback")
PICS = os.path.join(HERE, "..", "..", "code", "byteback", "_pics.asm")

# порядок = номера MZ_* (code/byteback/maze.asm)
CELLS = ["wall", "floor", "start"]
VIEW = CELLS + ["byte", "iron", "battery", "lamp", "capacitor", "capacitor"]     # порядок MZ_*
# файл, размер кадра, имя в _pics.asm
ANIMATED = [("sprites/hero", 16, "HERO"), ("sprites/sit", 16, "SIT"), ("sprites/fight", 16, "FIGHT"),
            ("sprites/bug", 16, "MOB"), ("sprites/bug_hunt", 16, "MOB_HUNT"), ("sprites/iron", 16, "SWORD"), ("sprites/byte", 16, "TREASURE"),
            ("sprites/battery", 16, "FOOD"), ("sprites/lamp", 16, "PRISONER"),
            ("sprites/capacitor", 16, "CAP"), ("sprites/capacitor_empty", 16, "CAP_EMPTY"), ("sprites/bug_frozen", 16, "MOB_ICE"),
            ("view/hero", 8, "HERO_DOT"), ("view/bug", 8, "MOB_DOT")]
# порядок = биты Save.medal; в ряд 4 кадра блеска и тёмная, ещё не полученная
MEDALS = ["iron", "lamp", "battery", "time"]
MEDAL_PICS = 5
# без кадров; frame - 4 куска 16x16 подряд; bar_empty сразу после bar_full; arrow - стрелка заставки;
# pointer_0, _22, _45, _67, _90 - указатель на EASY: 0, 22.5, 45, 67.5, 90 градусов вверх от «вправо»
SINGLE = [("sprites/frame", 24, "FRAME"), ("sprites/bar_full", 16, "BAR_FULL"), ("sprites/bar_empty", 16, "BAR_EMPTY"),
          ("sprites/arrow", 16, "ARROW"), ("sprites/pointer_0", 16, "PTR_0"), ("sprites/pointer_22", 16, "PTR_22"),
          ("sprites/pointer_45", 16, "PTR_45"), ("sprites/pointer_67", 16, "PTR_67"), ("sprites/pointer_90", 16, "PTR_90")]
PATTERNS_MAX = 56       # дальше в страницах спрайтов лежат звуки (FX_OFFSET в byteback.asm)
TRANSPARENT = 0xE3      # SPR_TRANSPARENT
FONT_CHARS = 96         # 32..127, Tilemap.TM_CHARS
TILE_EMPTY, TILE_EDGE, TILE_INK = 0, 1, 2   # цвета тайла: прозрачно, обводка, буква

# 15 цветов Спектрума: (R, G, B) -> (номер 0..7, яркий)
ZX = []
for bright, v in ((0, 215), (1, 255)):
    for c in range(8):
        ZX.append(((v * (c >> 1 & 1), v * (c >> 2 & 1), v * (c & 1)), c, bright))

errors = []


def load(name, size, frames=False):
    path = os.path.join(HERE, name + ".png")
    if not os.path.exists(path):
        errors.append(f"{name}.png: нет файла")
        return Image.new("RGBA", (size, size))
    img = Image.open(path).convert("RGBA")
    if frames and img.height == size and img.width % size == 0:
        return img
    if img.size != (size, size):
        more = f", кадры в ряд: {size * 2}x{size}, {size * 3}x{size}..." if frames else ""
        errors.append(f"{name}.png: размер {img.width}x{img.height}, а нужен {size}x{size}{more}")
        return Image.new("RGBA", (size, size))
    return img


def zx_color(name, x, y, p):
    """Ближайший цвет Спектрума: (номер, яркий). Прозрачное = чёрный."""
    if p[3] < 128:
        return 0, 0
    rgb, c, bright = min(ZX, key=lambda z: sum((a - b) ** 2 for a, b in zip(z[0], p)))
    if max(abs(a - b) for a, b in zip(rgb, p)) > 70:
        errors.append(f"{name}.png: точка x={x} y={y} цвета {p[:3]}, такого на Спектруме нет")
    return c, bright


def squares(name, img):
    """Знакоместа слева направо, сверху вниз: по 8 байт на каждое, потом атрибуты."""
    pixels, attrs = bytearray(), bytearray()
    for cy in range(0, img.height, 8):
        for cx in range(0, img.width, 8):
            px = [[zx_color(name, cx + x, cy + y, img.getpixel((cx + x, cy + y))) for x in range(8)]
                  for y in range(8)]
            used = {p for row in px for p in row}
            colors = sorted({c for c, _ in used})
            lights = {b for c, b in used if c}
            if len(colors) > 2 or len(lights) > 1:
                why = "больше двух цветов" if len(colors) > 2 else "яркий и обычный цвет вместе"
                errors.append(f"{name}.png: квадрат 8x8 с точки x={cx} y={cy}: {why}")
                colors = colors[:2]
            paper = colors[0]           # тёмный - фон
            ink = colors[-1]
            for row in px:
                b = 0
                for c, _ in row:
                    b = b << 1 | (c == ink and ink != paper)
                pixels.append(b)
            attrs.append(ink | paper << 3 | (64 if 1 in lights else 0))
    return bytes(pixels), bytes(attrs)


def cell(name, size):
    return squares(name, load(name, size))


def title():
    """Заставка: экран Спектрума .scr, 6912 байт."""
    path = os.path.join(HERE, "title.png")
    if not os.path.exists(path):
        errors.append("title.png: нет файла")
        return b""
    img = Image.open(path).convert("RGBA")
    if img.size != (256, 192):
        errors.append(f"title.png: размер {img.width}x{img.height}, а нужен 256x192")
        return b""
    pixels, attrs = squares("title", img)
    lines = bytearray(6144)
    for i, b in enumerate(pixels):
        row, col, y = i // 256, i // 8 % 32, i % 8
        lines[(row & 24) << 8 | y << 8 | (row & 7) << 5 | col] = b
    return bytes(lines) + attrs


def font():
    """Шрифт 1 бит на точку: 96 знаков по 8 байт."""
    path = os.path.join(HERE, "font.png")
    if not os.path.exists(path):
        errors.append("font.png: нет файла")
        return bytes(FONT_CHARS * 8)
    img = Image.open(path).convert("L")
    if img.size != (128, 48):
        errors.append(f"font.png: размер {img.width}x{img.height}, а нужен 128x48")
        return bytes(FONT_CHARS * 8)
    return bytes(sum((img.getpixel((ch % 16 * 8 + x, ch // 16 * 8 + y)) > 127) << (7 - x) for x in range(8))
                 for ch in range(FONT_CHARS) for y in range(8))


def font_tiles(data):
    """Шрифт для тайлмапа: знак 8x8, 4 бита на точку, слева старшие. Вокруг буквы - обводка."""
    out = bytearray()
    for ch in range(FONT_CHARS):
        rows = data[ch * 8:ch * 8 + 8]

        def ink(x, y):
            return 0 <= x < 8 and 0 <= y < 8 and rows[y] >> (7 - x) & 1

        def colour(x, y):
            if ink(x, y):
                return TILE_INK
            if any(ink(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
                return TILE_EDGE
            return TILE_EMPTY

        for y in range(8):
            for x in range(0, 8, 2):
                out.append(colour(x, y) << 4 | colour(x + 1, y))
    return bytes(out)


def rgb332(p):
    if p[3] < 128:
        return TRANSPARENT
    r, g, b = (p[0] * 7 + 127) // 255, (p[1] * 7 + 127) // 255, (p[2] * 3 + 127) // 255
    return r << 5 | g << 2 | b


def medals():
    """Медали для слоя 2 (320x256): по столбцам сверху вниз, 1024 байта картинка."""
    out = bytearray()
    for name in MEDALS:
        path = os.path.join(HERE, "medals", name + ".png")
        if not os.path.exists(path):
            errors.append(f"medals/{name}.png: нет файла")
            continue
        img = Image.open(path).convert("RGBA")
        if img.size != (32 * MEDAL_PICS, 32):
            errors.append(f"medals/{name}.png: размер {img.width}x{img.height}, а нужен {32 * MEDAL_PICS}x32")
            continue
        out += bytes(rgb332(img.getpixel((x, y))) for x in range(img.width) for y in range(32))
    return bytes(out)


def sprite(img, size):
    """Один кадр: куски 16x16, байт на точку RRRGGGBB."""
    out = bytearray()
    for oy in range(0, size, 16):
        for ox in range(0, size, 16):
            for y in range(16):
                for x in range(16):
                    px, py = ox + x, oy + y
                    p = img.getpixel((px, py)) if px < size and py < size else (0, 0, 0, 0)
                    out.append(rgb332(p))
    return bytes(out)


def check(path):
    """Все картинки крупно: клетки поля, клетки обзора, без кадров, потом спрайты, каждый своим рядом."""
    k, step = 4, 28 * 4
    rows = [[load(f"cells/{n}", 24) for n in CELLS], [load(f"view/{n}", 8) for n in VIEW],
            [load(n, s) for n, s, _ in SINGLE]]
    for name, size, _ in ANIMATED:
        img = load(name, size, True)
        rows.append([img.crop((x, 0, x + size, size)) for x in range(0, img.width, size)])
    sheet = Image.new("RGB", (max(len(r) for r in rows) * step, len(rows) * step), (70, 70, 90))
    for y, row in enumerate(rows):
        for x, img in enumerate(row):
            img = img.resize((img.width * k, img.height * k), Image.NEAREST)
            sheet.paste(img, (x * step + 8, y * step + 8), img)
    sheet.save(path)


def main():
    cells = [cell(f"cells/{n}", 24) for n in CELLS]
    view = [cell(f"view/{n}", 8) for n in VIEW]
    screen = title()
    letters = font()
    tiles = font_tiles(letters)
    medal = medals()
    sprites, total, frames = [], 0, []
    equ = ["; Пишет assets/byteback/convert.py, руками не править.",
           "; Номера картинок в sprites.bin и сколько у них кадров.", ""]
    for name, size, label in ANIMATED:
        img = load(name, size, True)
        n = img.width // size
        sprites += [sprite(img.crop((i * size, 0, (i + 1) * size, size)), size) for i in range(n)]
        equ += [f"PAT_{label}\tequ\t{total}", f"{label}_FRAMES\tequ\t{n}"]
        frames.append(f"{os.path.basename(name)} {n}")
        total += n
    for name, size, label in SINGLE:
        sprites.append(sprite(load(name, size), size))
        equ.append(f"PAT_{label}\tequ\t{total}")
        total += len(sprites[-1]) // 256
    equ.append(f"PATS_FILE\tequ\t{total}\t\t; всего")
    if total > PATTERNS_MAX:
        errors.append(f"кадров вместе с рамкой и полосой {total}, а места на {PATTERNS_MAX}: "
                      f"убери {total - PATTERNS_MAX}")
    if errors:
        print("Ошибки, файлы игры не изменены:")
        for e in errors[:40]:
            print("  " + e)
        return 1
    os.makedirs(OUT, exist_ok=True)
    files = {"cells.bin": b"".join(p + a for p, a in cells),
             "view.bin": b"".join(p for p, _ in view) + b"".join(a for _, a in view),
             "sprites.bin": b"".join(sprites),
             "medals.bin": medal,
             "title.scr": screen,
             "font.bin": letters,
             "tiles.bin": tiles}
    for name, data in files.items():
        with open(os.path.join(OUT, name), "wb") as f:
            f.write(data)
        print(f"data/byteback/{name}: {len(data)} байт")
    with open(PICS, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(equ) + "\n")
    print("Кадры: " + ", ".join(frames) + f". Занято {total} из {PATTERNS_MAX}")
    check(os.path.join(HERE, "check.png"))
    print("Готово. Посмотреть: assets/byteback/check.png")
    return 0


if __name__ == "__main__":
    sys.exit(main())
