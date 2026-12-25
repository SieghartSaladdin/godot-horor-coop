"""Sintesis semua suara game ke assets/audio/*.wav (Python murni, tanpa numpy).

    python3 tools/make_audio.py [nama ...]

Tanpa nama, semua file ditulis ulang, termasuk yang sudah diganti hasil make_sfx.py."""
import array, math, os, random, sys, wave
from math import sin, exp, pi, tanh
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rnd = random.Random(7)
TAU = 2 * pi

def buf(t): return [0.0] * int(SR * t)
def noise(t): return [rnd.uniform(-1, 1) for _ in range(int(SR * t))]
def lp(x, f):
    a = 1 - exp(-TAU * f / SR); y = 0.0; o = []
    for v in x: y += a * (v - y); o.append(y)
    return o
def hp(x, f):
    l = lp(x, f); return [a - b for a, b in zip(x, l)]
def bp(x, lo, hi): return lp(hp(x, lo), hi)
def env(x, a, d):
    n = max(1, int(a * SR))
    return [v * (min(1.0, i / n)) * exp(-max(0, i - n) / (d * SR)) for i, v in enumerate(x)]
def mix(*parts):
    """parts: (samples, gain, offset detik)"""
    n = max(int(o * SR) + len(s) for s, g, o in parts); out = [0.0] * n
    for s, g, o in parts:
        k = int(o * SR)
        for i, v in enumerate(s): out[k + i] += v * g
    return out
def tone(f0, f1, t, shape=1.0):
    o = []; ph = 0.0; n = int(SR * t)
    for i in range(n):
        k = (i / n) ** shape; ph += TAU * (f0 + (f1 - f0) * k) / SR; o.append(sin(ph))
    return o
def saw(f0, f1, t, wob=0.0, wr=6.0):
    o = []; ph = 0.0; n = int(SR * t)
    for i in range(n):
        f = f0 + (f1 - f0) * i / n; f *= 1 + wob * sin(TAU * wr * i / SR)
        ph = (ph + f / SR) % 1.0; o.append(2 * ph - 1)
    return o
def drive(x, g): return [tanh(v * g) for v in x]
def reverb(x, t=1.2, wet=0.35):
    x = x + [0.0] * int(SR * t); out = [0.0] * len(x)
    for d in (0.0297, 0.0371, 0.0411, 0.0437):
        n = int(d * SR); g = 10 ** (-3 * d / t); b = [0.0] * n; p = 0; l = 0.0
        for i, v in enumerate(x):
            y = b[p]; l += 0.45 * (y - l); b[p] = v + l * g; p = (p + 1) % n; out[i] += y * 0.25
    n = int(0.005 * SR); b = [0.0] * n; p = 0
    for i, v in enumerate(out):
        y = b[p] - 0.7 * v; b[p] = v + 0.7 * y; p = (p + 1) % n; out[i] = y
    return [a + wet * b for a, b in zip(x, out)]
def loopify(x, t):
    """Potong jadi loop mulus: ekor di-crossfade ke awal."""
    n = int(SR * t); k = len(x) - n
    for i in range(k):
        a = i / k; x[i] = x[i] * a + x[n + i] * (1 - a)
    return x[:n]
def save(name, x, peak=0.9):
    if sys.argv[1:] and name not in sys.argv[1:]: return
    m = max(1e-6, max(abs(v) for v in x)); g = peak / m
    f = min(200, len(x) // 4)
    a = array.array("h", (int(max(-1, min(1, v * g)) * 32000) for v in x))
    if not name.startswith("loop_"):
        for i in range(f): a[-1 - i] = int(a[-1 - i] * i / f)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.tobytes())

# ---------- senjata ----------
save("pistol", reverb(drive(mix((env(noise(.35), .0005, .035), 1.2, 0), (env(tone(190, 45, .3, .4), .001, .07), 1.4, 0), (env(hp(noise(.08), 3000), .0003, .01), .8, 0)), 2.2), .9, .3))
save("shotgun", reverb(drive(mix((env(lp(noise(.7), 3800), .0005, .09), 1.6, 0), (env(tone(130, 28, .6, .4), .001, .16), 1.8, 0), (env(hp(noise(.1), 2500), .0003, .02), .8, 0)), 2.6), 1.5, .4))
click = env(bp(noise(.05), 1500, 6000), .0003, .006)
save("click", click, .4)
save("reload", mix((click, 1, 0), (env(bp(noise(.12), 700, 3000), .01, .03), .6, .25), (click, 1.2, .5), (env(tone(300, 180, .06), .001, .015), .6, .5)), .5)
save("swing", env(bp([v * sin(pi * i / (SR * .22)) for i, v in enumerate(noise(.22))], 500, 2600), .03, .09), .45)
save("tebas", mix((env(bp(noise(.2), 900, 5000), .001, .03), 1, 0), (env(lp(noise(.25), 700), .002, .06), 2, .015)), .8)

# ---------- daging & darah ----------
def squish(t, f, seedn=7):
    base = lp(noise(t), f); o = base
    for _ in range(seedn):
        p = rnd.uniform(0, t * .6); q = env(bp(noise(.07), rnd.uniform(200, 500), rnd.uniform(900, 2200)), .004, .018); o = mix((o, 1, 0), (q, rnd.uniform(1, 2.5), p))
    return env(o, .002, t * .3)
for i in range(3): save(f"daging{i}", squish(.35, 500 + 200 * i), .75)
crack = lambda: env(bp(noise(.05), 1200, 5000), .0003, .006)
save("putus", mix((squish(.7, 700, 14), 1, .02), (crack(), 1.5, 0), (crack(), 1.2, .05), (crack(), 1, .08), (env(tone(120, 50, .2), .002, .05), .8, 0)), .9)
save("hancur", reverb(mix((squish(1.1, 900, 26), 1.3, 0), (env(tone(90, 30, .5), .002, .12), 1.6, 0), (crack(), 1.4, .02), (crack(), 1.4, .1), (crack(), 1, .16)), .6, .2), .95)
save("tetes", env(tone(900, 1700, .06), .002, .015), .25)

# ---------- monster ----------
def growl(t, f, rough):
    a = saw(f, f * .7, t, .12, 23); b = saw(f * 1.48, f * .9, t, .2, 31); n = lp(noise(t), 1200)
    x = [(p * .6 + q * .5) * (1 + rough * z) for p, q, z in zip(a, b, n)]
    x = drive(bp(x, 90, 900), 3); return [v * sin(pi * min(1, i / len(x))) ** .6 for i, v in enumerate(x)]
save("geram0", reverb(growl(1.3, 62, 2.0), .8, .3), .75)
save("geram1", reverb(growl(1.0, 84, 2.6), .8, .3), .75)
save("geram2", reverb(growl(1.7, 48, 1.6), .8, .3), .75)
sc = drive(mix((saw(420, 760, .5, .18, 37), 1, 0), (saw(633, 980, .5, .22, 29), .8, 0), (hp(noise(.5), 1500), .7, 0)), 2)
save("jerit", reverb([v * min(1, i / 300) * exp(-max(0, i - 7000) / 2600) for i, v in enumerate(sc)], 1.1, .4), .85)
st = mix(*[(env(saw(f, f * 1.03, 1.4, .02, 11), .004, .5), .5, 0) for f in (233, 247, 262, 698, 740, 1480)], (env(tone(70, 35, 1), .002, .3), 2, 0), (env(noise(.2), .001, .04), 1, 0))
save("kaget", reverb(drive(st, 1.4), 1.6, .5), .95)
save("simpul", reverb(mix((growl(3.2, 31, 1.4), 1, 0), (growl(3.0, 46, 1.2), .6, .1), ([a * .25 * sin(pi * i / (SR * 3)) for i, a in enumerate(saw(196, 174, 3, .03, 5))], .5, .1)), 2, .5), .95)
save("hantam", reverb(drive(mix((env(tone(80, 22, .8, .5), .002, .22), 2, 0), (squish(.6, 600, 10), .8, .02)), 2), .8, .3), .95)
save("sakit0", env(bp(mix((saw(170, 120, .3, .05, 14), 1, 0), (noise(.3), .4, 0)), 200, 1600), .01, .1), .55)
save("sakit1", env(bp(mix((saw(190, 110, .4, .06, 12), 1, 0), (noise(.4), .5, 0)), 200, 1400), .01, .13), .55)

# ---------- lingkungan ----------
for i in range(3): save(f"langkah{i}", mix((env(lp(noise(.12), 500 + 90 * i), .002, .025), 1, 0), (env(bp(noise(.06), 900, 2600), .001, .012), .25, .015)), .35)
for i in range(2): save(f"becek{i}", mix((env(lp(noise(.12), 500), .002, .025), 1, 0), (squish(.16, 900, 4), .7, .01)), .4)
cr = [v * (.5 + .5 * sin(TAU * (7 + 9 * i / SR) * i / SR)) for i, v in enumerate(bp(saw(95, 210, .9, .1, 17), 400, 2400))]
save("pintu", reverb(mix((env(cr, .05, .5), .7, 0), (env(lp(noise(.2), 400), .002, .05), 1.4, .75)), .7, .3), .6)
save("terkunci", mix((click, 1, 0), (env(lp(noise(.1), 600), .001, .02), 1.3, .02), (click, .8, .13), (env(lp(noise(.1), 600), .001, .02), 1.1, .15)), .6)
kn = lambda: env(mix((lp(noise(.15), 420), 1.5, 0), (tone(150, 90, .15), 1, 0)), .001, .035)
save("ketuk", reverb(mix((kn(), 1, 0), (kn(), .9, .28), (kn(), 1, .56)), .6, .25), .7)
save("gedor", reverb(drive(mix((kn(), 1.6, 0), (kn(), 1.8, .3), (kn(), 2, .52)), 2), .8, .3), .9)
save("ambil", mix((env(tone(520, 540, .1), .002, .03), .6, 0), (env(tone(780, 800, .16), .002, .05), .6, .07), (click, .3, 0)), .35)
hum50 = [sin(TAU * 50 * i / SR) + .6 * sin(TAU * 100 * i / SR) + .4 * sin(TAU * 150 * i / SR) for i in range(int(SR * 2.2))]
save("listrik", reverb(mix((env(tone(60, 30, .5), .001, .12), 2, 0), (env(noise(.1), .001, .02), 1, 0), ([v * min(1, i / 9000) * exp(-i / 22000) for i, v in enumerate(hum50)], .5, .1)), 1.2, .4), .85)
save("katup", reverb(mix(*[(env(bp(saw(300 + 30 * k, 520, .35, .15, 13), 500, 3500), .04, .12), .7, k * .35) for k in range(4)], (env(tone(80, 40, .4), .002, .1), 2, 1.4)), 1.2, .4), .7)
lift = [v * min(1, i / 8000) * min(1, (3.4 * SR - i) / 9000) for i, v in enumerate(mix((lp(saw(52, 47, 3.4, .02, 3), 500), 1.2, 0), (lp(noise(3.4), 300), .8, 0)))]
save("lift", reverb(mix((lift, 1, 0), (kn(), 1.5, 0), (kn(), 2, 3.3)), 1, .3), .8)
beat = lambda g: env(tone(62, 38, .22), .004, .06)
save("jantung", mix((beat(1), 1, 0), (beat(1), .75, .24)), .8)
save("interkom", mix((env(tone(880, 880, .12), .002, .2), .5, 0), (env(tone(660, 660, .2), .002, .2), .5, .14), (bp(noise(.4), 900, 3000), .15, 0)), .4)
save("kaset", mix((click, 1.2, 0), (env(lp(noise(.1), 800), .001, .02), 1, .02), (hp(noise(.8), 3000), .06, .1)), .5)
save("guntur", reverb([v * min(1, i / 1500) * exp(-i / (SR * 1.3)) * (1 + .7 * sin(TAU * 3.1 * i / SR) * sin(TAU * 1.7 * i / SR)) for i, v in enumerate(lp(lp(noise(4), 190), 260))], 1.5, .4), .9)
save("kertas", env(bp([v * abs(sin(i / 900.0)) for i, v in enumerate(noise(.35))], 1800, 7000), .02, .12), .3)

# ---------- loop suasana ----------
def drone(t, partials, nz, nf, extra=.8):
    n = int(SR * (t + extra)); f1 = lp(noise(t + extra), nf); o = [0.0] * n
    ps = [(round(f * t) / t, g, round(r * t) / t if r * t > .5 else 1 / t, rnd.uniform(0, TAU)) for f, g, r in partials]
    for i in range(n):
        s = i / SR; v = f1[i] * nz
        for f, g, r, p in ps: v += g * sin(TAU * f * s + p) * (.6 + .4 * sin(TAU * r * s + p))
        o[i] = v
    return loopify(o, t)
save("loop_atas", drone(12, [(41, .5, .1), (61.5, .3, .17), (82.4, .15, .08), (311, .02, .25), (329, .02, .17)], 1.6, 180), .55)
save("loop_galeri", drone(12, [(36, .6, .08), (50, .35, .33), (100, .2, .5), (150, .08, .25), (587, .015, .17), (622, .015, .08)], 1.8, 240), .6)
d = drone(8, [(29, .7, .25), (43.6, .5, .125), (58, .3, .5), (87, .1, .25)], 1.6, 140)
for k in range(8):
    for j, g in ((0, 1.0), (.26, .7)):
        b = beat(1); o = int((k + j) * SR)
        for i, v in enumerate(b): d[(o + i) % len(d)] += v * g * .9
save("loop_dasar", d, .7)
save("loop_hujan", loopify(mix((hp(lp(noise(7), 5200), 500), .7, 0), (lp(noise(7), 300), .8, 0)), 6), .5)
fire = mix((lp(noise(6.5), 420), 1.2, 0), (bp(noise(6.5), 300, 1500), .25, 0), *[(env(bp(noise(.04), 1200, 6000), .0003, .006), rnd.uniform(.4, 1.5), rnd.uniform(0, 6)) for _ in range(90)])
save("loop_api", loopify(fire[:int(SR * 6.5)], 6), .7)

# ---------- lagu tirakatan ----------
MEL = [(0, 1), (3, 1), (7, 2), (5, 1), (3, 1), (2, 2), (0, 1), (2, 1), (3, 2), (2, 1), (-2, 1), (0, 3)]
def hz(st): return 293.66 * 2 ** (st / 12)
def senandung():
    o = []; ph = 0.0; f = hz(0); br = lp(noise(20), 2500); amp = 0.0
    for st, b in MEL:
        n = int(b * .62 * SR)
        for i in range(n):
            f += (hz(st) - f) * .0006; ph += TAU * f * (1 + .007 * sin(TAU * 5.1 * len(o) / SR)) / SR
            a = min(1, i / 1800) * min(1, (n - i) / 2600); amp += (a - amp) * .002
            o.append(amp * (sin(ph) + .28 * sin(2 * ph) + .1 * sin(3 * ph)) + br[len(o) % len(br)] * .04 * amp)
    return o
save("senandung", reverb(senandung(), 1.6, .5), .6)
def pluck(f, t, g=1): return [g * exp(-i / (SR * t * .3)) * (sin(TAU * f * i / SR) + .5 * sin(TAU * 2 * f * i / SR) * exp(-i / 5000) + .25 * sin(TAU * 3.01 * f * i / SR) * exp(-i / 2500)) for i in range(int(SR * t))]
def pad(fs, t): return [sum(sin(TAU * f * i / SR + j) + .4 * sin(TAU * f * 1.004 * i / SR) for j, f in enumerate(fs)) * min(1, i / (SR * 1.2)) * min(1, (t * SR - i) / (SR * 1.2)) for i in range(int(SR * t))]
parts = []; T = 0.0
for rep in range(2):
    for st_, b in MEL:
        parts.append((pluck(hz(st_), 2.2), .8, T))
        if rep: parts.append((pluck(hz(st_ + 12), 1.8), .3, T + .02))
        T += b * .75
T = 0
for ch in ((0, 3, 7), (-4, 0, 3), (-2, 2, 5), (0, 3, 7)) * 2:
    parts.append((pad([hz(c) / 2 for c in ch], 3.7), .16, T)); T += 3.19
save("akhir", reverb(mix(*parts), 2.2, .5), .75)

# ---------- suara karakter (suku kata formant) ----------
V = {"a": (800, 1250, 2600), "i": (310, 2250, 2900), "u": (330, 820, 2300), "e": (480, 1850, 2500), "o": (500, 920, 2400)}
def syl(f0, v, t, bend, form=1.0, breath=.05, onset="n"):
    F = [f * form for f in V[v]]; n = int(SR * t); H = int(4500 / f0)
    amps = [sum(g * exp(-((k * f0 - f) / w) ** 2) for f, g, w in zip(F, (1, .55, .25), (130, 190, 260))) + .02 / k for k in range(1, H + 1)]
    o = []; ph = 0.0
    for i in range(n):
        x = i / n; ph += TAU * f0 * (1 + bend * (x - .3) + .012 * sin(TAU * 5.5 * i / SR)) / SR
        a = min(1, x * 9) * min(1, (1 - x) * 4)
        o.append(a * (sum(g * sin((k + 1) * ph) for k, g in enumerate(amps)) + rnd.uniform(-1, 1) * breath))
    if onset == "t": o = mix((env(hp(noise(.03), 2500), .001, .008), .5, 0), (o, 1, .02))
    elif onset == "s": o = mix((env(hp(noise(.07), 3800), .02, .02), .3, 0), (o, 1, .06))
    return o
SY = [("a", "n", .16), ("i", "t", .12), ("u", "n", .15), ("e", "s", .13), ("o", "t", .15), ("a", "s", .2)]
for i, (v, c, t) in enumerate(SY):
    b = rnd.uniform(-.12, .12)
    save(f"wulan{i}", syl(218 * rnd.uniform(.94, 1.08), v, t, b, 1.12, .06, c), .5)
    w = syl(104 * rnd.uniform(.94, 1.06), v, t * 1.25, b, .92, .08, c)
    save(f"darmo{i}", drive(bp(mix((w, 1, 0), (noise(len(w) / SR), .06, 0)), 500, 2300), 3.5), .5)
    y = syl(142 * rnd.uniform(.94, 1.06), v, t * 1.1, b, 1.0, .05, c)
    save(f"kantor{i}", bp(mix((y, 1, 0), (hp(noise(len(y) / SR), 2500), .07, 0)), 260, 3200), .5)
    g = mix((syl(71 * rnd.uniform(.94, 1.06), v, t * 2.4, -.2, .8, .15, c), 1, 0), (syl(216, v, t * 2.2, -.2, 1.1, .1, c), .3, .03))
    save(f"warga_{i}", reverb(g, .9, .5), .6)
# ---------- telepon, genset, kaca, rantai, jeriken ----------
def bel(t, f=1.0):
    """Bel telepon engkol: dua mangkuk logam dipukul bergantian 20 kali per detik."""
    o = [0.0] * int(SR * (t + .5))
    for k in range(int(t * 20)):
        a = (1180, 1475)[k % 2] * f
        d = env(mix((tone(a, a, .22), 1, 0), (tone(a * 2.76, a * 2.76, .22), .45, 0), (tone(a * 5.4, a * 5.4, .12), .2, 0), (hp(noise(.004), 3000), .6, 0)), .0005, .07)
        at = int(k / 20 * SR)
        for i, v in enumerate(d):
            if at + i < len(o): o[at + i] += v
    return o
save("telepon", reverb(mix((bel(.85), 1, 0), (bel(.85), 1, 1.25)), .9, .3), .75)
def mesin(t, f0, f1):
    o = []; ph = 0.0; n = int(SR * t)
    for i in range(n):
        ph += (f0 + (f1 - f0) * min(1, i / n * 1.6)) / SR
        o.append(exp(-(ph % 1.0) * 7) * (1 if int(ph) % 4 else 1.35))
    return drive(mix((lp(o, 900), 1.5, 0), (bp([a * b for a, b in zip(noise(t), o)], 300, 2400), .8, 0)), 1.8)
tarik = env(bp(saw(140, 420, .32, .1, 30), 300, 2600), .1, .12)
nyala = mesin(4.2, 9, 27)
nyala = [v * min(1, i / 9000) * min(1, (len(nyala) - i) / 30000) for i, v in enumerate(nyala)]
save("genset", reverb(mix((tarik, .7, 0), (env(mesin(.5, 8, 5), .02, .2), .8, .25), (tarik, .8, .95), (nyala, 1, 1.2)), .8, .25), .85)
def pecahan(n, lama):
    parts = []
    for _ in range(n):
        f = rnd.uniform(2200, 7200)
        parts.append((env(mix((tone(f, f * .995, .16), 1, 0), (tone(f * 1.51, f * 1.51, .1), .4, 0)), .0004, rnd.uniform(.01, .05)), rnd.uniform(.15, .7), rnd.random() ** 2 * lama))
    return parts
save("kaca", reverb(mix((env(hp(noise(.3), 2400), .0005, .05), 1.6, 0), (env(tone(170, 70, .2), .001, .04), .7, 0), *pecahan(46, .9)), .7, .25), .75)
def denting(f, t, d): return env(mix((tone(f, f, t), 1, 0), (tone(f * 2.63, f * 2.63, t), .6, 0), (tone(f * 4.9, f * 4.9, t * .6), .35, 0)), .0005, d)
save("putus_rantai", reverb(mix((denting(610, .8, .14), 1.4, 0), (env(noise(.12), .0005, .02), 1, 0), *[(denting(rnd.uniform(1100, 2600), .2, .03), rnd.uniform(.25, .7), .3 + rnd.random() * .75) for _ in range(26)]), .9, .3), .85)
gluk = mix(*[(env(tone(190 + 40 * k, 330 + 60 * k, .12), .01, .04), .5 - .1 * k, .1 + .13 * k) for k in range(4)])
save("jeriken", mix((env(bp(noise(.25), 90, 900), .001, .05), 1.6, 0), (denting(240, .3, .05), .5, 0), (gluk, .7, .05)), .55)
# UI: tuas pemutus arus, dan mesin telex mengetik satu baris.
save("saklar", mix((env(tone(210, 80, .12), .0005, .03), 1.2, 0), (env(noise(.08), .0004, .012), 1, 0), (denting(980, .2, .03), .35, .004), (env(bp(noise(.12), 300, 2200), .0005, .02), .7, .055)), .7)
save("ketik", mix(*[(env(mix((bp(noise(.03), 900, 5200), 1, 0), (tone(330, 240, .03), .5, 0)), .0004, .006), rnd.uniform(.55, 1), i * .046 + rnd.random() * .008) for i in range(13)]), .35)
# ---------- musik kejaran ----------
T = 60 / 152 * 16
drum = env(mix((tone(95, 38, .3, .4), 1.6, 0), (lp(noise(.3), 900), .5, 0)), .001, .07)
tick = env(hp(noise(.05), 4000), .0005, .01)
bed = [0.0] * int(SR * T)
def put(x, at, g):
    o = int(at * SR)
    for i, v in enumerate(x): bed[(o + i) % len(bed)] += v * g
B = T / 16
for b in range(16):
    put(drum, b * B, 1.0 if b % 4 == 0 else .6)
    if b % 4 == 3: put(drum, (b + .5) * B, .75)
    for q in range(4): put(tick, (b + q / 4) * B, .12 + .1 * (q == 2))
for b in range(32):
    f = 73.4 if b % 16 < 12 else 77.8
    put(env(lp(saw(f, f * .985, B * .45), 700), .004, .09), b * B / 2, .55)
for f, g in ((587, .05), (622, .05), (880, .03), (932, .03)):
    fq = round(f * T) / T
    for i in range(len(bed)): bed[i] += g * sin(TAU * fq * i / SR) * (.55 + .45 * sin(TAU * round(9 * T) / T * i / SR)) * (.4 + .6 * i / len(bed))
save("loop_kejar", drive(bed, 1.3), .75)
print("ok", len(os.listdir(OUT)), "file")
