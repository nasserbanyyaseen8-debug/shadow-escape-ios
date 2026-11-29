"""Generates all original art, textures and sounds for Shadow Escape."""
import math
import os
import random
import wave

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
TEXTURES = os.path.join(ASSETS, "textures")
AUDIO = os.path.join(ASSETS, "audio")
ICON = os.path.join(ASSETS, "AppIcon.appiconset")
random.seed(20261129)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(size, stops):
    w, h = size
    img = Image.new("RGB", size)
    px = img.load()
    for y in range(h):
        t = y / max(1, h - 1)
        for i in range(len(stops) - 1):
            p0, c0 = stops[i]
            p1, c1 = stops[i + 1]
            if p0 <= t <= p1:
                color = lerp(c0, c1, (t - p0) / max(0.0001, p1 - p0))
                break
        else:
            color = stops[-1][1]
        for x in range(w):
            px[x, y] = color
    return img


def make_background():
    img = gradient((1536, 864), [
        (0.0, (28, 52, 58)),
        (0.45, (38, 74, 76)),
        (1.0, (12, 20, 26)),
    ]).convert("RGBA")
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse((-180, -220, 620, 520), fill=(126, 206, 168, 62))
    d.ellipse((980, -160, 1740, 600), fill=(226, 194, 122, 50))
    d.ellipse((520, 640, 1300, 1180), fill=(86, 158, 190, 42))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    img = Image.alpha_composite(img, glow)
    leaf = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(leaf)
    for _ in range(26):
        x = random.randint(-100, 1600)
        y = random.randint(-80, 940)
        r = random.randint(28, 110)
        c = random.choice([(150, 214, 173, 26), (222, 196, 132, 20), (130, 190, 205, 20)])
        ld.ellipse((x, y, x + r * 2, y + r), fill=c)
        ld.line((x, y + r // 2, x + r * 2, y + r // 2), fill=(255, 255, 255, 12), width=2)
    leaf = leaf.filter(ImageFilter.GaussianBlur(2))
    img = Image.alpha_composite(img, leaf)
    img.convert("RGB").save(os.path.join(ASSETS, "background.png"), quality=92)


def make_icon():
    size = 1024
    img = gradient((size, size), [
        (0.0, (36, 82, 78)),
        (0.55, (22, 52, 58)),
        (1.0, (10, 18, 24)),
    ]).convert("RGBA")
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((120, 60, 900, 840), fill=(120, 220, 176, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    # stylised door with arch
    d.rounded_rectangle((286, 178, 738, 900), radius=110, fill=(14, 24, 30, 255), outline=(220, 188, 118, 255), width=18)
    d.rounded_rectangle((330, 250, 694, 858), radius=82, fill=(42, 70, 72, 255), outline=(148, 208, 178, 255), width=8)
    d.ellipse((560, 520, 626, 586), fill=(232, 196, 110, 255))
    d.rounded_rectangle((586, 566, 612, 646), radius=10, fill=(232, 196, 110, 255))
    # leaves
    for x, y, r, c in [
        (148, 690, 120, (128, 206, 158, 220)),
        (820, 250, 100, (206, 180, 112, 210)),
    ]:
        d.ellipse((x, y, x + r * 2, y + r), fill=c)
        d.line((x + 10, y + r // 2, x + r * 2 - 10, y + r // 2), fill=(245, 245, 230, 180), width=6)
    d.text((460, 906), "SE", fill=(198, 226, 210, 220))
    img.convert("RGB").save(os.path.join(ICON, "AppIcon.png"))


def make_textures():
    n = 512
    # floor: dark stone tiles with fine grain
    floor = gradient((n, n), [(0, (46, 52, 58)), (1, (28, 34, 40))]).convert("RGBA")
    grain = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    gp = grain.load()
    for y in range(n):
        for x in range(n):
            v = random.randint(-14, 14)
            gp[x, y] = (255, 255, 255, max(0, min(60, 28 + v)))
    floor = Image.alpha_composite(floor, grain.filter(ImageFilter.GaussianBlur(0.6)))
    fd = ImageDraw.Draw(floor)
    for i in range(0, n, 128):
        fd.line((i, 0, i, n), fill=(12, 18, 22, 130), width=3)
        fd.line((0, i, n, i), fill=(12, 18, 22, 130), width=3)
        fd.line((i + 3, 0, i + 3, n), fill=(110, 130, 138, 40), width=1)
    floor.convert("RGB").save(os.path.join(TEXTURES, "floor.png"))

    # wall: muted panels
    wall = gradient((n, n), [(0, (40, 58, 64)), (1, (22, 36, 42))]).convert("RGBA")
    wgrain = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    wp = wgrain.load()
    for y in range(n):
        for x in range(n):
            wp[x, y] = (255, 255, 255, max(0, min(40, 18 + random.randint(-10, 10))))
    wall = Image.alpha_composite(wall, wgrain.filter(ImageFilter.GaussianBlur(1.2)))
    wd = ImageDraw.Draw(wall)
    for i in range(0, n, 256):
        wd.line((i, 0, i, n), fill=(8, 16, 20, 120), width=4)
        wd.line((i + 4, 0, i + 4, n), fill=(150, 190, 180, 28), width=2)
    wd.rectangle((26, 26, n - 26, n - 26), outline=(150, 190, 180, 30), width=2)
    wall.convert("RGB").save(os.path.join(TEXTURES, "wall.png"))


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
        0.24 * math.sin(2 * math.pi * 55 * t)
        + 0.16 * math.sin(2 * math.pi * 82.5 * t + 0.4)
        + 0.12 * math.sin(2 * math.pi * 110 * t + 1.1)
        + 0.05 * math.sin(2 * math.pi * 220 * t + 2.0)
        + 0.012 * random.uniform(-1, 1)
    ))
    write_wav("click", 0.10, lambda t, i: math.exp(-42 * t) * math.sin(2 * math.pi * 1350 * t))
    write_wav("keypad", 0.09, lambda t, i: math.exp(-28 * t) * math.sin(2 * math.pi * 760 * t))
    write_wav("pickup", 0.18, lambda t, i: math.exp(-22 * t) * (math.sin(2 * math.pi * 520 * t) + 0.4 * math.sin(2 * math.pi * 1040 * t)))
    write_wav("gem", 0.42, lambda t, i: math.exp(-7 * t) * sum(
        math.sin(2 * math.pi * f * t) for f in (660, 880, 1320)) / 3)
    write_wav("hint", 0.55, lambda t, i: math.exp(-6 * t) * (math.sin(2 * math.pi * 880 * t) + 0.5 * math.sin(2 * math.pi * 1320 * t)))
    write_wav("step", 0.14, lambda t, i: math.exp(-34 * t) * (math.sin(2 * math.pi * 120 * t) + 0.25 * random.uniform(-1, 1)))
    write_wav("door", 0.75, lambda t, i: (
        math.exp(-4 * t) * math.sin(2 * math.pi * (90 + 120 * t) * t)
        + 0.12 * random.uniform(-1, 1) * math.exp(-5 * t)
    ))
    write_wav("fail", 0.55, lambda t, i: math.exp(-5 * t) * (math.sin(2 * math.pi * (420 - 260 * t) * t) + 0.35 * math.sin(2 * math.pi * (210 - 130 * t) * t)))
    write_wav("success", 0.85, lambda t, i: (
        0.5 * math.sin(2 * math.pi * 523.25 * t)
        + 0.4 * math.sin(2 * math.pi * 659.25 * t)
        + 0.35 * math.sin(2 * math.pi * 783.99 * t)
        + 0.2 * math.sin(2 * math.pi * 1046.5 * t)
    ) * (1.0 if t < 0.6 else math.exp(-8 * (t - 0.6))))


if __name__ == "__main__":
    for folder in (TEXTURES, AUDIO, ICON):
        os.makedirs(folder, exist_ok=True)
    make_background()
    make_icon()
    make_textures()
    make_audio()
    print("Generated original assets in", ASSETS)
