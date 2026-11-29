import math
import os
import random
import struct
import wave

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
os.makedirs(OUT, exist_ok=True)


def write_wav(name, frames, rate=22050):
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        data = b"".join(struct.pack("<h", max(-32767, min(32767, int(v)))) for v in frames)
        w.writeframes(data)


def tone(freq, seconds, rate=22050, volume=0.5, decay=0.0):
    n = int(seconds * rate)
    out = []
    for i in range(n):
        env = 1.0
        if decay > 0:
            env = max(0.0, 1.0 - i / n) ** decay
        out.append(math.sin(2 * math.pi * freq * i / rate) * volume * env)
    return out


random.seed(7)
rate = 22050
n = rate * 6
ambient = []
for i in range(n):
    t = i / rate
    slow = math.sin(2 * math.pi * 0.12 * t) * 0.10
    pad = math.sin(2 * math.pi * 110 * t) * 0.035 + math.sin(2 * math.pi * 164.81 * t) * 0.025
    shimmer = math.sin(2 * math.pi * 440 * t) * 0.012 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.07 * t))
    noise = (random.random() - 0.5) * 0.006
    ambient.append((slow + pad + shimmer + noise) * 0.7)
write_wav("ambient", ambient, rate)

click = tone(880, 0.07, rate, 0.45, 3.0) + tone(1320, 0.05, rate, 0.18, 4.0)
write_wav("click", click, rate)

success = []
for f in (523.25, 659.25, 783.99, 1046.5):
    success += tone(f, 0.16, rate, 0.32, 1.6)
write_wav("success", success, rate)

fail = []
for f in (330.0, 260.0, 190.0):
    fail += tone(f, 0.22, rate, 0.34, 1.2)
write_wav("fail", fail, rate)

gem = []
for f in (1200.0, 1600.0, 2000.0):
    gem += tone(f, 0.10, rate, 0.25, 2.5)
write_wav("gem", gem, rate)

hint = tone(700, 0.10, rate, 0.25, 2.0) + tone(1050, 0.14, rate, 0.22, 2.0)
write_wav("hint", hint, rate)

print("AUDIO_OK", len(os.listdir(OUT)))
