"""Efek suara dari earshot (MIT, https://github.com/Leonxlnx/earshot) ke assets/audio/*.wav.

    uv venv V && VIRTUAL_ENV=V uv pip install "earshot @ git+https://github.com/Leonxlnx/earshot"
    V/bin/python tools/make_sfx.py [nama ...]

Kerasnya mengikuti file yang digantikan, jadi jalankan setelah make_audio.py. Suara yang tidak ada di RESEP
(musik kejar-kejaran, suasana, senandung, gumaman, antarmuka) tetap dari make_audio.py.
"""
import json, os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import soundfile as sf
import soxr

AUDIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
SR = 32000


def l(sound, at=0.0, pitch=0, gain=0, **k):
    return {"sound": sound, "at": at, "pitch": pitch, "gain": gain, **k}


# nama: (lama maksimum, ruang, lapisan)
RESEP = {
    "pistol": (1.25, "room", [l("shot/pistol"), l("gunshot/rifle", 0.0, -2, -8)]),
    "shotgun": (2.2, "hall", [l("shot/heavy", 0, -2), l("gunshot/rifle", 0.0, -6, -4), l("boom/short", 0, 0, -6)]),
    "reload": (0.75, "dry", [l("gun/reload")]),
    "swing": (0.4, "dry", [l("swing/heavy", 0, 1), l("whip/swish", 0, -9, -5)]),
    "cakar": (0.4, "dry", [l("whoosh/rope", 0, 0), l("whoosh/plank", 0.08, -3, -8), l("step/mud", 0.16, -2, -8, seed=6)]),
    "bacok": (0.55, "room", [l("knife/chop", 0, -6), l("hammer/drop", 0, -3, -5), l("punch/body", 0, -7, -5)]),
    "pukul": (0.45, "dry", [l("hit/punch", 0, -4, -3), l("hit/slap", 0, -5, 4, lowpass=2600), l("punch/body", 0, 0, -2), l("step/mud", 0, 0, -4, seed=7)]),
    "tebas": (0.5, "dry", [l("knife/slice", 0, -3), l("punch/body", 0.03, -2, -3), l("step/mud", 0.05, 1, -4), l("knife/chop", 0, -5, 0), l("hit/slap", 0, -4, 2, lowpass=2600)]),
    "daging0": (0.5, "dry", [l("punch/body", 0, -3), l("step/mud", 0.01, 0, -1, seed=1), l("egg/crack", 0.02, -6, -8)]),
    "daging1": (0.5, "dry", [l("punch/body", 0, -5, seed=2), l("step/mud", 0.0, 3, 0, seed=2)]),
    "daging2": (0.5, "dry", [l("hit/slap", 0, -6), l("step/mud", 0.01, -3, 0, seed=3), l("egg/crack", 0.0, -9, -7, seed=3)]),
    "putus": (0.95, "room", [l("knife/chop", 0, -5), l("knuckles/crack", 0.02, -6, 0), l("step/mud", 0.08, -4, -1), l("step/mud", 0.33, -7, -5, seed=4)]),
    "hancur": (1.7, "room", [l("punch/body", 0, -8), l("egg/crack", 0, -9, -2), l("step/mud", 0.02, -8, 0), l("step/mud", 0.15, 0, -5, scatter={"rate": 14, "rate_to": 3, "dur": 1.1, "pitch": 5, "gain": 9})]),
    "hantam": (1.8, "hall", [l("impact/slam", 0, -8), l("boom/short", 0, -3, -2), l("break/rock", 0.03, -7, -9)]),
    "pintu": (1.9, "room", [l("lock/latch", 0, -2, -3), l("door/creak", 0.1, -4), l("door/knock", 1.65, -8, -6)]),
    "terkunci": (0.5, "room", [l("lock/latch", 0, -3), l("lock/latch", 0.14, -5, -2, seed=2), l("door/knock", 0.15, -7, -4)]),
    "gedor": (1.7, "room", [l("impact/slam", t, -2 - i % 2, -g, seed=i) for i, (t, g) in enumerate([(0, 0), (0.27, 2), (0.52, 0), (0.95, 1)])] + [l("door/knock", t, -9, -3, seed=i) for i, t in enumerate([0, 0.27, 0.52, 0.95])]),
    "ketuk": (1.3, "room", [l("knock/door", 0, -2)]),
    "kunci": (0.6, "dry", [l("keys/jingle", 0, -2)]),
    "kertas": (0.7, "dry", [l("page/turn")]),
    "kaset": (0.9, "dry", [l("switch/panel", 0, -4), l("switch/small", 0.3, -6, -4), l("drill/electric", 0.35, -14, -20, lowpass=1500)]),
    "listrik": (3.5, "hall", [l("switch/industrial"), l("fly/buzz", 0.5, -12, -9, lowpass=2000, fade_out=1.0)]),
    "lift": (4.45, "room", [l("gate/metal", 0, -4, -3), l("garage_door/open", 0.7, -5)]),
    "katup": (3.0, "room", [l("door/creak", 0, 4), l("door/creak", 0.7, 2, -2, seed=2), l("spray_can/spray", 1.2, -9, -3)]),
    "guntur": (6.5, "dry", [l("thunder/crack", 0, -2)]),
    "geram0": (2.4, "room", [l("lion/roar", 0, -9, 0, lowpass=3000), l("snore/person", 0.1, -10, -4), l("pig/oink", 0.4, -14, -6)]),
    "geram1": (2.2, "room", [l("yawn/person", 0, -9, 0, lowpass=3000), l("snore/person", 0.05, -7, -2)]),
    "geram2": (2.6, "room", [l("cat/hiss", 0, -8, -4), l("lion/roar", 0.05, -4, 0, lowpass=4500), l("pig/oink", 0.3, -8, -8)]),
    "jerit": (1.9, "hall", [l("scream/person", 0, -4, 0, lowpass=6500), l("scream/person", 0, -11, -3, reverse=True, seed=2), l("lion/roar", 0.05, 1, -7)]),
    "simpul": (5.5, "cathedral", [l("lion/roar", 0, -13), l("scream/person", 0.5, -15, -5), l("cow/moo", 0.3, -12, -4), l("step/mud", 0.2, -9, -9, scatter={"rate": 5, "dur": 3.5, "pitch": 4, "gain": 6})]),
    "terjang": (0.5, "dry", [l("whoosh/heavy", 0, 3, -2), l("step/mud", 0.0, 0, 0, seed=11), l("step/mud", 0.1, 1, 1, seed=12), l("step/mud", 0.2, 2, 2, seed=13), l("step/mud", 0.29, 3, 3, seed=14)]),
    # Jumpscare: (suara, nada, dB). Nada tengah dan tinggi di depan, karena bas hampir hilang di speaker laptop.
    "kaget": (2.3, "serentak", [("scream/person", 4, 0), ("scream/person", -3, -2), ("tyres/screech", 2, -6), ("braam/brass", 5, -2), ("hit/crit", 0, 1), ("brake_drum/hit", -5, -1), ("break/glass", -4, -4), ("crash/bright", -3, -8)]),
    # Yang mengagetkan ternyata orang: hentakannya sama keras, tanpa jeritan.
    "sentak": (2.0, "serentak", [("tyres/screech", 2, -3), ("braam/brass", 5, 0), ("hit/crit", 0, 1), ("brake_drum/hit", -5, -1), ("break/glass", -4, -5), ("crash/bright", -3, -6)]),
    "sakit0": (0.6, "dry", [l("hurt/thud"), l("gasp/breath", 0.05, -4, -2)]),
    "sakit1": (0.6, "dry", [l("punch/body", 0, -1), l("gasp/breath", 0.06, -5, -2, seed=2)]),
    **{f"langkah{i}": (0.3, "dry", [l("step/concrete", 0, -3, 0, seed=i + 1)]) for i in range(3)},
    **{f"becek{i}": (0.4, "dry", [l("step/mud", 0, 2, 0, seed=i + 5), l("step/concrete", 0, -5, -8, seed=i)]) for i in range(2)},
    # rain/roof bergemericik seperti air keran; atap seng yang paling mirip hujan deras di mess.
    "loop_hujan": (None, "dry", [("rain/tin_roof", 0), ("rain/tent", -4), ("rain/leaves", -9)]),
    "loop_api": (None, "dry", [("fire/large", 0)]),
}


# Suara benturan harus berbunyi tepat saat kejadiannya, jadi awalannya yang pelan dibuang.
TAJAM = ("swing", "cakar", "reload", "terkunci", "sakit", "langkah", "becek", "gedor", "ketuk")
# Satu hentakan: mulai tepat di puncaknya, lalu meluruh. (tetapan luruh dalam detik, sisa ekornya)
HENTAK = {"pistol": (0.05, 0.2), "shotgun": (0.09, 0.28), "tebas": (0.06, 0.22), "daging": (0.05, 0.22), "bacok": (0.07, 0.25), "pukul": (0.05, 0.2), "putus": (0.12, 0.45), "hancur": (0.14, 0.5), "hantam": (0.18, 0.4)}
KERAS = {"pistol": 0.42, "shotgun": 0.46, "kaget": 0.62, "sentak": 0.56, "terjang": 0.15, "cakar": 0.16, "bacok": 0.2, "pukul": 0.19}   # lebih keras dari ini puncaknya rata dan hentakannya hilang


def terkeras(w, sr):
    """RMS 50 milidetik paling keras: ukuran keras yang sama untuk letupan dan suara panjang."""
    n = max(1, sr // 20)
    return np.sqrt(np.convolve(w ** 2, np.ones(n) / n, "same").max())


def earshot(perintah, f):
    p = subprocess.run([os.path.join(os.path.dirname(sys.executable), "earshot"), "make", *perintah, "-o", f, "--mono", "--threads", "2"], capture_output=True, text=True)
    if p.returncode or not os.path.exists(f):
        raise RuntimeError((p.stderr or p.stdout).strip()[-300:])
    w, sr = sf.read(f, always_2d=True)
    return soxr.resample(w.mean(1), sr, SR)


def putaran(lapisan, d, lama=16, silang=2):
    """Campur beberapa loop, lalu silangkan ujung dengan awalnya supaya sambungannya tidak terdengar."""
    n, s = lama * SR, silang * SR
    w = np.zeros(n + s)
    for i, (suara, db) in enumerate(lapisan):
        x = earshot(["--sound", suara], f"{d}/{i}.wav")
        w += np.resize(x / np.sqrt((x ** 2).mean()), n + s) * 10 ** (db / 20)
    t = np.linspace(0, np.pi / 2, s)
    w[:s] = w[:s] * np.sin(t) + w[n:] * np.cos(t)
    return w[:n]


def serentak(lapisan, maks, d):
    """Tiap lapisan dipotong sampai bagian kerasnya, jadi semuanya pecah bersamaan di sampel pertama lalu ditahan."""
    n, k = int(maks * SR), SR // 50
    w = np.zeros(n)
    for i, (suara, nada, db) in enumerate(lapisan):
        json.dump({"name": f"l{i}", "says": suara, "space": "dry", "layers": [l(suara, 0, nada)]}, open(f"{d}/{i}.json", "w"))
        x = earshot(["--recipe", f"{d}/{i}.json"], f"{d}/{i}.wav")
        e = np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "same"))
        x = x[np.argmax(e > e.max() * 0.7):][:n]
        w[: len(x)] += x / e.max() * 10 ** (db / 20)
    # Diratakan supaya keras sejak awal sampai 1,2 detik, bukan cuma di satu puncak.
    e = np.sqrt(np.convolve(w ** 2, np.ones(k * 3) / (k * 3), "same"))
    w /= np.maximum(e, e.max() * 0.08) ** 0.75
    t = np.arange(n) / SR
    return w * np.minimum(1, np.exp(-(t - 1.2) / 0.28))


def buat(nama):
    maks, ruang, lapisan = RESEP[nama]
    keluar = os.path.join(AUDIO, nama + ".wav")
    acuan, sr0 = sf.read(keluar) if os.path.exists(keluar) else (np.full(SR, 0.09), SR)
    try:
        with tempfile.TemporaryDirectory() as d:
            if maks is None:
                w = putaran(lapisan, d)
            elif ruang == "serentak":
                w = serentak(lapisan, maks, d)
            else:
                json.dump({"name": nama, "says": nama, "space": ruang, "layers": lapisan}, open(d + "/r.json", "w"))
                w = earshot(["--recipe", d + "/r.json"], d + "/a.wav")
    except RuntimeError as e:
        return f"GAGAL {nama}: {e}"
    if maks is not None:
        mulai = np.argmax(np.abs(w) > np.abs(w).max() * (0.45 if nama in ("swing", "cakar") else 0.15 if nama.startswith(TAJAM) else 0.02))
        hentak = HENTAK.get(nama.rstrip("0123456789"))
        if hentak:
            n = SR // 200
            e = np.sqrt(np.convolve(w ** 2, np.ones(n) / n, "same"))
            mulai = np.argmax(e > e.max() * 0.8)
            t = np.maximum(0, np.arange(len(w)) - mulai) / SR
            w = w * (hentak[1] + (1 - hentak[1]) * np.exp(-t / hentak[0]))
        w = w[max(0, mulai - SR // 500):][: int(maks * SR)].copy()
        w[: SR // 500] *= np.linspace(0, 1, SR // 500)
        n = min(len(w) // 4, SR // 4)
        w[-n:] *= np.linspace(1, 0, n) ** 2
    sasaran = KERAS.get(nama, terkeras(acuan, sr0))
    w *= sasaran / terkeras(w, SR)
    for _ in range(6):   # letupan: puncaknya dibulatkan halus, bukan dikecilkan semuanya
        if np.abs(w).max() <= 0.97:
            break
        w = 0.97 * np.tanh(w / 0.97)
        w *= min(sasaran / terkeras(w, SR), 1.6)
    w *= min(1.0, 0.97 / np.abs(w).max())
    sf.write(keluar, w, SR, subtype="PCM_16")
    return f"{nama}: {len(w) / SR:.2f} dtk, puncak {np.abs(w).max():.2f}, keras {terkeras(w, SR):.3f} (acuan {terkeras(acuan, sr0):.3f})"


if __name__ == "__main__":
    with ThreadPoolExecutor(5) as p:
        for h in p.map(buat, sys.argv[1:] or RESEP):
            print(h, flush=True)
