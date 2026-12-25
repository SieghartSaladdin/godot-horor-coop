# Jumpscare

Mati Lampu mencoba beberapa versi. Versi 1.2 (sosok langsung menerjang, suara keras, wajah memenuhi layar) lulus semua tes, lalu ditolak pengguna: "bukan sekedar baaaa tapi harus ada maksud dan tujuan". Versi 1.3 memakai urutan di bawah, dan pengguna yang biasanya tahan jumpscare kaget sungguhan.

Yang ia puji kemungkinan besar hanya satu adegan: `sentak`, wajah orang biasa, tokoh yang sedang dicari. Ia baru memainkan sekitar 2,5 menit pertama. Kejutan dengan jeritan dan musuh belum pernah dinilai manusia, jadi mulai dari jenis yang sudah terbukti.

## Urutan yang diterima

1. **Alasan.** Yang mengagetkan adalah orang yang sedang dicari pemain, atau musuh yang sesudahnya benar-benar harus dihadapi. Tulis alasannya satu kalimat sebelum menulis kodenya. Tidak ada alasan berarti tidak ada jumpscare.
2. **Sunyi.** Suara latar mati, tulisan tujuan tetap ada. Di adegan mencari orang, beri 2-3 detik supaya pemain sempat menyorot kiri dan kanan dan tidak menemukan siapa-siapa.
3. **Mendekat di dunia gamenya.** Sosoknya muncul 4-7 m di belakang pemain, di luar pandangan semua orang, lalu berjalan ke arahnya. Mulai 1,9 m/dtk, tambah 0,25 tiap langkah, paling cepat 5,6. Langkahnya terdengar pelan (-9 dB) dan makin rapat. Lamanya 0,9-2,2 detik kalau pemain diam. Mulai 3,5 m/dtk dari 2,4 m sampai dalam 0,6 detik: terlalu cepat untuk panik.
4. **Sampai.** Jaraknya di bawah 1,1 m, atau di bawah 1,8 m dan pemain sudah menoleh kepadanya. Kalau pemain menoleh saat musuhnya masih lebih jauh, batalkan kejutannya dan biarkan ia mengejar biasa; orang (F6) tetap mendekat. `ruang_kaget` sudah begitu, `matilampu/` masih tetap mengagetkan.
5. **Pecah.** Kamera ditarik 0,16 detik, lalu suara keras, hentakan layar, dan wajah yang memenuhi layar datang di frame yang sama. Tahan 1,3-1,8 detik.
6. **Akibat.** Cerita berlanjut dari sosok itu, atau musuhnya tetap di sana. Ia tidak menghilang.

Yang mengagetkan boleh manusia biasa. Wajahnya tetap wajah orang dan suaranya tanpa jeritan (`ramah = true`, suara `sentak`). Orangnya lalu bicara, dan ceritanya jalan dari situ.

F6 butuh tiga hal di cerita sebelum kejutannya: siapa orangnya, kenapa pemain mencarinya, dan apa yang dilakukan pemain untuk mencarinya (keluar melihat, atau memanggil di dekat barangnya).

**Pemain yang bergerak** (hitungan, dari 4 m sampai 7 m): berjalan 3,0 m/dtk tersusul dalam 4-5 detik, jadi butuh jalan sepanjang 13-16 m; lari 6 detik lalu kehabisan napas (B1) 9-10 detik; lari terus tidak tersusul dalam batas 12 detik. Di ruang sempit, munculkan lebih dekat.

## Yang ditolak

| Versi yang dicoba | Kata pengguna, atau sebabnya |
|---|---|
| Muncul, berteriak, lalu hilang | "Jumpscare murahan" |
| Sosok yang sudah berdiri saat senter menyala, atau orang di balik pintu | Keduanya berteriak lalu hilang, jadi sama murahannya |
| Musuhnya sudah kelihatan dari jauh, baru mengagetkan | Kurang terasa. Kagetnya harus datang dari arah yang tidak dilihat |
| Kamera yang mendekat menggantikan sosok yang mendekat | Sosoknya harus sampai dulu di dunia game, baru kamera ditarik |
| Kamera zoom pelan dan berhenti di setengah badan | Wajahnya tidak dekat, jadi tidak kena |
| Jeda 0,7 detik setelah sosoknya terlihat | Terasa telat |
| Suara yang 80% energinya di bawah 300 Hz | Hampir hilang di speaker laptop. Resepnya di `suara.md` |
| Dua kejutan beruntun | Yang kedua cukup diperlihatkan tanpa suara kejutan |

## Penampakan yang hilang (F5)

Sosok terlihat sebentar, lalu tidak ada lagi, **tanpa suara keras**. Pemain sudah siap kaget tapi kagetnya tidak datang, jadi tegangnya terbawa terus. Pengguna menyukainya, dan ini bukan pengecualian dari tabel di atas: yang murahan adalah yang berteriak dulu.

Contoh: `_televisi()` di `matilampu/sutradara.gd`. Layar menyala sendiri 1,5 detik dan ada yang berdiri di depannya, padam 1,6 detik, menyala lagi 0,9 detik, dan tempatnya kosong. Usulan yang disukai tapi belum dibuat: paling banyak 2-3 per game dengan bentuk berbeda, dan sesekali yang terlihat diam benar-benar bergerak, supaya pemain tidak hafal bahwa sosok diam itu aman.

## Kode

**Pemain tunggal atau proyek kecil:** `contoh/ruang_kaget/`, lapisan di atas `ruang_aki` yang langsung jalan. Isinya F1, F3, F4, dan F6: satu orang yang dicari dan satu musuh. Semua urutannya ada di `kejutan.gd`, tanpa `Game`, level, atau jaringan. `sfx.gd` di dalamnya membuat angin dan langkah dari derau, jadi tidak butuh file lain. Cara merakitnya di `SKILL.md`.

**Main bareng:** semua di `contoh/matilampu/`. `sutradara.gd` adalah cuplikan naskahnya.

| Bagian | Fungsi |
|---|---|
| Sunyi dan kembali | `sutradara.gd` `_sunyi()`, `_ramai()` |
| Titik di belakang pemain | `sutradara.gd` `_cari_belakang()`, `_di_belakang()`. Kerucutnya +-1,6 rad; +-1,1 sering tidak menemukan titik di lorong. Di lorong 1,6 m periksa tiap 0,1 rad (`belakang()` di `ruang_kaget/kejutan.gd`). Setelah 3 detik tanpa hasil, pakai `_dark_cell()`; kalau musuhnya memang akan bertarung, lewati kejutannya |
| Mendekat | `sutradara.gd` `_mendekat()`; `enemy.gd` dan `wulan.gd` `kuntit`, `laju_kuntit` |
| Penyamar yang berubah di depan muka | `sutradara.gd` `_terbongkar()` |
| Menarik semua pemain | `game.gd` `kejut()`, `_kejut()`; `enemy.gd` `terjang()` |
| Kamera dan lampu | `player.gd` `tarik()`, `_urus_tarik()`, `_pecah()`, `_lepas_tarik()` |
| Wajah menjerit | `body.gd` `terkam`, `menjerit`, `wajah()`, dan `d["jerit"]` di `_orang_head()` |
| Hentakan layar | `hud.gd` `hentak()`; `layar.gdshader` `kejut` |
| Suara | `sfx.gd` `kejut()`; file jadi di `contoh/suara_kejut/` (`kaget`, `sentak`, `terjang`) |

Bagian mendekat memakai `until()`, jadi kendali tetap di tangan pemain dan tidak bisa dilewati. Itu disengaja.

Pola pemakaiannya:

```gdscript
var suasana := _sunyi()
await g.wait(2.0)
var blk := await _cari_belakang()
var e := [g.spawn_enemy("apung", blk if blk != Vector3.INF else _dark_cell(g.W.area, 4.0, 9.0))]
if await _mendekat(e[0]):
	await g.kejut(e[0], 1.5)
_ramai(suasana)
```

## Jebakan

| Gejala | Penyebab dan pemecahan |
|---|---|
| Teman yang jauh tidak ikut kaget | Semua pemain melihat dari mata pemain yang didatangi (`kam`), bukan dari kamera di samping |
| Layar teman memperlihatkan bagian dalam kepala | Badan pemain yang matanya dipinjam disembunyikan selama kejutan (`_tarik_sembunyi`) |
| Wajahnya putih menyala | Kena beberapa senter sekaligus. Senter sendiri dan senter pemilik mata dipadamkan selama kejutan, tinggal `_lampu2` dari bawah dagu dengan jangkauan 3 kali `lebar`. Energinya 1,7 di Mati Lampu dan 0,8 di `ruang_kaget`; kulit terang butuh lebih kecil, jadi lihat fotonya. **Belum beres:** senter teman lain yang menyorot dari dekat |
| Suara terlambat di kejutan pertama | File suaranya baru dibaca dari disk. Muat di `_ready()` |
| Hentakannya tenggelam | `Sfx.kejut()` memutus semua bunyi lain di frame yang sama. Bunyi yang harus terdengar bersamanya dimainkan sesudah `kejut()` |
| Wajahnya menoleh ke arah lain dan datar, malah lucu | Kepala mengejar pandangan terlalu pelan. `terkam` membuatnya menatap kamera, lima kali lebih cepat, tanpa berkedip; mulutnya mesh sendiri (`jerit`), bukan mulut biasa yang diperbesar |
| Wajah masih jauh | Kamera 0,55 kali `lebar` dari `body.wajah()` (sekitar 0,33 m), fov 75 ke 58 lalu 48 |
| Satu frame kosong saat benturan | Badan condong waktu lari, jadi kepalanya menembus kamera. Berhenti 0,5 m lebih jauh; dari jarak di bawah 1,2 m jangan lari, cukup kepalanya tersentak 0,16 detik |
| Layar tertutup kotak hitam besar | Tokoh lain disuruh berdiri di titik tempat pemain berdiri, jadi rambutnya ada di dalam kamera. Cek dulu pemain dalam 1,4 m |
| Pendamping berceletuk di tengah kejutan | Bungkam celetukan (`quiet = true`) sebelum sunyinya mulai |
| Kejutannya terjadi dua kali | Dua coroutine memicu sosok yang sama. Tandai dengan meta; yang kedua menunggu (`_terbongkar()`) |
| Sosok macet di sebelah tujuannya setelah kejutan | Toleransi 0,95 m hanya untuk mendekati pemain. Tujuan berupa titik memakai 0,15 m, dan 1,6 m terakhir jalan lurus tanpa peta |
| Ia berdiri diam beberapa detik setelah sampai | Naskah menunggu (`await`) ucapannya habis sebelum mengecek ia sudah sampai. Jalankan ucapan dan gerakannya bersamaan |
| Wajah terbakar putih oleh kilatan layar | Kilatan di `layar.gdshader` 0,8, bukan 1,4 |
| Tulisan E dan pesan singkat menutupi wajah | Sembunyikan selama kamera ditarik |
| Kilatnya telat satu frame dari wajahnya | Isi parameter shader `kejut` sesudah pecahnya diproses di frame itu, bukan sebelumnya |
| Rongga mulut abu-abu | Bahan tanpa bayangan (`MB.mat("nyala")`) dengan warna hampir hitam |
| Menatap tempat kosong saat adegan dilewati | Sosoknya sudah dihapus. `_urus_tarik()` langsung melepas kamera kalau `is_queued_for_deletion()` |
| Error "freed object" di dalam lambda `until()` | Simpan sosoknya di Array atau Dictionary, bukan variabel biasa, karena ia bisa hilang selama ditunggu |
| Sosoknya mati tertembak sebelum sampai | Kalau ia orang yang dibutuhkan cerita, buat kebal: `_taken[0] = -INF` |
| Game tersendat saat sosok muncul | Tiap rupa baru merakit mesh. Batasi jumlah rupa (`_warga()` memakai tujuh) |
| Boss tidak bisa berjalan | Yang mengagetkan sosok lain yang mendekat, lalu ia berjalan ke boss dan membangunkannya. Boss cukup diperlihatkan, tanpa suara kejutan kedua. Isi `lebar` di `kejut()` dengan ukurannya |

## Tes

- `ruang_kaget/tests/kaget.tscn`: mencatat tiap frame, dengan pemain diam, berjalan menjauh, dan menggotong aki. Membuktikan suara dan wajah pecah di frame yang sama, dan musuh yang terlihat lebih dulu tidak mengagetkan.
- `matilampu/tests/ui.gd`: hentakan layar masih nol selama sosoknya berjalan, lalu lebih dari nol begitu sampai.
- `matilampu/tests/sebab.gd`: saat dicari belum ada siapa-siapa, ia mendekat sendiri, jaraknya di bawah 2,5 m saat kamera ditarik, dan ia baru bicara sesudahnya.
- Foto tiap frame di sekitar benturan, dari layar pemain yang didatangi **dan** dari layar temannya. Pakai `tests/diam.sh --fixed-fps 60 res://...`, supaya menyimpan foto tidak melompati frame. Foto tiap 0,1 detik melewatkan frame kosong.
- Bot bergerak terlalu cepat untuk sebagian kejutan, jadi kejutannya tidak pernah jalan di tes ending. Buat scene tes yang memanggil fungsinya langsung.
- Belum dites: pemain yang lari saat didatangi, dan versi main bareng dengan pemain yang bergerak.
- Bot memakai jalur ini juga: bot yang mencari tokoh harus keluar mencarinya, bukan pindah ke tempatnya.
- Yang tidak bisa dites: kagetnya. Minta pengguna mencoba dari permainan baru, dan sebutkan bahwa suaranya keras sebelum ia memakai headset.
