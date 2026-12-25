"""Bagian inti dubbing Gemini TTS yang sudah teruji: rekam banyak kalimat sekali minta, cari waktunya, potong di hening, periksa.

Bukan program jadi. Sediakan sendiri daftar kalimat [(tokoh, teks, gaya, teks berakting)], PEMERAN, dan alur simpannya.
Kunci API hanya dari env GEMINI_API_KEY. Butuh numpy dan soundfile (pakai uv venv).
"""
import base64, io, json, os, re, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import soundfile as sf

API = "https://generativelanguage.googleapis.com/v1beta/"
PEMERAN = {"TOKOH": ("id-id-storyteller-1", 1)}   # tokoh: (suara, banyak permintaan)


def polos(t):
    return re.sub(r"[^a-z0-9]", "", re.sub(r"<[^>]*>", "", t).lower())


def panggil(alamat, isi, tunggu):
    r = urllib.request.Request(API + alamat, json.dumps(isi).encode(), {"x-goog-api-key": os.environ["GEMINI_API_KEY"], "Content-Type": "application/json"})
    for coba in range(8):
        jeda = 15
        try:
            return json.load(urllib.request.urlopen(r, timeout=tunggu))
        except urllib.error.HTTPError as e:
            pesan = e.read().decode()[:1500]
            # Jatah harian tertulis "PerDay" di nama kuotanya, jauh di belakang pesan; dipotong 400 huruf ia tidak terbaca.
            if e.code in (400, 401, 403, 404) or "PerDay" in pesan or "per day" in pesan:
                raise SystemExit(f"{e.code} {pesan[:400]}")
            jeda = 46 if e.code == 429 else 15
        except OSError as e:
            pesan = repr(e)
        print("  ulang:", pesan[:160], flush=True)
        time.sleep(jeda)
    raise SystemExit("gagal terus: " + pesan[:400])


def rekam(isi):
    teks = [{"type": "text", "text": v + " <long pause>", "annotations": [{"type": "speech_metadata", "style": g}]} for _, _, g, v in isi]
    d = panggil("interactions", {"model": "gemini-3.8-flash-tts", "store": False, "input": [{"type": "user_input", "content": teks}],
                                 "response_format": {"type": "audio"}, "generation_config": {"speech_config": [{"voice": PEMERAN[isi[0][0]][0]}]}}, 400)
    return base64.b64decode([c for s in d["steps"] for c in s.get("content", []) if c.get("type") == "audio"][-1]["data"])


def mp3(w, sr):
    b = io.BytesIO()
    sf.write(b, w, sr, format="MP3")
    return {"inline_data": {"mime_type": "audio/mp3", "data": base64.b64encode(b.getvalue()).decode()}}


def tanya(model, bagian, skema, tunggu=120):
    d = panggil(f"models/{model}:generateContent", {"contents": [{"parts": bagian}], "generationConfig": {
        "temperature": 0, "responseMimeType": "application/json", "responseSchema": skema}}, tunggu)
    return json.loads("".join(p.get("text", "") for p in d["candidates"][0]["content"]["parts"]))


def ucapan(w, sr, ambang=0.006):
    """[[mulai, selesai]] tiap potongan suara yang dipisah hening lebih dari 0,3 detik."""
    n = sr // 100
    e = np.sqrt(np.convolve((w[: len(w) // n * n].reshape(-1, n) ** 2).mean(1), np.ones(3) / 3, "same")) >= ambang
    P = []
    for i in np.flatnonzero(e):
        if P and i - P[-1][1] <= 30:
            P[-1][1] = i
        else:
            P.append([i, i])
    return [(a / 100, b / 100 + 0.01) for a, b in P if b - a >= 4]


def waktu(w, sr, teks):
    """[mulai, selesai] tiap kalimat menurut Gemini, dirapikan di potong(). Ditanyakan per 35-70 detik: di rekaman
    empat menit jawabannya meleset satu-dua kalimat dan klipnya bergeser."""
    P, batas = ucapan(w, sr), [0.0]
    while len(w) / sr - batas[-1] > 70:
        s = batas[-1]
        jeda = [(b[0] - a[1], (a[1] + b[0]) / 2) for a, b in zip(P, P[1:]) if s + 35 < (a[1] + b[0]) / 2 < s + 70]
        batas.append(max(jeda)[1])
    batas.append(len(w) / sr)
    daftar = "\n".join(f"{i + 1}. {t}" for i, t in enumerate(teks))
    bentuk = {"type": "ARRAY", "items": {"type": "OBJECT", "properties": {k: {"type": "NUMBER"} for k in ("line", "start", "end")}, "required": ["line", "start", "end"]}}

    def satu(ab):
        a, b = ab
        soal = f"This {b - a:.1f} second clip is one part of a longer recording in which an Indonesian voice actor reads the numbered lines below in order. The clip holds one contiguous run of those lines; the others are not in it. For every line you actually hear, return its number and the time in seconds from the start of the clip when its first word starts and when its last word ends (one decimal).\n"
        return [(int(x["line"]), a + x["start"], a + x["end"]) for x in tanya("gemini-3.5-flash", [mp3(w[int(a * sr):int(b * sr)], sr), {"text": soal + daftar}], bentuk)]

    W = {}
    with ThreadPoolExecutor(3) as p:
        for i, a, b in sum(p.map(satu, zip(batas, batas[1:])), []):
            W[i] = (min(a, W[i][0]), max(b, W[i][1])) if i in W else (a, b)
    hilang = [i for i in range(1, len(teks) + 1) if i not in W]
    if hilang:
        print("  tidak terdengar:", [teks[i - 1] for i in hilang], flush=True)
    for i in hilang:    # taruh di antara tetangganya, sisanya urusan potong()
        a = W[i - 1][1] if i - 1 in W else 0.0
        W[i] = (a, min([W[j][0] for j in W if j > i], default=len(w) / sr))
    return [W[i] for i in range(1, len(teks) + 1)]


def bobot(v):
    """Perkiraan lama ucapan dari jumlah huruf, tanda baca, dan perintah suara."""
    t = re.sub(r"<[^>]*>", "", v)
    s = 0.35 + len(re.sub(r"\W", "", t)) * 0.062 + 0.35 * len(re.findall(r"[.!?,](?=\s)", t))
    return s + sum({"short pause": 0.5, "long pause": 1.1}.get(g, 0.7) for g in re.findall(r"<([^>]*)>", v))


def potong(w, sr, akting, W):
    """Pilih jeda hening pemisah kalimat yang paling cocok dengan perkiraan waktu, panjang kalimat, dan lama jedanya."""
    P = ucapan(w, sr)
    N, M = len(akting), len(P)
    B = [bobot(v) for v in akting]
    skala = (P[-1][1] - 0.9 * N) / sum(B)
    skor, asal = np.full((N + 1, M + 1), 1e18), np.zeros((N + 1, M + 1), int)
    skor[0, 0] = 0
    for i in range(1, N + 1):
        for j in range(i, M - (N - i) + 1) if i < N else [M]:
            jeda = P[j][0] - P[j - 1][1] if j < M else 0
            for k in range(i - 1, j):
                a, b = P[k][0], P[j - 1][1]
                if skor[i - 1, k] > 1e17 or b - a > 4 * B[i - 1] * skala + 3:
                    continue
                s = skor[i - 1, k] + abs(a - W[i - 1][0]) + abs(b - W[i - 1][1]) + 4 * np.log((b - a) / (B[i - 1] * skala)) ** 2 - 1.5 * min(jeda, 1.5)
                if s < skor[i, j]:
                    skor[i, j], asal[i, j] = s, k
    batas = [M]
    for i in range(N, 0, -1):
        batas.append(asal[i, batas[-1]])
    batas.reverse()
    return [(P[a][0], P[b - 1][1]) for a, b in zip(batas, batas[1:])]


SATUAN = "nol satu dua tiga empat lima enam tujuh delapan sembilan sepuluh sebelas".split()


def terbilang(n):
    if n < 12:
        return SATUAN[n]
    if n < 20:
        return SATUAN[n - 10] + "belas"
    return SATUAN[n // 10] + "puluh" + (SATUAN[n % 10] if n % 10 else "") if n < 100 else str(n)


def polos_dengar(t):
    t = re.sub(r"\d+", lambda m: terbilang(int(m.group())), t)    # transkripnya menulis 41, naskahnya empat puluh satu
    return polos(t).replace("enggak", "nggak").replace("udah", "sudah").replace("ssudah", "sudah")


def rapikan(w, sr):
    """Buang napas pelan sebelum dan sesudah ucapan, dan pendekkan hening di tengah jadi paling lama 1,2 detik.
    Tanpa ini teriakan peringatan baru terdengar 1-2 detik setelah subtitlenya muncul."""
    P, n = [], sr // 100
    for a, b in ucapan(w, sr, 0.004):
        P.append((max(0, int((a - 0.06) * sr)), min(len(w), int((b + 0.12) * sr))))
    if not P:
        return w
    keras = lambda ab: np.sqrt((w[ab[0]:ab[1]] ** 2).mean())
    batas = 0.15 * max(map(keras, P))
    while len(P) > 1 and keras(P[0]) < batas:
        P.pop(0)
    while len(P) > 1 and keras(P[-1]) < batas:
        P.pop()
    # Di dalam potongan pertama pun ucapannya bisa didahului napas panjang.
    a, b = P[0]
    e = np.sqrt((w[a:a + (b - a) // n * n].reshape(-1, n) ** 2).mean(1))
    P[0] = (a + max(0, int(np.argmax(e > 0.12 * e.max())) - 12) * n, b)
    hasil = [w[P[0][0]:P[0][1]]]
    for (_, z), (a, b) in zip(P, P[1:]):
        lama = min(a - z, int(1.2 * sr))
        hasil += [w[z:z + lama // 2], w[a - (lama - lama // 2):a], w[a:b]] if a > z else [w[z:b]]
    return np.concatenate(hasil)


def periksa(f):
    """Transkrip satu klip per permintaan: beberapa klip sekaligus membuat model menggeser urutannya."""
    w, sr = sf.read(f)
    return tanya("gemini-3.5-flash-lite", [{"text": "Transcribe this Indonesian audio clip exactly as spoken. Do not complete cut-off words."}, mp3(w, sr)], {"type": "STRING"}, 40)


def simpan(w, sr, path):
    w = rapikan(w, sr)
    n = min(len(w), sr // 50)
    w[:n] *= np.linspace(0, 1, n)
    w[-n:] *= np.linspace(1, 0, n)
    keras = np.sqrt((w[np.abs(w) > 0.01] ** 2).mean())
    w *= min((0.13 / keras) ** 0.65, 0.8 / np.abs(w).max())   # samakan sebagian saja: bisikan tetap lebih pelan dari teriakan
    sf.write(path, w, sr)
