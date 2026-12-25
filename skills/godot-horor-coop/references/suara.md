# Suara

## Tembakan terasa telat atau terdengar dobel

Penyebab yang ditemukan, dan semuanya harus dibereskan:

1. Latensi keluaran. `[audio] driver/mix_rate=48000` dan `driver/output_latency=5` di `project.godot` menurunkannya dari 57 ke sekitar 21 ms di Linux (PipeWire). Cek dengan `AudioServer.get_output_latency()`.
2. Suara ayunan ditambah suara kena. Suara ayunan hanya diputar kalau tidak mengenai apa pun; tembok juga punya bunyi benturan sendiri.
3. File yang puncaknya terlambat atau berlapis dengan jeda. Lapisan harus mulai bersamaan.

Pengguna ingin bunyi "langsung cetak", bukan dua bunyi.

## Efek suara

`contoh/kos7/tools/make_sfx.py` memakai [earshot](https://github.com/Leonxlnx/earshot) (MIT, CPU saja, sekitar 350 MB, tanpa ffmpeg). Nama `earshot` di PyPI adalah proyek lain, jadi pasang dari GitHub di venv terpisah:

```bash
uv venv V && VIRTUAL_ENV=V uv pip install "earshot @ git+https://github.com/Leonxlnx/earshot"
```

Tanpa internet, `uv --offline` menolak sumber git walau ada di cache. Salin `~/.cache/uv/git-v2/checkouts/*/<commit>` ke folder lain, lalu pasang dari folder itu.

Hujan di atap seng (`rain/tin_roof`) terdengar benar. `rain/roof` terdengar seperti air keran.

### Ukur untuk speaker laptop

Bunyi berat tampak keras di angka biasa, padahal hampir hilang di speaker laptop. Ukur setiap bunyi penting sebelum memakainya:

```bash
uv run --with numpy python ~/.claude/skills/godot-horor-coop/contoh/ukur_suara.py FILE.wav
```

Bandingkan dua angka kerasnya. Kalau di speaker laptop turun lebih dari 3 dB, ganti atau tambah bahannya; bunyi serangan yang dipakai sekarang turun 0,2-1,9 dB. Menurunkan nada desingan hampir selalu membuatnya begitu: `whoosh/plank` -3 menjadi 98% di bawah 300 Hz, `whoosh/pipe` -5 96%, `whoosh/stick` -10 91%. Yang tetap di nada tengah: `whoosh/rope` 0, `whip/swish` -9, `golf/swing` -6. `whoosh/airy` dan `swish/fast` terlalu lambat memuncak.

### Bunyi serangan

Pengguna langsung mengenali kapak dan monster yang memakai satu desingan yang sama. Setiap kejadian punya bunyi sendiri. Resepnya di `contoh/matilampu/tools/make_sfx.py`:

| Kejadian | Bunyi |
|---|---|
| Senjata pemain meleset | `swing` |
| Senjata pemain kena tembok, di titik bidik saja | `bacok` |
| Senjata pemain kena monster | `tebas` |
| Monster meleset | `cakar` |
| Monster kena pemain | `pukul` |

Cek juga serangan yang tidak lewat jalur biasa: monster yang mengamuk (`_rampage()`) pernah memukul tanpa suara. Tesnya mencatat bunyi yang benar-benar diputar per kejadian; mulai mencatat sebelum monsternya boleh menyerang.

### Suara jumpscare

File jadi: `contoh/suara_kejut/`. `kaget` memakai jeritan, `sentak` tidak (yang datang ternyata orang), `terjang` untuk sosok yang berlari.

| | `kaget` lama | `kaget` baru |
|---|---|---|
| Energi di bawah 300 Hz | 80% | 8% |
| Puncak | 360 ms | sampel pertama |
| Detik pertama di speaker laptop | -14,9 dBFS | -5,8 dBFS |

- Yang lama telat karena jeritannya dibalik (`reverse=True`) dan memakai ruang `hall`. Jeritan earshot sendiri baru memuncak di 0,25-0,55 detik.
- `serentak()` di `make_sfx.py` memotong tiap lapisan sampai 70% puncaknya, menumpuk semuanya di sampel pertama, menahannya 1,2 detik, lalu meluruhkannya.
- Acuannya video kumpulan jumpscare yang ditunjukkan pengguna, hanya diukur: 60-90% energi di 300-2000 Hz, sampai ke puncak dalam 30-120 ms, 4-16 dB di atas 0,6 detik sebelumnya, bertahan 0,4-1,9 detik.
- Hentakannya terasa karena sekitarnya sunyi. Bunyi biasa di game memakai keras 0,16-0,2, kejutan 0,56-0,62.

## Dubbing bahasa Indonesia

- Gemini TTS (`gemini-3.8-flash-tts`) disukai pengguna. Suara model lokal dan edge-tts ditolak.
- Kunci API hanya lewat env `GEMINI_API_KEY`. Jangan ditulis ke file, log, atau balasan.
- Mengirim naskah ke layanan luar dan memakai jatah berbayar perlu izin pengguna.
- Rekam paling akhir, setelah hasil `uji-pemain.md` dibetulkan. Perbaikan alur hampir selalu mengubah kalimat.
- Kunci file = tokoh + md5 teks yang diucapkan. Kalimat yang teksnya berubah otomatis dianggap belum direkam, lalu game memakai gumaman.
- Nama pemain dibuang dari kalimat yang diucapkan. "kamu" dan "kalian" direkam sebagai dua kalimat.
- Lama subtitle mengikuti lama rekaman.

Urutan yang terbukti, kodenya di `contoh/dub_inti.py`:

1. Rekam sampai 50 kalimat satu tokoh dalam satu permintaan, tiap kalimat dengan arahan akting dan `<long pause>`. Jatah gratis `gemini-3.8-flash-tts` yang pernah berlaku: 3 permintaan per menit dan 10 per hari.
2. Simpan rekaman mentah sebelum memotong. Tulis filenya setelah data diterima, supaya jatah yang habis tidak meninggalkan file kosong.
3. Minta waktu tiap kalimat per bagian 35-70 detik yang dipotong di hening, dengan `gemini-3.5-flash`. Di rekaman empat menit jawabannya meleset satu sampai dua kalimat, dan semua klip sesudahnya ikut bergeser.
4. Geser batas potong ke jeda hening (`potong()`).
5. Transkrip tiap klip dalam permintaan sendiri. Beberapa klip sekaligus membuat model menggeser urutannya, dan hasil pengecekannya jadi salah. Pengecekan ini memakai `gemini-3.5-flash-lite`, satu permintaan per klip, jadi hitung juga jatahnya: satu kunci pernah habis di 500 permintaan per hari.
6. Rapikan tiap klip (`rapikan()`): buang napas di awal dan akhir, dan pendekkan hening di tengah jadi paling lama 1,2 detik. Tanpa ini teriakan terdengar 1-2 detik setelah subtitlenya.
7. Klip dengan kemiripan di bawah 0,85 atau selisih 4 huruf berturut-turut diperiksa ulang.

Sebelum dibandingkan, ubah angka jadi kata (`terbilang()`): transkripnya menulis 41 untuk "empat puluh satu". Jam seperti 00.10 sering salah dibaca, jadi tulis dengan kata di naskahnya.

Jatah harian yang habis tertulis `PerDay` di nama kuotanya. Kalau hanya mencari "per day", program menunggu dan mencoba terus.

Yang tetap lolos dari pengecekan dan harus dilihat sendiri: kalimat berangka yang bergeser satu, kalimat yang diucapkan dua kali, kata tambahan buatan model, dan tulisan "long pause" yang ikut dibaca.

Bot mencetak kalimat yang belum punya rekaman. Jalankan semua ending untuk mendapat daftar lengkapnya.
