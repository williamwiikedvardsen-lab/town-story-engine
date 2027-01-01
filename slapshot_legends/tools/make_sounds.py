"""Makes the game's sounds. Only the applause is recorded (free CC0 files in sounds/source). Run: python tools/make_sounds.py   (needs numpy, scipy)"""
import numpy as np
from pathlib import Path
from scipy.io import wavfile
from scipy.signal import butter, sosfilt
SR = 44100
OUT = Path(__file__).resolve().parent.parent / "sounds"
rng = np.random.default_rng(4)
t_ = lambda d: np.arange(int(SR * d)) / SR
noise = lambda d: rng.standard_normal(int(SR * d))
def band(x, lo, hi, order=2): return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)
def mix(length, *parts):
    out = np.zeros(int(SR * length))
    for start, x, gain in parts:
        i = int(SR * start); n = min(len(x), len(out) - i); out[i:i + n] += x[:n] * gain
    return out
def unit(x): return x / (np.abs(x).max() + 1e-9)
def drop(f0, f1, d, k):  # a tone that falls in pitch
    t = t_(d); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t * k)) / SR)
def room(x, d=.5, amount=.2):
    tail = noise(d) * np.exp(-t_(d) * 9); tail[0] = 0
    wet = np.fft.irfft(np.fft.rfft(x, 2 ** 19) * np.fft.rfft(band(tail, 200, 5000), 2 ** 19))[:len(x)]
    return unit(x) + amount * unit(wet)
def save(name, x, peak=.89):
    x = unit(np.tanh(1.3 * unit(x))) * peak; n = int(SR * .03); x[-n:] *= np.linspace(1, 0, n)
    OUT.mkdir(exist_ok=True); wavfile.write(OUT / f"{name}.wav", SR, (x * 32767).astype(np.int16)); print(name, round(len(x) / SR, 2), "s")

def shot():
    crack = unit(band(noise(.09), 900, 7000)) * np.exp(-t_(.09) * 75)
    wood = sum(np.sin(2 * np.pi * f * t_(.16)) * np.exp(-t_(.16) * k) * g for f, k, g in ((410, 42, 1), (980, 60, .6), (1730, 85, .4)))
    thump = drop(190, 70, .18, 40) * np.exp(-t_(.18) * 22)
    t = t_(.5); air = unit(band(noise(.5), 700, 3800)) * np.sin(np.pi * np.clip(t / .5, 0, 1)) ** 1.5 * np.exp(-t * 3)
    save("shot", room(mix(.75, (0, crack, 1), (0, unit(wood), .6), (0, thump, .9), (.05, air, .28)), amount=.12))
def check():
    thud = drop(150, 46, .4, 22) * np.exp(-t_(.4) * 10); pad = unit(band(noise(.12), 150, 1100)) * np.exp(-t_(.12) * 38)
    parts = [(0, thud, 1), (0, pad, .7)]
    for i in range(7):  # boards and glass rattle
        d = .14; r = sum(np.sin(2 * np.pi * f * t_(d)) for f in (230, 610, 1340, 2150)) * np.exp(-t_(d) * 45)
        parts.append((.05 + i * .062 + rng.uniform(0, .015), unit(r), .34 * .72 ** i))
    s = t_(.3); parts.append((.3, unit(band(noise(.3), 2500, 7500)) * np.sin(np.pi * s / .3) ** 2, .13))
    save("check", room(mix(1.0, *parts), amount=.18))
def load(name):
    sr, x = wavfile.read(OUT / "source" / f"{name}.wav"); assert sr == SR
    return unit(x.astype(float))
def goal():  # real people clapping, with three soft warm notes at the start
    D = 5.0; T = t_(D)
    fade = lambda rise, fall: np.clip(T / rise, 0, 1) ** .7 * np.cos(np.clip((T - (D - fall)) / fall, 0, 1) * np.pi / 2) ** 2
    soft = butter(2, 6500, fs=SR, output="sos")  # takes away the sharp top
    fit = lambda x: np.pad(x, (0, max(0, len(T) - len(x))))[:len(T)]
    level = lambda x: x / np.sqrt(np.mean(x ** 2))
    hall = level(fit(sosfilt(soft, load("applause_hall")))) * fade(.35, 2.4)
    close = level(fit(sosfilt(soft, load("applause_close")))) * fade(.2, 2.2)
    note = lambda f: sum(np.sin(2 * np.pi * f * m * t_(1.6)) * g for m, g in ((1, 1), (2, .22), (3, .06))) * np.clip(t_(1.6) / .025, 0, 1) * np.exp(-t_(1.6) * 2.6) * np.clip((1.6 - t_(1.6)) / .2, 0, 1)
    notes = mix(D, (0, note(392.0), 1), (.13, note(523.25), 1), (.26, note(659.25), 1))
    save("goal", mix(D, (0, hall, .12), (0, close, .07), (0, unit(notes), .3)), .7)
def reveal():
    flip = unit(band(noise(.07), 1500, 8000)) * np.sin(np.pi * t_(.07) / .07) ** 2
    slap = unit(band(noise(.06), 300, 4000)) * np.exp(-t_(.06) * 70); body = drop(240, 110, .1, 40) * np.exp(-t_(.1) * 35)
    parts = [(0, flip, .3), (.09, slap, .7), (.09, body, .6)]
    bell = lambda f, d: sum(np.sin(2 * np.pi * f * m * t_(d)) * np.exp(-t_(d) * k) * g for m, k, g in ((1, 4, 1), (2, 6, .35), (3.01, 9, .18))) * np.clip((d - t_(d)) / .15, 0, 1)
    for i, f in enumerate((784, 988, 1175, 1568)): parts.append((.17 + i * .07, bell(f, .9), .3 + .05 * i))
    save("reveal", room(mix(1.5, *parts), amount=.25))
shot(); check(); goal(); reveal()
