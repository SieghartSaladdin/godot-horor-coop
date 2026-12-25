"""Ukur bunyi pendek: letak puncak, sebaran nada, dan keras yang tersisa di speaker laptop.
Pakai: uv run --with numpy python ukur_suara.py kaget.wav swing.wav     (WAV PCM 16 bit)"""
import sys, wave
import numpy as np

POTONG = 200  # Hz. shortcut: tebakan batas speaker laptop, ganti kalau speakernya pernah diukur

for f in sys.argv[1:]:
    with wave.open(f) as h:
        assert h.getsampwidth() == 2, f"{f}: bukan 16 bit"
        sr = h.getframerate()
        w = np.frombuffer(h.readframes(h.getnframes()), "<i2").reshape(-1, h.getnchannels()).mean(1) / 32768
    F, fr = np.fft.rfft(w), np.fft.rfftfreq(len(w), 1 / sr)
    X = np.abs(F) ** 2
    pita = lambda a, z: round(100 * X[(fr >= a) & (fr < z)].sum() / max(X.sum(), 1e-12))
    k = sr // 20
    rms = lambda x: np.sqrt(np.convolve(x ** 2, np.ones(k) / k, "valid"))
    db = lambda x: round(20 * np.log10(max(x, 1e-6)), 1)
    F[fr < POTONG] = 0
    laptop = np.fft.irfft(F, len(w))
    n = sr // 100
    puncak = int(np.argmax([np.sqrt((w[i:i + n] ** 2).mean()) for i in range(0, len(w) - n, n)])) * 10
    print(f"{f.rsplit('/', 1)[-1]:14s} {len(w) / sr:.2f} dtk | puncak di {puncak} ms | <300 Hz {pita(0, 300)}%, 300-2000 {pita(300, 2000)}%, >2000 {pita(2000, 1e9)}% | keras {db(rms(w).max())} dBFS, di speaker laptop {db(rms(laptop).max())}")
