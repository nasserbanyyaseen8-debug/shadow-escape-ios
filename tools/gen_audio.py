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


def noise(seconds, rate=22050, volume=0.2, decay=2.0):
    n = int(seconds * rate)
    return [(random.random() - 0.5) * volume * max(0.0, 1.0 - i / n) ** decay for i in range(n)]


random.seed(7)
rate = 22050
n = rate * 6
ambient = []
for i in range(n):
    t = i / rate
    slow = math.sin(2 * math.pi * 0.12 * t) * 0.10
    pad = math.sin(2 * math.pi * 110 * t) * 0.035 + math.sin(2 * math.pi * 164.81 * t) * 0.025
    shimmer = math.sin(2 * math.pi * 440 * t) * 0.012 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.07 * t))
    hiss = (random.random() - 0.5) * 0.004
    ambient.append((slow + pad + shimmer + hiss) * 0.7)
write_wav("ambient", ambient, rate)

write_wav("click", tone(880, 0.06, rate, 0.35, 3.0) + tone(1320, 0.04, rate, 0.14, 4.0), rate)

success = []
for f in (523.25, 659.25, 783.99, 1046.5):
    success += tone(f, 0.16, rate, 0.30, 1.6)
write_wav("success", success, rate)

fail = []
for f in (330.0, 260.0, 190.0):
    fail += tone(f, 0.20, rate, 0.30, 1.4)
write_wav("fail", fail, rate)

gem = []
for f in (1200.0, 1600.0, 2000.0):
    gem += tone(f, 0.10, rate, 0.22, 2.5)
write_wav("gem", gem, rate)

write_wav("hint", tone(700, 0.10, rate, 0.22, 2.0) + tone(1050, 0.14, rate, 0.20, 2.0), rate)

pickup = tone(880, 0.09, rate, 0.26, 2.0) + tone(1320, 0.12, rate, 0.22, 2.5) + tone(1760, 0.10, rate, 0.14, 3.0)
write_wav("pickup", pickup, rate)

door = noise(0.22, rate, 0.16, 1.6) + tone(120, 0.28, rate, 0.24, 1.4) + tone(180, 0.20, rate, 0.12, 2.0)
write_wav("door", door, rate)

step = noise(0.075, rate, 0.18, 3.5) + tone(95, 0.06, rate, 0.12, 4.0)
write_wav("step", step, rate)

keypad = tone(660, 0.055, rate, 0.24, 3.0) + tone(990, 0.04, rate, 0.10, 4.0)
write_wav("keypad", keypad, rate)

print("AUDIO_OK", len([f for f in os.listdir(OUT) if f.endswith('.wav')]))
