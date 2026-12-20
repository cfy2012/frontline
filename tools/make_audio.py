import array
import math
import random
import wave
import os

SR = 44100
OUT = r"G:\python_game\frontline\assets\audio"
os.makedirs(OUT, exist_ok=True)

random.seed(11)


def write(name, samples, peak=0.94):
    p = max(1e-6, max(abs(s) for s in samples))
    g = peak / p
    data = array.array("h", [int(max(-1.0, min(1.0, s * g)) * 32767) for s in samples])
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def lowpass(x, a):
    out = []
    y = 0.0
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def highpass(x, a):
    out = []
    y = 0.0
    for v in x:
        y = a * (y + v - (out[-1] if out else 0.0))
        out.append(y)
    return out


def noise(n):
    return [random.uniform(-1, 1) for _ in range(n)]


def shot():
    n = int(SR * 0.55)
    out = [0.0] * n
    nz = noise(n)
    bright = highpass(nz, 0.55)
    body_n = lowpass(nz, 0.18)
    tail_n = lowpass(nz, 0.045)
    for i in range(n):
        t = i / SR
        crack = bright[i] * math.exp(-t / 0.006) * 1.0
        punch = (math.sin(2 * math.pi * 62 * t) * 0.6 + math.sin(2 * math.pi * 118 * t) * 0.4) * math.exp(-t / 0.045)
        body = body_n[i] * math.exp(-t / 0.075) * 1.1
        tail = tail_n[i] * math.exp(-t / 0.19) * 0.55
        slap = tail_n[i] * math.exp(-((t - 0.085) ** 2) / 0.00004) * 0.5
        out[i] = crack + punch * 0.9 + body + tail + slap
    return out


def reload_snd():
    n = int(SR * 1.0)
    out = [0.0] * n
    events = ((0.03, 0.05, 780, 0.55), (0.33, 0.07, 520, 0.6), (0.52, 0.16, 240, 0.35), (0.70, 0.06, 640, 0.5))
    for start, dur, freq, amp in events:
        s = int(start * SR)
        for i in range(int(dur * SR)):
            t = i / SR
            click = random.uniform(-1, 1) * math.exp(-t / 0.004) * 0.7
            metal = math.sin(2 * math.pi * freq * t) * math.exp(-t / (dur * 0.25)) * 0.6
            metal += math.sin(2 * math.pi * freq * 2.7 * t) * math.exp(-t / (dur * 0.15)) * 0.2
            out[s + i] += (click + metal) * amp
    for i in range(int(0.22 * SR)):
        t = i / SR
        out[int(0.35 * SR) + i] += random.uniform(-1, 1) * math.exp(-t / 0.05) * 0.08
    return out


def hit():
    n = int(SR * 0.14)
    out = []
    for i in range(n):
        t = i / SR
        v = math.sin(2 * math.pi * 1650 * t) * math.exp(-t / 0.02)
        v += math.sin(2 * math.pi * 2750 * t) * math.exp(-t / 0.012) * 0.45
        v += random.uniform(-1, 1) * math.exp(-t / 0.004) * 0.5
        out.append(v * 0.55)
    return out


def step():
    n = int(SR * 0.2)
    nz = lowpass(noise(n), 0.12)
    out = []
    for i in range(n):
        t = i / SR
        thud = math.sin(2 * math.pi * 78 * t) * math.exp(-t / 0.03) * 0.5
        out.append(nz[i] * math.exp(-t / 0.05) * 1.8 + thud)
    return out


def beep(f0=760, f1=1180, dur=0.35):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = f0 + (f1 - f0) * (t / dur)
        a = min(1.0, t / 0.01) * max(0.0, 1.0 - t / dur)
        out.append(math.sin(2 * math.pi * f * t) * a * 0.5)
    return out


def empty():
    n = int(SR * 0.1)
    out = []
    for i in range(n):
        t = i / SR
        out.append((random.uniform(-1, 1) * math.exp(-t / 0.003) * 0.5
                    + math.sin(2 * math.pi * 2100 * t) * math.exp(-t / 0.012) * 0.35))
    return out


def wind(dur=8.0):
    n = int(SR * dur)
    nz = noise(n)
    body = lowpass(lowpass(nz, 0.02), 0.02)
    out = []
    for i in range(n):
        t = i / SR
        mod = 0.55 + 0.45 * math.sin(2 * math.pi * 0.09 * t + 0.7) * math.sin(2 * math.pi * 0.037 * t)
        fade = min(1.0, t / 0.6, (dur - t) / 0.6)
        out.append(body[i] * mod * 1.8 * max(0.0, fade))
    return out


def distant_battle(dur=12.0):
    n = int(SR * dur)
    out = [0.0] * n
    t_cursor = 0.4
    while t_cursor < dur - 1.2:
        s = int(t_cursor * SR)
        ln = int(SR * 0.5)
        amp = random.uniform(0.12, 0.35)
        for i in range(min(ln, n - s)):
            t = i / SR
            out[s + i] += (math.sin(2 * math.pi * random.uniform(55, 80) * t) * 0.5
                           + random.uniform(-1, 1) * math.exp(-t / 0.02) * 0.4) * math.exp(-t / 0.10) * amp
        t_cursor += random.uniform(0.35, 1.5)
    out = lowpass(out, 0.12)
    for i in range(n):
        fade = min(1.0, (i / SR) / 0.5, (dur - i / SR) / 0.5)
        out[i] *= max(0.0, fade)
    return out


write("shot.wav", shot())
write("reload.wav", reload_snd())
write("hit.wav", hit())
write("step.wav", step())
write("cap.wav", beep())
write("cap_lost.wav", beep(900, 520, 0.4))
write("empty.wav", empty())
write("wind.wav", wind(), peak=0.6)
write("battle.wav", distant_battle(), peak=0.7)
print("ok", sorted(os.listdir(OUT)))
