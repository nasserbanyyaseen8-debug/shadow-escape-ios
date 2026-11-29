"""Original hand-drawn style assets for Dream Escape: Puzzle Rooms."""
import math
import os
import random
import wave

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
ROOMS = os.path.join(ASSETS, "rooms")
ITEMS = os.path.join(ASSETS, "items")
UI = os.path.join(ASSETS, "ui")
AUDIO = os.path.join(ASSETS, "audio")
ICON = os.path.join(ASSETS, "AppIcon.appiconset")
random.seed(20261129)

PALETTES = [
    ((42, 46, 48), (22, 26, 28), (206, 198, 176)),
    ((50, 48, 42), (28, 27, 24), (214, 198, 154)),
    ((40, 50, 54), (23, 30, 33), (176, 204, 202)),
    ((52, 46, 50), (31, 26, 30), (214, 184, 186)),
    ((42, 48, 44), (24, 29, 26), (190, 210, 176)),
    ((44, 44, 56), (24, 24, 33), (188, 190, 220)),
]


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def paper(size, top, bottom):
    w, h = size
    img = Image.new("RGB", size)
    d = ImageDraw.Draw(img)
    for y in range(h):
        d.line((0, y, w, y), fill=lerp(top, bottom, y / max(1, h - 1)))
    noise = Image.effect_noise(size, 13).convert("RGB")
    img = Image.blend(img, noise, 0.045).filter(ImageFilter.GaussianBlur(0.35))
    return img.convert("RGBA")


def alpha_layer(size):
    return Image.new("RGBA", size, (0, 0, 0, 0))


def make_room(i):
    top, bottom, accent = PALETTES[i]
    w, h = 2200, 1240
    img = paper((w, h), top, bottom)
    layer = alpha_layer((w, h))
    d = ImageDraw.Draw(layer)
    a = accent

    # moon / dream light
    d.ellipse((w - 470, 70, w - 190, 350), fill=(*a, 34))
    d.ellipse((w - 430, 110, w - 230, 310), fill=(*a, 58))

    # arched windows
    for cx in (410, 820, 1230):
        d.rounded_rectangle((cx - 105, 170, cx + 105, 620), radius=105,
                            outline=(*a, 72), width=7)
        for dy in (300, 430):
            d.line((cx - 95, dy, cx + 95, dy), fill=(*a, 45), width=5)
        d.line((cx, 190, cx, 610), fill=(*a, 42), width=5)

    # perspective floor
    for k in range(11):
        y = 760 + k * k * 4
        if y > h:
            break
        d.line((0, y, w, y), fill=(*a, 16 + k), width=2)
    for x in range(0, w, 180):
        d.line((x, 760, w // 2 + (x - w // 2) * 2, h), fill=(*a, 18), width=2)

    # shelves and frames
    for sx in (160, 1680):
        d.rounded_rectangle((sx, 470, sx + 360, 500), radius=8, fill=(*a, 48))
        d.rounded_rectangle((sx + 20, 390, sx + 90, 470), radius=8, outline=(*a, 62), width=5)
        d.rounded_rectangle((sx + 120, 410, sx + 200, 470), radius=8, outline=(*a, 54), width=5)
        d.ellipse((sx + 235, 405, sx + 315, 470), outline=(*a, 58), width=5)

    # dream trees
    for tx, ty, scale in [(210, 700, 1.0), (1480, 690, 0.85), (1940, 720, 1.15)]:
        d.line((tx, ty, tx, ty - 260 * scale), fill=(*a, 80), width=int(24 * scale))
        for ang in (-0.9, -0.4, 0.3, 0.8):
            ex = tx + math.sin(ang) * 190 * scale
            ey = ty - 260 * scale - math.cos(ang) * 110 * scale
            d.line((tx, ty - 220 * scale, ex, ey), fill=(*a, 70), width=int(11 * scale))
            d.ellipse((ex - 60 * scale, ey - 34 * scale, ex + 60 * scale, ey + 34 * scale),
                      fill=(*a, 30))

    # carpet
    d.ellipse((w // 2 - 430, 960, w // 2 + 430, 1210), outline=(*a, 45), width=8)
    d.ellipse((w // 2 - 340, 1000, w // 2 + 340, 1170), outline=(*a, 28), width=4)

    layer = layer.filter(ImageFilter.GaussianBlur(0.6))
    img = Image.alpha_composite(img, layer)
    img.convert("RGB").save(os.path.join(ROOMS, "room%d.png" % i), quality=94)


def make_background():
    img = paper((1536, 864), (38, 48, 50), (14, 20, 22)).convert("RGBA")
    glow = alpha_layer(img.size)
    d = ImageDraw.Draw(glow)
    d.ellipse((-200, -260, 680, 560), fill=(150, 200, 172, 45))
    d.ellipse((980, -180, 1720, 580), fill=(214, 190, 140, 38))
    d.ellipse((540, 620, 1280, 1180), fill=(140, 180, 210, 30))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(120)))
    img.convert("RGB").save(os.path.join(ASSETS, "background.png"), quality=92)


def make_icon():
    size = 1024
    img = paper((size, size), (46, 60, 58), (14, 22, 24)).convert("RGBA")
    glow = alpha_layer((size, size))
    d = ImageDraw.Draw(glow)
    d.ellipse((150, 100, 880, 830), fill=(150, 210, 180, 60))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(90)))
    d = ImageDraw.Draw(img)
    # tree trunk + canopy + little door, original motif
    d.rounded_rectangle((470, 430, 554, 870), radius=22, fill=(24, 34, 34, 255),
                        outline=(206, 190, 146, 230), width=8)
    for cx, cy, r in [(330, 350, 190), (690, 330, 210), (512, 220, 230), (512, 470, 170)]:
        d.ellipse((cx - r, cy - r * 0.72, cx + r, cy + r * 0.72),
                  fill=(80, 120, 104, 235), outline=(198, 218, 190, 190), width=6)
    d.rounded_rectangle((450, 620, 574, 870), radius=58, fill=(18, 26, 28, 255),
                        outline=(220, 192, 124, 255), width=12)
    d.ellipse((542, 738, 566, 762), fill=(232, 198, 112, 255))
    d.text((430, 920), "SE", fill=(206, 224, 210, 220))
    img.convert("RGB").save(os.path.join(ICON, "AppIcon.png"))


def make_door():
    w, h = 420, 760
    img = alpha_layer((w, h))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((22, 18, 398, 742), radius=150,
                        fill=(30, 36, 38, 255), outline=(210, 194, 150, 255), width=16)
    d.rounded_rectangle((62, 70, 358, 710), radius=110,
                        fill=(54, 62, 62, 255), outline=(170, 196, 178, 230), width=8)
    d.rounded_rectangle((100, 125, 320, 360), radius=40, outline=(190, 206, 184, 120), width=6)
    d.rounded_rectangle((100, 410, 320, 660), radius=40, outline=(190, 206, 184, 120), width=6)
    d.ellipse((300, 370, 354, 424), fill=(226, 194, 112, 255))
    d.rounded_rectangle((330, 404, 352, 470), radius=8, fill=(226, 194, 112, 255))
    d.ellipse((176, 350, 244, 418), outline=(226, 194, 112, 220), width=8)
    img.save(os.path.join(UI, "door.png"))


def icon_canvas():
    return alpha_layer((180, 180))


def draw_item(name):
    img = icon_canvas()
    d = ImageDraw.Draw(img)
    c = (220, 214, 190, 255)
    g = (150, 178, 160, 255)
    gold = (226, 194, 112, 255)

    if name == "twig":
        d.line((45, 140, 130, 45), fill=c, width=13)
        d.ellipse((92, 46, 132, 76), fill=g)
        d.ellipse((52, 92, 88, 118), fill=g)
    elif name == "stone":
        d.polygon([(42, 126), (58, 66), (106, 42), (144, 92), (128, 140)], fill=c, outline=g)
    elif name == "leaf":
        d.ellipse((42, 50, 140, 130), fill=g, outline=c, width=5)
        d.line((50, 130, 136, 52), fill=c, width=5)
    elif name == "gear":
        for k in range(10):
            a = k * math.tau / 10
            x, y = 90 + math.cos(a) * 64, 90 + math.sin(a) * 64
            d.ellipse((x - 15, y - 15, x + 15, y + 15), fill=g)
        d.ellipse((36, 36, 144, 144), fill=c, outline=g, width=7)
        d.ellipse((72, 72, 108, 108), fill=(30, 36, 38, 255))
    elif name == "spring":
        pts = [(55 + (k % 2) * 65, 45 + k * 11) for k in range(9)]
        d.line(pts, fill=c, width=10, joint="curve")
        d.line((40, 145, 140, 145), fill=g, width=8)
    elif name == "battery":
        d.rounded_rectangle((40, 55, 128, 135), radius=10, fill=c, outline=g, width=5)
        d.rounded_rectangle((128, 78, 144, 112), radius=5, fill=g)
        d.line((84, 72, 84, 118), fill=(30, 36, 38, 255), width=10)
    elif name == "wire":
        d.arc((28, 40, 152, 150), 20, 300, fill=c, width=11)
        d.ellipse((24, 105, 46, 127), fill=g)
        d.ellipse((134, 38, 156, 60), fill=g)
    elif name == "lens":
        d.ellipse((40, 38, 140, 138), fill=(70, 110, 120, 210), outline=c, width=9)
        d.arc((56, 54, 124, 122), 110, 250, fill=(230, 240, 235, 230), width=7)
    elif name == "mirror":
        d.ellipse((48, 28, 132, 152), fill=(80, 96, 104, 230), outline=gold, width=10)
        d.polygon([(70, 150), (110, 150), (100, 178), (80, 178)], fill=gold)
    elif name == "water":
        d.polygon([(90, 28), (128, 96), (128, 128), (90, 154), (52, 128), (52, 96)], fill=(96, 150, 170, 235), outline=c, width=5)
        d.ellipse((72, 96, 88, 118), fill=(230, 240, 240, 180))
    elif name == "seed":
        d.ellipse((54, 62, 126, 132), fill=c, outline=g, width=5)
        d.line((90, 62, 90, 132), fill=g, width=4)
    elif name == "moss":
        for cx, cy, r in [(70, 100, 40), (110, 86, 42), (92, 124, 38)]:
            d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=g)
    elif name == "crystal":
        d.polygon([(90, 24), (136, 78), (114, 150), (66, 150), (44, 78)], fill=(110, 150, 160, 235), outline=c, width=6)
        d.line((90, 24, 90, 150), fill=(230, 240, 240, 140), width=4)
    elif name == "handle":
        d.rounded_rectangle((78, 34, 102, 110), radius=10, fill=c)
        d.rounded_rectangle((40, 106, 140, 130), radius=12, fill=g)
    elif name == "rune":
        d.ellipse((36, 36, 144, 144), outline=c, width=7)
        d.polygon([(90, 58), (120, 90), (90, 122), (60, 90)], fill=gold)
    elif name == "orb":
        d.ellipse((44, 44, 136, 136), fill=(90, 140, 150, 210), outline=c, width=6)
        d.ellipse((66, 62, 82, 78), fill=(240, 245, 235, 220))
    elif name == "weight":
        d.rounded_rectangle((48, 52, 132, 138), radius=14, fill=c, outline=g, width=6)
        d.text((78, 78), "KG", fill=(30, 36, 38, 255))
    elif name == "key" or name.endswith("Key"):
        d.ellipse((36, 42, 104, 110), outline=gold, width=14)
        d.rounded_rectangle((86, 88, 150, 112), radius=8, fill=gold)
        d.rounded_rectangle((124, 106, 142, 144), radius=6, fill=gold)
        d.rounded_rectangle((100, 106, 116, 132), radius=6, fill=gold)
    elif name == "fuse":
        d.rounded_rectangle((36, 70, 144, 110), radius=18, fill=(80, 110, 120, 220), outline=c, width=6)
        d.rounded_rectangle((28, 74, 44, 106), radius=5, fill=gold)
        d.rounded_rectangle((136, 74, 152, 106), radius=5, fill=gold)
        d.line((60, 90, 120, 90), fill=gold, width=5)
    elif name == "sprout":
        d.line((90, 150, 90, 70), fill=g, width=10)
        d.ellipse((44, 58, 92, 96), fill=g)
        d.ellipse((92, 82, 140, 120), fill=g)
    elif name == "clockHand":
        d.ellipse((38, 38, 142, 142), outline=c, width=8)
        d.line((90, 90, 90, 50), fill=gold, width=9)
        d.line((90, 90, 126, 104), fill=gold, width=7)
    elif name == "beam":
        d.ellipse((36, 56, 104, 124), fill=(90, 130, 140, 220), outline=c, width=7)
        d.polygon([(104, 82), (160, 60), (160, 120), (104, 98)], fill=(230, 210, 140, 180))
    elif name == "crank":
        d.ellipse((40, 56, 116, 132), outline=c, width=10)
        d.line((78, 94, 128, 62), fill=gold, width=12)
        d.rounded_rectangle((124, 44, 148, 80), radius=8, fill=gold)
    elif name.startswith("digit"):
        try:
            font = ImageFont.load_default(size=112)
        except TypeError:
            font = ImageFont.load_default()
        d.ellipse((30, 30, 150, 150), fill=(40, 50, 52, 230), outline=g, width=6)
        d.text((90, 90), name[5:], fill=gold, font=font, anchor="mm")
    else:
        d.ellipse((40, 40, 140, 140), fill=c, outline=g, width=6)

    img.save(os.path.join(ITEMS, name + ".png"))


def make_items():
    names = [
        "twig", "stone", "leaf", "gear", "spring", "battery", "wire", "lens",
        "mirror", "water", "seed", "moss", "crystal", "handle", "rune", "orb",
        "weight", "key", "sprout", "clockHand", "fuse", "beam", "runeKey",
        "crank", "leafKey", "heavyKey", "powerKey",
    ]
    for n in names:
        draw_item(n)
    for n in range(10):
        draw_item("digit%d" % n)


def write_wav(name, duration, synth):
    sr = 44100
    count = int(sr * duration)
    path = os.path.join(AUDIO, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        frames = bytearray()
        for i in range(count):
            t = i / sr
            fade = min(1.0, t / 0.05, (duration - t) / 0.08)
            v = max(-1.0, min(1.0, synth(t, i) * max(0.0, fade)))
            frames += int(v * 30000).to_bytes(2, "little", signed=True)
        w.writeframes(frames)


def make_audio():
    write_wav("ambient", 8.0, lambda t, i: (
        0.22 * math.sin(2 * math.pi * 52 * t)
        + 0.14 * math.sin(2 * math.pi * 78 * t + 0.5)
        + 0.09 * math.sin(2 * math.pi * 156 * t + 1.2)
        + 0.008 * random.uniform(-1, 1)
    ))
    write_wav("tap", 0.09, lambda t, i: math.exp(-36 * t) * math.sin(2 * math.pi * 980 * t))
    write_wav("pickup", 0.20, lambda t, i: math.exp(-18 * t) * (math.sin(2 * math.pi * 620 * t) + 0.4 * math.sin(2 * math.pi * 1240 * t)))
    write_wav("combine", 0.42, lambda t, i: math.exp(-8 * t) * (
        math.sin(2 * math.pi * 523 * t) + math.sin(2 * math.pi * 784 * t)) / 2)
    write_wav("door", 0.80, lambda t, i: math.exp(-4 * t) * math.sin(2 * math.pi * (80 + 110 * t) * t) + 0.1 * random.uniform(-1, 1) * math.exp(-5 * t))
    write_wav("hint", 0.52, lambda t, i: math.exp(-6 * t) * math.sin(2 * math.pi * 880 * t))
    write_wav("success", 0.90, lambda t, i: (
        0.5 * math.sin(2 * math.pi * 523.25 * t)
        + 0.4 * math.sin(2 * math.pi * 659.25 * t)
        + 0.35 * math.sin(2 * math.pi * 783.99 * t)
    ) * (1 if t < 0.6 else math.exp(-8 * (t - 0.6))))
    write_wav("fail", 0.50, lambda t, i: math.exp(-5 * t) * math.sin(2 * math.pi * (420 - 260 * t) * t))
    write_wav("step", 0.12, lambda t, i: math.exp(-30 * t) * (math.sin(2 * math.pi * 110 * t) + 0.2 * random.uniform(-1, 1)))


if __name__ == "__main__":
    for folder in (ROOMS, ITEMS, UI, AUDIO, ICON):
        os.makedirs(folder, exist_ok=True)
    for i in range(6):
        make_room(i)
    make_background()
    make_icon()
    make_door()
    make_items()
    make_audio()
    print("Generated original puzzle assets in", ASSETS)
