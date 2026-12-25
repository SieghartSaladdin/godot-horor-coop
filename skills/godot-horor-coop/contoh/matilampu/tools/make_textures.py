#!/usr/bin/env python3
"""Pembuat tekstur Mati Lampu. Hanya butuh Pillow. Deterministik, mulus saat diulang.

Pakai: python3 tools/make_textures.py [folder keluaran]
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

N = 128
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "tex")


def clamp(v, a=0.0, b=1.0):
    return a if v < a else b if v > b else v


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def smooth(a, b, x):
    t = clamp((x - a) / (b - a))
    return t * t * (3 - 2 * t)


class Noise:
    """Value noise periodik: kisi `f` sel per lebar gambar, jadi selalu mulus di tepi."""

    def __init__(self, seed, size=N):
        self.seed, self.size, self.grids = seed, size, {}

    def _grid(self, fx, fy):
        k = (fx, fy)
        if k not in self.grids:
            r = random.Random(self.seed * 1000003 + fx * 1009 + fy)
            self.grids[k] = [[r.random() for _ in range(fx)] for _ in range(fy)]
        return self.grids[k]

    def at(self, x, y, fx, fy=None):
        fy = fy or fx
        g = self._grid(fx, fy)
        u, v = (x / self.size * fx) % fx, (y / self.size * fy) % fy
        i, j = int(u), int(v)
        a, b = u - i, v - j
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        i2, j2 = (i + 1) % fx, (j + 1) % fy
        return (g[j][i] * (1 - a) + g[j][i2] * a) * (1 - b) + (g[j2][i] * (1 - a) + g[j2][i2] * a) * b

    def fbm(self, x, y, f, oct_=4, fy=None):
        s, amp, tot = 0.0, 1.0, 0.0
        fy = fy or f
        for _ in range(oct_):
            s += self.at(x, y, f, fy) * amp
            tot += amp
            amp *= 0.5
            f, fy = f * 2, fy * 2
        return s / tot


def make(name, fn, size=N, mode="RGB", levels=40):
    im = Image.new(mode, (size, size))
    px = im.load()
    bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    for y in range(size):
        for x in range(size):
            c = fn(x, y)
            # Kuantisasi berdither: palet kasar khas PS1.
            d = (bayer[(y % 4) * 4 + x % 4] / 16 - 0.47) / levels
            rgb = [int(clamp(round((v + d) * levels) / levels) * 255) for v in c[:3]]
            px[x, y] = tuple(rgb) if mode == "RGB" else (*rgb, int(clamp(c[3]) * 255))
    im.save(os.path.join(OUT, name + ".png"))
    return im


def cracks(noise, x, y, f, width):
    """Garis tipis di garis tinggi noise = retakan."""
    return 1.0 - smooth(0.0, width, abs(noise.fbm(x, y, f, 3) - 0.5))


def grunge():
    n = Noise(1)

    def f(x, y):
        v = 0.9 + (n.fbm(x, y, 4) - 0.5) * 0.3 + (n.at(x, y, 64) - 0.5) * 0.1
        v -= smooth(0.62, 0.8, n.fbm(x, y, 3, 4) + 0.04) * 0.22
        v -= cracks(n, x + 40, y, 3, 0.012) * 0.12
        return (v, v * 0.99, v * 0.965)

    return f


def dinding_mess():
    n = Noise(2)
    atas, bawah = (0.70, 0.69, 0.60), (0.24, 0.34, 0.40)

    def f(x, y):
        # Gambar setinggi satu dinding: v=0 plafon, v=1 lantai. Cat dinas: krem di atas, biru abu di bawah.
        v = y / N
        low = v > 0.52
        c = mix(bawah if low else atas, tuple(k * 0.8 for k in (bawah if low else atas)), n.fbm(x, y, 3))
        if 0.505 < v < 0.535:
            c = (0.12, 0.13, 0.14)
        # Garis air bekas banjir: tepi gelap berombak setinggi lutut.
        air = 0.74 + (n.fbm(x, 0, 4, 2) - 0.5) * 0.08
        c = mix(c, (0.20, 0.19, 0.14), smooth(air, air + 0.03, v) * 0.55)
        c = mix(c, (0.10, 0.10, 0.08), (1 - smooth(0.0, 0.012, abs(v - air))) * 0.7)
        leleh = smooth(0.52, 0.75, n.fbm(x, y * 0.2, 10, 2)) * smooth(0.55, 0.0, v)
        c = mix(c, (0.30, 0.25, 0.16), leleh * 0.8)
        kelupas = smooth(0.66, 0.69, n.fbm(x + 17, y + 5, 5, 4))
        c = mix(c, (0.46, 0.45, 0.42), kelupas * 0.6)
        c = mix(c, (0.10, 0.10, 0.09), cracks(n, x, y, 2, 0.008) * 0.5 * smooth(0.45, 0.6, n.fbm(x + 60, y + 30, 4, 2)))
        g = 0.94 + n.at(x, y, 64) * 0.12
        return tuple(k * g for k in c)

    return f


def lantai_mess():
    n = Noise(3)
    r = random.Random(3)
    tint = [[r.uniform(0.88, 1.06) for _ in range(4)] for _ in range(4)]

    def f(x, y):
        s = N // 4
        i, j, u, v = x // s, y // s, x % s, y % s
        # Teraso: serpih batu acak di semen abu.
        c = tuple(k * tint[j][i] for k in (0.42, 0.42, 0.39))
        serpih = n.at(x, y, 42)
        c = mix(c, (0.66, 0.63, 0.55), smooth(0.74, 0.8, serpih) * 0.45)
        c = mix(c, (0.16, 0.18, 0.18), smooth(0.26, 0.2, serpih) * 0.5)
        if u == 0 or v == 0:
            c = (0.10, 0.10, 0.095)
        c = mix(c, (0.13, 0.12, 0.10), smooth(0.48, 0.78, n.fbm(x, y, 3, 5)) * 0.7)
        c = mix(c, (0.08, 0.08, 0.075), cracks(n, x, y, 3, 0.009) * 0.5 * smooth(0.45, 0.6, n.fbm(x + 60, y + 30, 4, 2)))
        g = 0.92 + n.at(x, y, 64) * 0.16
        return tuple(k * g for k in c)

    return f


def plafon():
    n = Noise(4)

    def f(x, y):
        c = mix((0.56, 0.52, 0.43), (0.47, 0.43, 0.34), n.fbm(x, y, 2, 4, 16))
        e = n.fbm(x, y, 2, 4)
        # Noda air: tengah cokelat muda, tepinya cincin gelap.
        c = mix(c, (0.40, 0.29, 0.15), smooth(0.54, 0.62, e) * 0.7)
        c = mix(c, (0.20, 0.13, 0.06), (1 - smooth(0.0, 0.022, abs(e - 0.555))) * 0.75)
        c = mix(c, (0.12, 0.12, 0.09), smooth(0.68, 0.8, e) * 0.8)
        u, v = x % 64, y % 64
        if u < 2 or v < 2:
            c = (0.17, 0.14, 0.10)
        elif (u - 6) % 26 == 0 and (v in (5, 61)):
            c = (0.15, 0.12, 0.09)
        g = 0.93 + n.at(x, y, 64) * 0.14
        return tuple(k * g for k in c)

    return f


def dinding_beton():
    n = Noise(5)
    r = random.Random(5)
    papan = [r.uniform(0.86, 1.06) for _ in range(8)]

    def f(x, y):
        # Beton cor: bekas papan bekisting mendatar, lubang baut, kerak kapur yang meleleh.
        j, v = y // 16, y % 16
        c = tuple(k * papan[j] for k in (0.50, 0.51, 0.49))
        c = mix(c, (0.36, 0.37, 0.36), n.fbm(x, y, 2, 4, 24) * 0.7)
        if v == 0:
            c = (0.21, 0.21, 0.20)
        elif v == 1:
            c = tuple(k * 1.1 for k in c)
        if math.hypot((x - 32) % 64 - 32, (y - 24) % 64 - 32) < 2.4:
            c = (0.09, 0.09, 0.085)
        leleh = n.fbm(x, y, 14, 2, 1)
        c = mix(c, (0.72, 0.72, 0.66), smooth(0.70, 0.84, leleh) * 0.55)
        c = mix(c, (0.10, 0.14, 0.10), smooth(0.62, 0.78, n.fbm(x + 44, y, 10, 2, 1)) * 0.55)
        c = mix(c, (0.25, 0.14, 0.08), smooth(0.72, 0.82, n.fbm(x + 31, y + 9, 6, 4, 2)) * 0.5)
        c = mix(c, (0.09, 0.09, 0.085), cracks(n, x, y, 2, 0.007) * 0.6)
        g = 0.92 + n.at(x, y, 64) * 0.16
        return tuple(k * g for k in c)

    return f


def lantai_beton():
    n = Noise(6)

    def f(x, y):
        e = n.fbm(x, y, 3, 5)
        c = mix((0.37, 0.38, 0.37), (0.22, 0.23, 0.23), e)
        basah = smooth(0.46, 0.53, n.fbm(x + 50, y, 2, 4))
        c = mix(c, (0.10, 0.12, 0.13), basah * 0.65)
        c = mix(c, (0.13, 0.16, 0.10), smooth(0.64, 0.80, n.fbm(x, y + 70, 3, 4)) * 0.45)
        c = mix(c, (0.07, 0.07, 0.07), cracks(n, x, y, 3, 0.010) * 0.8)
        g = 0.86 + n.at(x, y, 64) * 0.28
        return tuple(k * g for k in c)

    return f


def lumpur():
    """Dinding lembah: endapan berlapis, akar, dan serpih gerabah."""
    n = Noise(11)

    def f(x, y):
        wy = y + (n.fbm(x, y, 2, 3) - 0.5) * 34
        lapis = n.fbm(x * 0.5, wy, 2, 3, 12)
        c = mix((0.115, 0.105, 0.085), (0.36, 0.32, 0.25), lapis)
        c = mix(c, (0.17, 0.21, 0.16), smooth(0.50, 0.68, n.fbm(x + 20, y + 64, 3, 4)) * 0.7)
        d = abs(n.fbm(x + (n.fbm(x, y, 4, 2) - 0.5) * 30, y, 3, 2) - 0.5)
        c = mix(c, (0.40, 0.33, 0.23), (1 - smooth(0.0, 0.012, d)) * 0.7)
        c = mix(c, (0.52, 0.27, 0.17), smooth(0.83, 0.86, n.at(x, y, 13)) * 0.75)
        c = mix(c, (0.05, 0.055, 0.05), smooth(0.60, 0.76, n.fbm(x + 9, y + 90, 4, 4)) * 0.75)
        g = 0.86 + n.at(x, y, 64) * 0.28
        return tuple(k * g for k in c)

    return f


def genteng():
    n = Noise(12)
    r = random.Random(12)
    tint = [[r.uniform(0.7, 1.12) for _ in range(8)] for _ in range(8)]

    def f(x, y):
        i, j, u, v = x // 16, y // 16, x % 16, y % 16
        gelombang = 0.5 + 0.5 * math.cos((u - 5) / 16 * math.tau)
        c = tuple(k * tint[j][i] * (0.45 + 0.65 * gelombang) for k in (0.46, 0.24, 0.16))
        if v < 2:
            c = tuple(k * 0.35 for k in c)
        c = mix(c, (0.13, 0.17, 0.10), smooth(0.50, 0.70, n.fbm(x, y, 3, 5)) * 0.75)
        g = 0.88 + n.at(x, y, 64) * 0.24
        return tuple(k * g for k in c)

    return f


def daging():
    n = Noise(7)

    def f(x, y):
        wx = x + (n.fbm(x, y, 3, 3) - 0.5) * 40
        wy = y + (n.fbm(x + 64, y + 21, 3, 3) - 0.5) * 40
        serat = n.fbm(wx, wy, 4, 3, 24)
        c = mix((0.27, 0.045, 0.04), (0.58, 0.15, 0.12), serat)
        c = mix(c, (0.72, 0.46, 0.33), smooth(0.60, 0.72, n.fbm(wx, wy, 5, 3)) * 0.65)
        # Urat: garis tinggi noise yang dibengkokkan, inti ungu dan tepi terang.
        d = abs(n.fbm(wx, wy, 3, 2) - 0.5)
        c = mix(c, (0.62, 0.22, 0.20), (1 - smooth(0.012, 0.035, d)) * 0.6)
        c = mix(c, (0.16, 0.02, 0.07), (1 - smooth(0.0, 0.016, d)) * 0.9)
        c = mix(c, (0.09, 0.01, 0.015), smooth(0.62, 0.78, n.fbm(x + 9, y + 90, 4, 4)) * 0.8)
        kilap = smooth(0.80, 0.88, n.at(x, y, 32) * 0.55 + n.fbm(wx, wy, 8, 2) * 0.55)
        c = mix(c, (0.95, 0.72, 0.66), kilap * 0.6)
        return c

    return f


def tanah():
    n = Noise(8)
    r = random.Random(8)
    tint = [[r.uniform(0.72, 1.12) for _ in range(4)] for _ in range(8)]

    def f(x, y):
        j = y // 16
        xx = (x + (16 if j % 2 else 0)) % N
        i, u, v = xx // 32, xx % 32, y % 16
        c = tuple(k * tint[j][i] for k in (0.33, 0.30, 0.27))
        c = mix(c, (0.20, 0.20, 0.19), n.fbm(x, y, 4, 4) * 0.8)
        tepi = min(u, 31 - u, v, 15 - v)
        if tepi == 0:
            c = (0.075, 0.075, 0.055)
        elif tepi == 1:
            c = tuple(k * 0.85 for k in c)
        c = mix(c, (0.12, 0.17, 0.075), smooth(0.52, 0.68, n.fbm(x, y, 3, 5)) * (0.9 if tepi < 3 else 0.45))
        c = mix(c, (0.07, 0.075, 0.08), smooth(0.56, 0.62, n.fbm(x + 33, y + 71, 2, 4)) * 0.7)
        g = 0.85 + n.at(x, y, 64) * 0.3
        return tuple(k * g for k in c)

    return f


def kayu():
    n = Noise(9)
    r = random.Random(9)
    tint = [r.uniform(0.75, 1.1) for _ in range(4)]

    def f(x, y):
        i, u = x // 32, x % 32
        w = x + (n.fbm(x, y + i * 37, 4, 3, 2) - 0.5) * 14
        serat = n.fbm(w, y + i * 37, 32, 2, 2)
        c = mix((0.22, 0.13, 0.07), (0.46, 0.30, 0.17), serat)
        c = tuple(k * tint[i] for k in c)
        mata = math.hypot((u - 16) * 1.7, (y + i * 41) % N - 60)
        if mata < 11:
            c = mix(c, (0.13, 0.07, 0.035), 0.5 + 0.4 * math.sin(mata * 1.5))
        if u == 0:
            c = (0.06, 0.035, 0.02)
        elif u == 1:
            c = tuple(k * 1.2 for k in c)
        c = mix(c, (0.09, 0.07, 0.05), smooth(0.55, 0.8, n.fbm(x, y, 3, 4)) * 0.6)
        return c

    return f


def darah():
    """Atlas 2x2: cipratan, percikan berekor, genangan, tetes kecil. Putih; warna dari instance."""
    n = Noise(10, 128)
    r = random.Random(10)

    def ekor(cx, cy, k, jauh, tebal):
        out = []
        for _ in range(k):
            a, d = r.uniform(0, math.tau), r.uniform(jauh * 0.35, jauh)
            w = r.uniform(tebal * 0.35, tebal)
            for s in range(12):
                t = s / 11
                out.append((cx + math.cos(a) * d * t, cy + math.sin(a) * d * t, w * (1 - 0.75 * t)))
            out.append((cx + math.cos(a) * d, cy + math.sin(a) * d, w * r.uniform(0.7, 1.3)))
        return out

    def tetes(k, jauh, lo, hi):
        out = []
        for _ in range(k):
            a, d = r.uniform(0, math.tau), jauh * math.sqrt(r.random())
            out.append((64 + math.cos(a) * d, 64 + math.sin(a) * d, r.uniform(lo, hi)))
        return out

    sel = [
        [(64, 64, 24)] + ekor(64, 64, 16, 50, 6) + tetes(22, 55, 1.2, 3.5),
        [(40, 64, 13), (52, 62, 11)] + [(40 + t * 5.6, 64 + math.sin(t) * 3, 9 - t * 0.55) for t in range(14)]
        + ekor(48, 64, 9, 34, 4) + tetes(26, 54, 1.0, 3.0),
        [(64 + math.cos(a) * 15, 64 + math.sin(a) * 15, r.uniform(20, 32)) for a in (0, 0.9, 1.8, 2.7, 3.6, 4.5, 5.4)],
        tetes(34, 52, 1.5, 6.5),
    ]

    def f(x, y):
        cell = (y // 128) * 2 + x // 128
        u, v = x % 128, y % 128
        wx = u + (n.fbm(u, v, 8, 2) - 0.5) * 9
        wy = v + (n.fbm(u + 40, v + 80, 8, 2) - 0.5) * 9
        a = 0.0
        for cx, cy, w in sel[cell]:
            d = math.hypot(wx - cx, wy - cy)
            if d < w + 1:
                a = max(a, clamp(w + 0.5 - d))
        # Tepi sel wajib kosong supaya bercak tetangga tidak bocor.
        a *= smooth(0, 5, min(u, v, 127 - u, 127 - v))
        # Tebal di tengah, tipis di pinggir: kecerahan ikut mengalikan warna.
        k = 0.72 + 0.28 * n.fbm(u, v, 6, 3)
        return (k, k, k, a * (0.86 + 0.14 * n.fbm(u, v, 10, 2)))

    return f


def ikon():
    """Ikon game: lorong gelap dengan satu bulatan cahaya senter."""
    n = 256
    im = Image.new("RGB", (n, n))
    px = im.load()
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - 150, y - 112) / 78
            c = max(0.0, 1 - d ** 5) if d < 1 else 0.0
            ubin = 0.86 if (x // 32 + y // 32) % 2 else 1.0
            batas = 0.55 if 150 < y < 158 else 1.0
            px[x, y] = tuple(int(v * c * ubin * batas + g) for v, g in zip((255, 236, 190), (7, 9, 14)))
    g = ImageDraw.Draw(im)
    for w, warna in ((40, (20, 20, 22)), (30, (140, 32, 24))):
        g.line((18, 238, 92, 172), fill=warna, width=w)
    g.line((78, 185, 104, 161), fill=(36, 37, 40), width=54)
    im.save(os.path.join(OUT, "..", "ikon.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in ("grunge", "dinding_mess", "lantai_mess", "plafon", "dinding_beton", "lantai_beton", "daging", "lumpur", "genteng", "tanah", "kayu"):
        im = make(name, globals()[name]())
        if name == "grunge":
            px = list(im.convert("L").getdata())
            mean = sum(px) / len(px) / 255
            assert 0.80 < mean < 0.90, mean
    make("darah", darah(), 256, "RGBA", 64)
    print("tekstur ditulis ke", os.path.abspath(OUT))
    ikon()
