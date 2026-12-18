"""Обложка для itch.io из заставки: 630x500, точка = 2x2, вокруг полосы загрузки с ленты. Пишет assets/itch/cover_pixel.png."""
import os, random
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 315, 250
BLUE, YELLOW = (0, 0, 215), (215, 215, 0)
rnd = random.Random(3)
img = Image.new("RGB", (W, H))
y, on = 0, False
while y < H:                            # a bit of the tape: short 0, long 1
    h = rnd.choice((3, 3, 6))
    for _ in range(2):
        img.paste(YELLOW if on else BLUE, (0, y, W, min(H, y + h)))
        y, on = y + h, not on
title = Image.open(os.path.join(HERE, "..", "byteback", "title.png")).convert("RGB")
img.paste(title, ((W - 256) // 2, (H - 192) // 2))
img.resize((W * 2, H * 2), Image.NEAREST).save(os.path.join(HERE, "cover_pixel.png"), optimize=True)
