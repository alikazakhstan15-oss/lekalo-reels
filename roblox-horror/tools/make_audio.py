"""Синтез всех звуков игры с нуля (никаких чужих записей). Выход: audio/{sfx,loops,music}.ogg и SoundMap.luau"""
import numpy as np, subprocess, wave, os
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
R = np.random.default_rng(307)
def T(d): return np.arange(int(d * SR)) / SR
def noise(d): return R.standard_normal(int(d * SR))
def filt(x, lo=None, hi=None, o=2):
    if lo: x = sosfilt(butter(o, lo, "high", fs=SR, output="sos"), x)
    if hi: x = sosfilt(butter(o, hi, "low", fs=SR, output="sos"), x)
    return x
def env(d, a, r, p=2.0):
    t = T(d); e = np.minimum(t / max(a, 1e-4), 1); e *= np.clip((d - t) / r, 0, 1) ** p; return e
def dec(d, k): return np.exp(-T(d) * k)
def norm(x, pk=0.9): return x / (np.abs(x).max() + 1e-9) * pk
def osc(f, kind="sin"):
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) if kind == "sin" else 2 * ((ph / (2 * np.pi)) % 1) - 1
def wob(d, rate, lo, hi):
    n = max(4, int(d * rate) + 3); return np.interp(T(d) * rate, np.arange(n), R.uniform(lo, hi, n))
IR = {}
def rev(x, d=1.6, mix=0.35, hi=3500):
    if d not in IR:
        IR[d] = filt(noise(d) * np.exp(-T(d) * 4.5 / d), 120, hi); IR[d] /= np.sqrt((IR[d] ** 2).sum())
    x = np.concatenate([x, np.zeros(int(d * SR * 0.7))]); w = fftconvolve(x, IR[d])[: len(x)]
    return x * (1 - mix) + w * mix * 1.6
def place(L, *items):
    o = np.zeros(int(L * SR))
    for at, x in items:
        i = int(at * SR); n = min(len(x), len(o) - i)
        if n > 0: o[i:i + n] += x[:n]
    return o
def dist(x, g): return np.tanh(x * g)
def voice(f, vowels, d, breath=0.2, buzz=1.0):
    """источник + форманты: получается почти человеческий голос"""
    src = osc(f, "saw") * buzz + noise(d)[: len(f)] * breath
    out = 0
    for c, bw, g in vowels: out = out + g * sosfilt(butter(2, [max(40, c - bw), c + bw], "band", fs=SR, output="sos"), src)
    return out
AH = [(750, 110, 1), (1150, 130, .7), (2600, 250, .35), (3500, 300, .2)]
OO = [(330, 70, 1), (800, 100, .5), (2300, 200, .12)]

S, L, Mx = {}, {}, {}
for i in range(4):
    d = .3; S[f"step{i+1}"] = norm(filt(noise(d), 60, 420 + i * 60) * dec(d, 32) + .5 * np.sin(2 * np.pi * (75 + i * 6) * T(d)) * dec(d, 38) + .12 * filt(noise(d), 1800, 5000) * dec(d, 60), .7)
d = .9; S["heavy"] = norm(rev(np.sin(2 * np.pi * (48 + 40 * np.exp(-T(d) * 25)) * T(d)) * dec(d, 9) + .6 * filt(noise(d), 50, 260) * dec(d, 14), 1.0, .35))
def creak(d, f0, f1, g=1):
    t = T(d); rate = f0 + (f1 - f0) * (t / d) + wob(d, 9, -6, 6)
    pulse = (np.diff(np.floor(np.cumsum(rate) / SR), prepend=0) > 0).astype(float)
    x = 0
    for c in (430, 760, 1240, 2100): x = x + sosfilt(butter(2, [c * .96, c * 1.04], "band", fs=SR, output="sos"), pulse)
    return norm(x * env(d, .05, .3) * wob(d, 7, .3, 1)) * g
S["door"] = norm(rev(place(1.5, (0, norm(filt(noise(.12), 300, 2500) * dec(.12, 40), .5)), (.08, creak(1.25, 34, 80))), 1.6, .4))
S["doorMetal"] = norm(rev(place(1.6, (0, norm(filt(noise(.3), 100, 900) * dec(.3, 14), .9)), (.1, creak(1.4, 60, 30, .7)), (.05, norm(sum(np.sin(2 * np.pi * f * T(1.2)) * dec(1.2, 5) for f in (131, 207, 333, 521)), .35))), 1.6, .5))
S["slam"] = norm(rev(np.sin(2 * np.pi * (45 + 80 * np.exp(-T(.8) * 30)) * T(.8)) * dec(.8, 7) + filt(noise(.8), 60, 1500) * dec(.8, 20), 1.6, .45), .95)
S["drawer"] = norm(filt(noise(.55), 250, 1900) * env(.55, .05, .25) * wob(.55, 30, .3, 1) + place(.55, (.42, filt(noise(.1), 100, 900) * dec(.1, 40) * 2)), .6)
S["click"] = norm(place(.14, (0, filt(noise(.03), 1500, 7000) * dec(.03, 160)), (.055, .6 * filt(noise(.03), 900, 5000) * dec(.03, 160))), .6)
S["key"] = norm(rev(place(.8, *[(k, sum(np.sin(2 * np.pi * f * T(.3)) * dec(.3, 20) for f in R.uniform(2300, 6200, 4))) for k in (0, .07, .16, .22, .34, .47)]), 1.0, .25), .6)
S["locked"] = norm(rev(place(.6, *[(k, filt(noise(.09), 180, 1600) * dec(.09, 45)) for k in (0, .11, .26, .36)]), 1.0, .25), .8)
S["closet"] = norm(rev(place(.9, (0, creak(.5, 50, 90, .6)), (.5, filt(noise(.2), 60, 700) * dec(.2, 28) * 1.4)), 1.0, .2), .8)
S["fuse"] = norm(place(.8, (0, filt(noise(.05), 500, 5000) * dec(.05, 90)), (.06, .5 * np.sign(np.sin(2 * np.pi * 100 * T(.7))) * dec(.7, 5) * wob(.7, 40, 0, 1) + .3 * filt(noise(.7), 3000) * (R.random(int(.7 * SR)) > .995).astype(float) * 9)), .7)
f = 330 + 170 * (0.5 - .5 * np.cos(2 * np.pi * T(5) / 2.5)); S["alarm"] = norm(rev(dist(osc(f, "saw"), 1.5) * env(5, .4, 1.2), 1.6, .5, 3500), .75)
S["paper"] = norm(filt(noise(.5), 1500, 9000) * env(.5, .02, .3) * wob(.5, 45, 0, 1) ** 2, .5)
d = 5.2; t = T(d); f = 160 + 420 * (t / d) ** 2 + wob(d, 3, -25, 25)
S["howl"] = norm(rev(sum(sosfilt(butter(2, [c * .9, c * 1.1], "band", fs=SR, output="sos"), noise(d)) * wob(d, 4, .3, 1) for c in (320, 510, 830, 1400)) * (t / d) ** 1.5 * 3 + .35 * voice(f, OO, d, .5) * (t / d) ** 2, 1.6, .5) , .9)
def scream(d, f0, f1, vow, g, brk=30):
    t = T(d); f = f0 + (f1 - f0) * np.minimum(t / .25, 1) + wob(d, brk, -f1 * .12, f1 * .12)
    x = sum(voice(f * k, [(c * q, b, a) for c, b, a in vow], d, .35) for k, q in ((1, 1), (1.06, .93), (.5, .8)))
    sub = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-t * 8)) / SR) * 1.1
    return norm(rev(dist(norm(x), g) * env(d, .012, .5) + sub * dec(d, 2) * .6, 1.6, .3, 3500), .98)
S["scareDraught"] = scream(1.7, 240, 620, AH, 3.5)
S["scareOrderly"] = scream(1.7, 90, 165, AH, 5, 45)
S["scareWeeper"] = scream(1.7, 500, 1050, AH, 3, 24)
x = norm(place(1.7, *[(k, norm(filt(noise(.08), 400, 4500) * dec(.08, 50), .9)) for k in np.cumsum(np.geomspace(.16, .025, 24))])); S["scareManikin"] = norm(rev(dist(x + .8 * scream(1.7, 320, 300, AH, 6, 60)[: len(x)], 2), 1.6, .3), .98)
S["scareZero"] = norm(scream(2.0, 55, 82, AH, 7, 18) + .5 * np.pad(scream(1.7, 380, 300, OO, 3, 12), (0, 60000))[: int(SR * (2.0 + 1.6 * .7))], .98)
S["creak"] = norm(rev(place(.5, (0, creak(.35, 70, 45)), (.3, filt(noise(.08), 300, 3000) * dec(.08, 60))), 1.0, .3), .75)
h = lambda f: np.sin(2 * np.pi * f * T(.25)) * dec(.25, 18); S["heart"] = norm(filt(place(.6, (0, h(52)), (.2, .7 * h(44))), None, 180), .95)
S["radio"] = norm(filt(noise(1.1), 700, 3200) * env(1.1, .02, .5) * wob(1.1, 25, .2, 1) + .25 * osc(1400 + wob(1.1, 12, -500, 500)) * env(1.1, .05, .8), .4)
d = 3; S["sting"] = norm(rev(sum(osc(np.full(int(d * SR), f) + wob(d, 6, -1.5, 1.5), "saw") for f in (55, 58.3, 82.4, 116.5, 123.5)) * env(d, .5, 2) * .3 + np.sin(2 * np.pi * 36 * T(d)) * dec(d, 1.6), 1.6, .5, 3500))
S["amb_1"] = norm(rev(creak(1.6, 18, 40), 1.6, .7), .6)
S["amb_2"] = norm(rev(place(1.6, *[(k, np.sin(2 * np.pi * 62 * T(.4)) * dec(.4, 12) + .4 * filt(noise(.4), 80, 500) * dec(.4, 25)) for k in (0, .45, .9)]), 1.6, .75), .7)
S["amb_3"] = norm(rev(voice(420 + wob(1.2, 6, -40, 40), OO, 1.2, .3) * env(1.2, .3, .7), 1.6, .85), .5)
S["whisper"] = norm(rev(sum(sosfilt(butter(2, [c * .85, c * 1.15], "band", fs=SR, output="sos"), noise(1.9)) for c in (900, 1700, 3000, 5200)) * wob(1.9, 11, 0, 1) ** 2 * env(1.9, .2, .6), 1.0, .4), .6)
S["hurt"] = norm(np.sin(2 * np.pi * 70 * T(.6)) * dec(.6, 9) + filt(noise(.6), 200, 2500) * dec(.6, 22), .9)
ring = sum(np.sin(2 * np.pi * f * T(.9)) for f in (1180, 1470, 2360)) * (np.sin(2 * np.pi * 22 * T(.9)) > 0) * env(.9, .01, .15); S["phone"] = norm(rev(place(3.2, (0, ring), (1.7, ring)), 1.0, .3), .5)

def seam(x, f=1.0):  # бесшовная петля
    n = int(f * SR); a = x[: len(x) - n].copy(); w = np.linspace(0, 1, n); a[:n] = a[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return a
def drone(d, fs, lo, hi, nz): return sum(osc(np.full(int(d * SR), f) + wob(d, .5, -.6, .6), "saw") * wob(d, .3, .3, 1) for f in fs), filt(noise(d), lo, hi) * wob(d, .4, .3, 1) * nz
d = 25
a, b = drone(d, (41.2, 61.7, 43.6), 80, 500, 1.6); L["amb1"] = norm(filt(a, None, 260) * .5 + b + .03 * filt(np.sign(np.sin(2 * np.pi * 100 * T(d))), 90, 900), .6)
a, b = drone(d, (49, 73.4, 77.8), 200, 900, .8); L["amb2"] = norm(filt(a, None, 320) * .5 + b + .12 * np.sin(2 * np.pi * 622 * T(d) + 3 * np.sin(2 * np.pi * .2 * T(d))) * wob(d, .5, 0, 1) ** 3, .6)
a, b = drone(d, (30.9, 32.7, 46.2), 40, 220, 3); th = place(d, *[(k, np.sin(2 * np.pi * 40 * T(.6)) * dec(.6, 8) * 2) for k in np.arange(.3, d - 1, 1.9)]); L["amb3"] = norm(filt(a, None, 200) * .7 + b + th, .7)
d = 8; L["wind"] = norm(sum(sosfilt(butter(2, [c * .88, c * 1.12], "band", fs=SR, output="sos"), noise(d)) * wob(d, 5, .2, 1) for c in (260, 480, 900, 1700)) * 2 + .5 * voice(300 + wob(d, 5, -90, 160), AH, d, .6) + .5 * voice(410 + wob(d, 4, -120, 200), OO, d, .6), .9)
d = 9; g = np.zeros(int(d * SR))
for k0 in (.2, 3.1, 5.9):
    for j in range(4):
        q = .38; f = 520 - 45 * j + 60 * np.sin(np.pi * T(q) / q) + wob(q, 20, -9, 9); g += place(d, (k0 + j * .5, voice(f, OO, q, .25) * env(q, .06, .25) * (1 - j * .17)))
    g += place(d, (k0 + 2.05, filt(noise(.5), 900, 4500) * env(.5, .35, .12) * .12))
L["sob"] = norm(rev(g, 1.6, .4)[: len(g)], .7)
d = 6; L["keys"] = norm(place(d, *[(k + j * .05, sum(np.sin(2 * np.pi * f * T(.25)) * dec(.25, 24) for f in R.uniform(2600, 6800, 3)) * R.uniform(.3, 1)) for k in np.arange(.2, 5.4, .72) for j in range(4)]), .5)
d = 7; t = T(d); L["growl"] = norm(dist(voice(48 + wob(d, 6, -9, 9), [(280, 120, 1), (620, 140, .7), (1500, 300, .2)], d, .5) * wob(d, 9, .3, 1), 3) + .4 * np.sin(2 * np.pi * 33 * t), .9)
d = 7.2; t = T(d); L["breath"] = norm(filt(noise(d), 350, 2300) * (np.clip(np.sin(2 * np.pi * t / 2.4), 0, 1) ** 1.5 + .7 * np.clip(-np.sin(2 * np.pi * t / 2.4 - .35), 0, 1) ** 2), .6)
L["static"] = norm(filt(noise(4), 1200, 8000), .3)
bt = 60 / 152; d = bt * 32; c = []
for i in range(64):
    k = i * bt / 2
    if i % 2 == 0 or i % 8 in (3, 7): c.append((k, np.sin(2 * np.pi * np.cumsum(46 + 90 * np.exp(-T(.3) * 40)) / SR) * dec(.3, 12)))
    c.append((k, .16 * filt(noise(.06), 3000) * dec(.06, 60)))
    n = [55, 55, 58.27, 55, 65.4, 55, 58.27, 51.9][(i // 8) % 8]; c.append((k, .32 * dist(osc(np.full(int(.17 * SR), n * 2), "saw"), 2) * dec(.17, 12)))
for i in range(8): c.append((i * bt * 4, .22 * filt(sum(osc(np.full(int(bt * 4 * SR), f) + wob(bt * 4, 8, -5, 5), "saw") for f in (440, 466, 622)), 300, 2600) * env(bt * 4, .6, .3)))
L["chase"] = norm(place(d, *c), .9)
# колыбельная: своя мелодия, музыкальная шкатулка, ля минор
notes = "A4 C5 E5 - D5 C5 B4 - C5 A4 E4 - F4 G4 A4 - A4 C5 E5 - F5 E5 D5 - B4 G#4 E4 B4 A4 - - -".split()
sem = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "G#": -1, "A": 0, "B": 2}; bt = .56; d = bt * 64; c = []
def box(f, v=1): x = T(2.4); return v * (np.sin(2 * np.pi * f * x) * np.exp(-x * 2.6) + .35 * np.sin(2 * np.pi * f * 3.01 * x) * np.exp(-x * 6) + .15 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 14))
for rep in range(2):
    for i, n in enumerate(notes):
        k = (rep * 32 + i) * bt + R.uniform(0, .035)
        if n != "-": fq = 440 * 2 ** ((sem[n[:-1]] + (int(n[-1]) - 4) * 12) / 12) * (1 + R.uniform(-.004, .004)); c.append((k, box(fq)))
        if i % 4 == 0: c.append((k, box([220, 164.8, 174.6, 220, 220, 174.6, 164.8, 220][i // 4 % 8], .5)))
Mx["lullaby"] = norm(rev(place(d, *c), 1.6, .45)[: int(d * SR)], .7)

lua = ["-- Создано tools/make_audio.py: имя = { файл, начало, конец } в секундах", "return {"]
for sheet, items in (("sfx", S), ("loops", {k: (v if k in ("sob", "keys", "breath", "chase") else seam(v)) for k, v in L.items()}), ("music", Mx)):
    buf, at = [], 0.0
    for k, x in items.items():
        if sheet == "sfx": n = min(len(x), int(.01 * SR)); x = x.copy(); x[-n:] *= np.linspace(1, 0, n)
        lua.append(f'\t{k} = {{ "{sheet}", {at:.4f}, {at + len(x) / SR:.4f} }},'); buf += [x, np.zeros(int(.25 * SR))]; at += len(x) / SR + int(.25 * SR) / SR
    pcm = (np.clip(np.concatenate(buf), -1, 1) * 32000).astype("<i2"); w = f"{HERE}/audio/{sheet}.wav"
    with wave.open(w, "wb") as o: o.setnchannels(1); o.setsampwidth(2); o.setframerate(SR); o.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "5", w[:-3] + "ogg"], check=True); os.remove(w); print(sheet, len(items), f"{at:.1f}s", os.path.getsize(w[:-3] + "ogg") // 1024, "KB")
open(f"{HERE}/src/shared/SoundMap.luau", "w").write("\n".join(lua + ["}", ""]))
