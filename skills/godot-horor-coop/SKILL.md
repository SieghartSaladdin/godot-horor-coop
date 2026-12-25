---
name: godot-horor-coop
description: Use when building, changing, testing, dubbing or exporting a Godot 4 first-person 3D game in GDScript, especially horror, co-op or self-hosted ENet multiplayer. Also for Indonesian requests such as "bikin game horror", "gelapnya kerasa", "jumpscare", "dubbing", "main bareng lewat Tailscale", and for symptoms such as low FPS on NVK or nouveau, photos from Xvfb that are slow or missing, "Cannot infer the type", story coroutines that keep running after a route change, voice clips that say the wrong line, props that float, or prompts and hints that appear before the story explains them.
---

# Game horor co-op di Godot

Hasil membuat dua game penuh: Kos Nomor 7 (first-person, 1-4 pemain, 12 ending, 358 kalimat bersuara), lalu Mati Lampu (berangkat dari salinannya, mulai tanpa senter, 299 kalimat bersuara). Isinya hanya hal yang pernah salah, angka yang pernah diukur, dan selera pengguna. Pengetahuan umum Godot tidak diulang di sini.

**Prinsip:** server memegang dunia dan cerita, bot membuktikan gamenya bisa tamat, foto membuktikan tampilannya, penguji membuktikan gamenya masuk akal. Yang tidak bisa dibuktikan ketiganya (seram, sulit, suara) dilaporkan sebagai belum dites manusia.

## Pilih mekanik dulu

**Game baru:**

1. Salin `contoh/MEKANIK.md` ke folder proyek. Centang yang sudah jelas diminta pengguna.
2. Tampilkan semua mekanik di chat: satu baris per kelompok, kode dan nama saja, yang tercentang ditandai. Beri tahu bahwa penjelasannya ada di `MEKANIK.md`. Minta balasan berupa kode, misalnya `A1 B D1`, `semua`, atau `semua kecuali D`.
3. Tunggu jawabannya sebelum menulis kode. Kalau pengguna sudah menyerahkan pilihannya ("bebas", "terserah"), pilih sendiri dan tunjukkan pilihannya.
4. Pasang yang disebut di "Butuh", tandai `(ikut KODE)` di barisnya, dan sebutkan ke pengguna.
5. Kalau kelompok I dan J tidak dipilih, tanyakan apa yang membuat pemain menang.

**Mengubah pilihan di proyek yang sudah punya `MEKANIK.md`:** ubah barisnya saja. Jangan menyalin ulang atau menampilkan seluruh daftar lagi, kecuali diminta. Saat sebuah mekanik dibuang, buang juga yang bertanda `(ikut ...)` kalau tidak ada lagi yang membutuhkannya.

**Aturan kalau bertabrakan:**

- Yang ditolak pengguna tidak pernah dipasang lagi diam-diam. Mekanik yang membutuhkannya ikut batal, dan pengguna diberi tahu.
- Centang mengalahkan "Selera pengguna" di bawah. Selera mengatur cara membuat mekanik yang dicentang. Yang disukai tapi tidak dicentang cukup ditawarkan dalam satu kalimat.
- Mekanik baru dari pengguna mendapat nomor berikutnya di kelompoknya, lengkap dengan "Butuh". Kalau artinya bisa dua, tanya dulu.

**Saat membangun:** hanya yang tercentang. Kalau berangkat dari salinan game lama, buang yang tidak dicentang sampai ke tombol, tulisan bantuan, gambarnya di layar, dan tesnya (misalnya `tests/sadis.*`). Setelah sebuah mekanik lulus tes, tambahkan `(jadi)` di ujung barisnya.

Fungsi, angka, dan jebakan tiap kode ada di `references/mekanik.md`.

## File contoh

`contoh/ruang_gelap/` adalah proyek Godot kecil yang langsung jalan: kamar gelap, senter di ujung lorong, tes otomatis, dan foto. Untuk game baru dari nol, salin folder itu ke folder proyek (jangan dijalankan di dalam folder skill):

| File | Isi |
|---|---|
| `mb.gd` | perakit mesh low poly, satu ruangan satu draw call. Tidak membuat tabrakan; `_kotak()` di `main.gd` membuat keduanya |
| `layar.gdshader` | piksel besar, dithering, luka di tepi layar. Butuh `baris` di `[shader_globals]` pada `project.godot` |
| `pemain.gd` | gerak, ambil dengan E, senter dengan F |
| `tests/cek.tscn` | muat semua skrip, keluar 1 kalau ada Parse Error |
| `tests/bot.gd` | menekan tombol asli, memotret, mengukur terang foto |
| `tests/diam.sh` | jalankan game di layar palsu |
| `tests/jalan.sh` | jalankan banyak bot sekaligus. Hanya menampilkan baris log yang diawali `[bot`, dan menambahkan opsi `--nama --tingkat --cepat --batas`. Scene-nya selalu `tests/bot.tscn` |

`contoh/ruang_sadis/` adalah lapisan di atas `ruang_gelap`: parang, monster lambat, darah, anggota badan putus, dan mayat lemas (A1, C1, D1-D3, E1). Rakit begini, lalu jalankan `res://tests/sadis.tscn`:

```bash
K=~/.claude/skills/godot-horor-coop/contoh; cp -r $K/ruang_gelap PROYEK && cp -r $K/ruang_sadis/. PROYEK/ && cp $K/kos7/{body,gore,senjata}.gd PROYEK/
```

`contoh/ruang_aki/` adalah permainan pendek yang bisa dimenangkan, tanpa anggota badan putus: ikuti panah ke senter, lalu gotong aki sambil dikejar monster yang lemah pada cahaya (A1, A5, C1, D1, E1, E8, I7, J4). Pakai ini sebagai awal kalau D2 dan D3 tidak dipilih. `hud.gd` di dalamnya berisi tulisan tujuan, tulisan E, ucapan, jeda, menang, dan kalah; tampilannya masih polos, jadi gambar ulang sesuai dunia gamenya. Tesnya `res://tests/uji.tscn`:

```bash
K=~/.claude/skills/godot-horor-coop/contoh; cp -r $K/ruang_gelap PROYEK && cp -r $K/ruang_sadis/{net.gd,sfx.gd,assets} PROYEK/ && cp -r $K/ruang_aki/. PROYEK/ && cp $K/kos7/{body,gore,senjata}.gd PROYEK/
```

`contoh/ruang_kaget/` adalah lapisan di atas `ruang_aki`: jumpscare yang mendekat dulu, satu dari musuh dan satu dari orang yang sedang dicari (F1, F3, F4, F6). Tesnya `res://tests/kaget.tscn`, dijalankan dengan `--fixed-fps 60`:

```bash
K=~/.claude/skills/godot-horor-coop/contoh; cp -r $K/ruang_gelap PROYEK && cp -r $K/ruang_sadis/{net.gd,assets} PROYEK/ && cp -r $K/ruang_aki/. PROYEK/ && cp -r $K/ruang_kaget/. PROYEK/ && cp $K/kos7/{gore,senjata}.gd $K/matilampu/{body.gd,layar.gdshader} PROYEK/ && mkdir -p PROYEK/assets/audio && cp $K/suara_kejut/{kaget,sentak}.wav PROYEK/assets/audio/
```

`contoh/matilampu/` dan `contoh/kos7/` berisi semua modul kedua game kecuali naskahnya. Tidak bisa dijalankan sendiri; ambil fungsi yang perlu lewat `references/mekanik.md`. Kalau ada di keduanya, pakai yang `matilampu/`: lebih baru dan bug main ramainya sudah dibetulkan. `contoh/dub_inti.py` adalah inti dubbing, `contoh/ukur_suara.py` mengukur bunyi untuk speaker laptop, dan `contoh/suara_kejut/` berisi tiga suara jumpscare siap pakai.

Baca `references/jumpscare.md` sebelum membuat atau mengubah kejutan apa pun. Baca `references/uji-pemain.md` setelah bot menamatkan semua ending, sebelum game diserahkan ke pengguna. Baca `references/suara.md` sebelum membuat efek suara atau dubbing. Baca `references/rilis.md` sebelum ekspor, memasang server, atau menjawab soal FPS dan driver.

## Memulai proyek baru dari game lama

1. Ganti `config/name` di `project.godot` lebih dulu. Nama ini menentukan folder `user://`, jadi nama yang sama membuat setelan dua game tercampur.
2. Ganti juga `VERSION`, nama file di `export_presets.cfg`, dan nama layanan server.
3. Kalau modul dikerjakan beberapa agent, tulis dulu satu file kontrak (nama kelas, fungsi, isi `W` dan `P`, arti tiap sinyal). Satu file hanya boleh dipegang satu agent.

## Cerita dan sinkronisasi

- Server menyimpan semua keadaan di dua Dictionary: `W` (dunia) dan `P` (pemain). Keduanya dikirim utuh dan reliable setiap berubah, jadi pemain yang menyusul cukup menerima `W` dan `P`. Gerak pemain 20 Hz, monster 15 Hz.
- Semua jeda cerita lewat `wait()` dan `until()` di `kos7/game.gd`. Coroutine dari jalur lama ditahan di dalam dua fungsi itu selamanya, jadi naskahnya tidak perlu pengecekan setelah tiap `await`.
- `wait()` harus selalu melepas minimal satu frame, juga saat adegan dilewati. Tanpa itu lingkaran cerita macet total.
- Titik ulang: hapus `Game`, rakit baru, lalu isi dari salinan `W`, `P`, `flags`, dan bekal tiap pemain.
- "Node not found: Main/Game" saat menyusul, mengulang, atau keluar tidak berbahaya. Kalau terus muncul sesudah itu, baru dicari.
- Batas waktu jaringan pakai waktu nyata: `create_timer(8.0, true, false, true)`. Kalau tidak, bot dengan `time_scale` 6 memutus sambungannya sendiri.

## Yang pernah salah di alur

| Kejadian | Aturan |
|---|---|
| Klik saat layar hitam membunyikan tebasan | Adegan mengunci semua input, dan klik yang ditahan tidak menembak setelah kunci lepas |
| Tokoh bersuara sebelum bertemu pemain | Celetukan tokoh hanya boleh setelah ia ikut pemain dan masih hidup |
| Pemain tidak tahu harus apa setelah mengambil senjata | Tiap langkah selesai harus mengganti tulisan tujuan |
| Benda cerita bisa diambil sebelum adegannya | Munculkan bendanya, atau buka pintunya, dari adegan itu |
| Pindah area membangunkan pemain yang jatuh secara cuma-cuma | Cerita menunggu semua pemain berdiri sebelum pindah area |
| Peluru nyasar membunuh tokoh pendamping dan mengubah jalur cerita | Selama ada musuh dalam 20 m, kurangi damage pemain ke pendamping dan jangan biarkan darahnya habis |
| Pemain terjebak kasur setinggi 20 cm | Perabot di bawah 35 cm tidak punya tabrakan |
| Petunjuk, tujuan, atau ucapan muncul sebelum sebabnya | Sebab dulu, baru akibat. Setiap petunjuk menyala di baris yang menyuruh dan padam di baris yang selesai. Pengguna sendiri yang menemukan ini, dua kali |
| Kapak yang baru diambil tidak tampak di tangan dan tetap ada di tempatnya | Gambar tangan lewat satu fungsi. Barang yang diambil harus hilang dari tempatnya |
| Teman keluar sambil membawa barang wajib | Jatuhkan bawaannya sebelum pemainnya dihapus |
| Boss tidak bisa dikalahkan karena sasarannya tertutup tiang | Tes bot harus benar-benar menembak sasaran, bukan memanggil fungsi menang |
| Pemain di lemari, tiruan yang mengikutinya mematung, dan monster melewatinya begitu saja. Pemain mengira gamenya bug | Semua tokoh di layar harus bereaksi ke monster, juga saat pemain bersembunyi (`_nearest()` tidak menghitung yang sembunyi). Kalau memang kebal, tunjukkan sebabnya: monster berhenti, menatapnya, lalu pergi |
| Pendamping terpisah dan terkunci di ruangan lain tanpa sebab, lalu pintunya terbuka sendiri | Siapa yang memisahkan, mengunci, dan membuka harus terlihat, terdengar, atau tertulis saat itu terjadi |

## Gelap dan senter

Terang rata-rata foto (0-255) di `contoh/ruang_gelap`, titik dan arah kamera sama:

| Energi ambient | Titik awal | Senter mati | Senter nyala | Kesan dari foto |
|---|---|---|---|---|
| 0,25 (Kos Nomor 7 sebelum digelapkan) | 29,7 | 37,6 | 68,9 | semua terbaca, senter tidak terasa perlu |
| 0,12 | 17,7 | 23,0 | 58,6 | |
| 0,08 | 12,9 | 17,0 | 54,6 | siluet dinding, pintu, dan perabot terbaca; cahaya di ujung lorong jadi tujuan |
| 0,06 | 10,3 | 13,6 | 52,3 | batas |
| 0,03 | 5,5 | 7,2 | 48,2 | hampir hitam |

Mulai dari terang foto sekitar 13 di titik awal, bukan dari angka ambient: warna dinding, warna ambient, dan kabut ikut menentukan. Belum ada manusia yang mengujinya di layar asli, jadi minta pengguna mencoba bagian ini lebih dulu.

Angka yang dipakai Mati Lampu, game penuh yang mulai tanpa senter: ambient 0,075-0,10 di dalam dan 0,16 di luar, dengan mata yang terbiasa gelap dalam 5 detik (A5). Terang foto di sepanjang jalan menuju senter 4-18 tanpa senter, 35-69 dengan senter. Senternya lebih lebar dan rata: angle 46, angle attenuation 0,9, energy 4,8. Pengguna sudah memainkannya sebentar dan tidak berkomentar soal gelapnya.

Kos Nomor 7 lalu digelapkan menyusul, padahal banyak lampunya menyala: ambient 0,115 di kos, 0,085 dan 0,095 di dua area lain, dan semua lampu ruangan dikali 0,42 (`REDUP` di `kos7/level.gd`). Terang fotonya turun dari 10-32 ke 5-25 tanpa senter, dan 23-67 dengan senter. Di game yang lampunya menyala, ambient saja tidak cukup. Satu angka `TERANG` mengatur semuanya kalau pemain mengeluh.

- Isi `fog_light_color` dengan warna hampir hitam, misalnya `Color(0.02, 0.025, 0.035)`. Warna bawaan Godot menaikkan foto titik awal dari 10,3 ke 53,1 dan merusak gelapnya.
- Turunkan ambient, bukan exposure: exposure ikut meredupkan senter dan lampu.
- Senter: `SpotLight3D` range 20, angle 40, angle attenuation 2,6, attenuation 0,45, energy 6, berbayangan. Benda yang bisa diambil punya cahaya kecil sendiri: energy 0,35, range 0,9 m. Cahaya itu juga penunjuk jalan.
- Letakkan tangan dan senjata di lapis visual sendiri. Keluarkan lapis itu dari `light_cull_mask` dan `shadow_caster_mask` senter; `light_cull_mask` saja masih menyisakan bayangan tangan di dinding.
- Status "punya senter" per pemain masuk `P`, supaya ikut terkirim ke yang menyusul dan ikut kembali saat mengulang bab.

## Tes

- Cek semua skrip sebelum tes apa pun, sekitar 4 detik. `--import` saja tidak cukup: ia melewatkan error di file tanpa `class_name`. `--check-only -s` salah menolak autoload. `cek.tscn` tidak menangkap pemakaian anggota kelas yang sudah dihapus; itu baru terlihat saat tesnya dijalankan.

```bash
godot --headless --path . --import && godot --headless --path . res://tests/cek.tscn
```

- Penyebab tersering: `:=` dari Dictionary tanpa tipe. Tulis tipenya: `var at: Vector3 = players[id].global_position`.
- "Lambda capture was freed": lambda memegang objek yang lalu dihapus. Simpan objeknya di Array atau Dictionary, lalu cek `is_instance_valid()` di dalamnya.
- Tes jangan memakai setelan pemain: `export XDG_DATA_HOME=<folder sementara>`.
- Foto hanya lewat `tests/diam.sh`, tidak pernah membuka jendela di layar pengguna. `--headless` tidak menggambar apa pun. `--windowed` wajib kalau game layar penuh sejak awal. Simpan foto di luar proyek supaya Godot tidak mengimpornya.
- FPS di layar palsu bukan FPS asli. Mengukur FPS perlu layar pengguna, jadi minta izin dulu.
- Pakai dua jenis bot. Bot cerita boleh pindah tempat langsung dan menamatkan semua ending pada `time_scale` 6. Bot jalan kaki (`kos7/tests/kaki.gd`) berjalan ke setiap benda dan mengecek sinar interaksinya kena; `time_scale` 4 dengan `physics_ticks_per_second` 240.
- Tombol di tes: `Input.parse_input_event` dengan `InputEventKey`. `Input.action_press` tidak pernah sampai ke `_unhandled_input`. Isi `keycode` dan `physical_keycode`, karena aksi bawaan seperti `ui_cancel` hanya cocok lewat `keycode`. Kejadian dibaca sekali per frame gambar, jadi kalau langkah fisika dinaikkan, tunggu lebih banyak langkah (9 pada 180 per detik).
- Gerak mouse memakai `screen_relative`, di game dan di tes. `relative` ikut berubah menurut ukuran jendela begitu `stretch/mode` dipakai.
- Bot tidak pernah bertanya apakah sesuatu masuk akal. Setelah semua bot lulus, jalankan empat peran di `references/uji-pemain.md`. Di Mati Lampu hasilnya 86 masalah yang lolos dari semua bot.
- Tes `melayang` dan `tulisan` di `contoh/matilampu/tests/` memeriksa benda melayang dan tulisan yang tertutup. Jalankan setiap kali peta berubah.
- Bot ramai yang macet belum tentu bug game: pernah bot-nya sibuk melawan monster dan tidak pernah masuk lift. Cek dulu apa yang dikerjakan bot.
- Jalankan bot per bab dan per ending secara paralel. Selain tamat, cek: menyusul di tengah, keluar di tengah, semua jatuh, ulang dari tiap bab, pindah jalur di tiap bab, dan log klien.

## Selera pengguna

Hasil komentar langsung selama kedua game. Pakai sebagai titik awal, bukan pengganti bertanya.

- **Jumpscare harus punya maksud.** Orang yang sedang dicari, atau musuh yang sesudahnya harus dihadapi. Muncul, berteriak, lalu hilang disebut murahan.
- **Mendekat dulu, baru kamera ditarik.** Sunyi, langkah yang makin cepat di belakang pemain, sampai di sebelahnya, lalu suara keras dan wajah yang memenuhi layar di frame yang sama. Semua pemain ikut melihatnya. Dikejar monster biasa tidak menarik kamera. Urutan lengkap dan yang ditolak: `references/jumpscare.md`.
- **Sosok yang terlihat lalu hilang tanpa suara** disukai: pemain menunggu kaget yang tidak datang.
- **Ada bagian tanpa senjata:** mengecoh dan sembunyi di lemari.
- **Mati berarti selesai.** Tidak ada respawn. Teman bisa menolong dalam batas waktu; kalau gagal, bad ending. Normal dan Hard mengulang dari awal bab, Hardcore dari nol.
- **Tokoh yang bertanya harus bisa dijawab.** Kalau ramai, pakai suara terbanyak. Semua adegan bisa dilewati, juga lewat voting.
- **UI jangan generik.** Yang disukai: UI berupa benda dari dunia gamenya, misalnya rak kunci untuk menu, radio untuk setelan, strip obat untuk darah. **Tiap game punya UI sendiri:** UI game kedua yang masih mengikuti Kos Nomor 7 diminta diganti seluruhnya.
- **Gambar dikunci di 360 baris,** tanpa pilihan resolusi di menu. Pilihan sampai setinggi layar pernah dipasang atas permintaan pengguna, lalu dihapus lagi: di 1080 bentuk low poly-nya terlalu jelas dan horornya hilang. FPS diketik bebas dengan tombol Terapkan dan Maks, awalnya 60; pilihan tetap 30/60/Bebas ditolak. Teks tetap tajam karena digambar di atas shader.
- **Tidak ada yang terlihat asal taruh.** Benda melayang, model yang kurang lengkap, dan petunjuk yang salah urutan langsung dikomentari.
- **Jangan membocorkan cerita** di chat, rencana kerja, nama file, tombol, atau foto. Di game pertama pengguna ingin mengalaminya sendiri.
