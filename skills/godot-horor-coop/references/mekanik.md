# Peta mekanik ke kode

Kode sama dengan `contoh/MEKANIK.md`. Nama file menunjuk ke `contoh/kos7/`, kecuali disebut lain.

**Ambil dari `contoh/matilampu/` lebih dulu** kalau fungsinya ada di sana dengan nama yang sama: modulnya lebih baru, dan bug di "Main ramai" (`uji-pemain.md`) sudah dibetulkan di situ. Di `kos7/` hanya bug senjata hilang setelah mengulang bab yang sudah dibetulkan. Kecuali untuk proyek kecil yang dirakit dari `ruang_*`: `gore.gd` dan `senjata.gd` diambil dari `kos7/`, karena `senjata.gd` versi `matilampu/` memanggil `Game`. `body.gd` juga dari `kos7/`; wajah kejutan untuk F1 (`terkam`, `menjerit`, `wajah()`) sudah ada di dalamnya. Di `matilampu/body.gd`, `daging` bernama `apung`; kalau lupa menggantinya, musuhnya jadi manusia tanpa error. Nama yang berganti di sana: `ratri` jadi `wulan`, parang jadi kapak, `daging` jadi `apung`, `rayap` jadi `kepiting`, `jagal` jadi `penyelam`. Yang hanya ada di `kos7/`: sekring (J1), katup (J2), dan `benda.gd`. `sutradara.gd` ada di keduanya dengan isi berbeda: `kos7/` untuk kemunculan monster (E7), `matilampu/` untuk kejutan (F). Baca hanya baris yang dicentang, lalu buka fungsinya dengan `grep -n "func nama"`.

`kos7/` tidak bisa dijalankan sendiri: `story.gd` sengaja tidak disertakan, sedangkan `game.gd`, `hud.gd`, dan `ratri.gd` memanggilnya. Ambil fungsinya, bukan foldernya. File itu dan `tests/` memuat potongan cerita Kos Nomor 7, jadi jangan dikutip ke pengguna.

**Lapisan tabrakan** yang dipakai semua file: dunia 1 dan 2, pemain 4, hitbox 8, benda dan interaksi 16, potongan tubuh 32, badan monster 64 (hanya di `ruang_sadis` dan `ruang_aki`). Pemain memakai `collision_layer = 4` dan `collision_mask = 3`. Kalau pemain dibiarkan di lapis 1, darah menempel di badannya dan garis pandang monster terhalang olehnya.

**Tanpa kelompok H** tidak ada kode untuk darah pemain habis. Tentukan apa yang terjadi saat pemain mati; contoh paling sederhana ada di `ruang_sadis/pemain.gd` `terluka()`, tanpa mulai ulang.

## A. Gelap dan cahaya

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| A1 | Kecil: `contoh/ruang_gelap/pemain.gd`, `main.gd`. Lengkap dan bisa ramai: `matilampu/player.gd` `atur_bawaan()`, `_segar()`; `matilampu/game.gd` `P[id].senter`, `_bisa_ambil_senter()` | Tangan kiri dan gambar baterai tersembunyi sampai senternya ketemu. Baterai di bawah 12% pulih pelan saat senter mati, supaya tidak pernah buntu. Kalau senjata juga dipilih, tentukan di mana senjatanya ditemukan |
| A2 | `player.gd` `_senter()`, `_terang()`, `DETIK_SENTER`; `benda.gd` `baterai()` | 360 detik, redup dan berkedip di bawah 15%, satu baterai mengisi 50% |
| A3 | `level.gd` `set_power()`, `flicker()`, `_nyalakan()`; `game.gd` `flicker_all()` | Status listrik di `W.power` supaya ikut ke pemain yang menyusul |
| A4 | `level.gd` `_kilatkan()` | Tiap 14-38 detik, guntur menyusul 0,4-1,8 detik. Hanya di area yang punya jendela |
| A5 | `matilampu/player.gd` `_mata`, `_biasa`, `DETIK_BIASA`; `matilampu/level.gd` `mata` | 5 detik. Cahaya kecil di kepala: energy 0,2, range 4,2 m. Ambient naik dari setengah ke penuh. Kembali ke nol begitu senter menyala. Di `ruang_aki` yang dindingnya lebih terang, 0,2 membuat lorong terbaca tanpa senter, jadi dipakai 0,08; ukur fotonya |

## B. Gerak dan sembunyi

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| B1 | `player.gd` `_kendali()` | Jalan 3,0, lari 5,0, jongkok 1,5 m/dtk. Habis dalam 6 detik, pulih 8 detik, baru bisa lari lagi di 25% |
| B2 | `player.gd` `_atur_jongkok()`, `_bisa_berdiri()` | Cek ruang di atas kepala sebelum berdiri |
| B3 | `player.gd` `_bunyi_langkah()`, `step_noise()`; `game.gd` `noise()`, `LOUD`; `enemy.gd` `hear()` | Jongkok 1,2 m, jalan 4,5, lari 11, parang 3, pistol 22, shotgun 30 |
| B4 | `player.gd` `hide_in()`, `unhide()`; `enemy.gd` `_lose()`, `_drag()`; `game.gd` `drag_out()`, `_occupied()`; `perabot.gd` `lemari()` | Diseret hanya kalau terlihat jelas kurang dari 1 detik sebelum masuk. Satu lemari satu orang. Kamera `near` 0,4 supaya daun pintu tidak menutupi |

## C. Senjata

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| C1-C3 | `player.gd` `_tembak()`, `_tebas()` (bunyi tiap kejadian: `suara.md`); `senjata.gd`; `game.gd` `_srv_shot()` | Damage 45 / 34 / 16 kali 8 butir. Klien menentukan yang kena, server mengecek jeda, status mati, dan jumlah kena, lalu memberi damage |
| C4 | `game.gd` `scatter()`, `enemy_died()` | Monster menjatuhkan peluru 34%, perban 8%. Dikali `barang` dari tingkat kesulitan |
| C5 | `game.gd` `_srv_shot()` cabang `"p"`, `damage_player()` | Kepala kena dua kali lipat. `Game.safe` mematikannya selama adegan; jangan lupa dikembalikan |
| C6 | `game.gd` `W.lucut`, `_local()`; `player.gd` `disarm()`, `rearm()` | Server juga menolak tembakan selama `lucut`. Tempat mengambil senjata baru terbuka setelah adegannya selesai |

## D. Sadis

Cara tercepat untuk D1-D3: pakai `contoh/ruang_sadis/`. Kalau memasang ke proyek lain:

- `body.gd`, `gore.gd`, dan `senjata.gd` dari `kos7/` bisa disalin tanpa diubah. Ketiganya butuh autoload `Net` dan `Sfx`; versi kosongnya ada di `ruang_sadis/net.gd` dan `sfx.gd`.
- Salin juga `ruang_sadis/assets/tex/darah.png`. Tanpa itu darah jadi kotak merah, dan tes tetap lulus, jadi hanya kelihatan di foto.
- Pasang `Gore.new()` di dunia. Untuk monster: `body.build({"t": "daging", "seed": n})`, `body.set_hit_owner("e", self)` (tanpa ini tidak bisa kena), lalu `body.animate(dt)` setiap frame.
- Efek mati (semburan, genangan, mayat) ada di `game.gd` `_gone()`, bukan di `enemy.gd`.

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| D1 | `gore.gd` `burst()`, `fountain()`, `pool()`, `hole()` | Kosmetik, lokal di tiap klien, dilewati di server dedicated. Batas: 1500 noda, 400 tetes, 90 potongan |
| D2 | `enemy.gd` `hit()`, `lose_part()`, `PART_HP`, `_rampage()`; `gore.gd` `sever()`; `body.gd` `piece()`, `claim()`, `set_mask()` | Kepala 40, tangan 30, kaki 40. Badan sudah merayap sejak satu kaki putus (kecepatan 0,55 kali), dua kaki 0,3 kali. Daging hanya 110 darah, jadi ia sering mati sebelum kaki kedua putus. Kepala putus: 70% mati, sisanya mengamuk 3 detik. `claim()` mencegah potongan terlempar dua kali |
| D3 | `body.gd` `ragdoll()`; `gore.gd` `adopt()`, `hit_gib()`, `_lepas()` | Mayat ikut dihitung di batas 90; remah dibuang lebih dulu |
| D4 | `enemy.gd` `hit()` cabang `weapon == 2` | Badan, jarak di bawah 4,5 m, dan pukulan itu mematikan |
| D5 | `game.gd` `_luka_tangan()`; `player.gd` `atur_putus()`, `_tangan_penuh()`; `senjata.gd` `animate()` | Hitungan 2,0 per tangan; butir shotgun 0,7 dari dekat, 0,2 dari jauh. Hanya satu tangan yang bisa hilang supaya game tetap bisa tamat. Status di `P[id].putus` |

## E. Monster

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| E1-E4 | `enemy.gd` `KIND`; versi ringkas tanpa jaringan dan pintu: `ruang_sadis/musuh.gd` | Darah / kecepatan kejar / damage: daging 110 / 2,3 / 16, rayap 55 / 3,7 / 10, jagal 650 / 2,2 / 40, peniru 90 / 4,4 / 28 |
| E1 | `ruang_sadis/main.gd` | Pencarian jalan pakai `NavigationRegion3D` dengan `agent_radius` 0,25; bawaan 0,5 membuatnya tersangkut di lorong. Monster di kedua game penuh bisa ditembus pemain; di `ruang_sadis` dan `ruang_aki` ada badan di lapis 64 yang menahannya. `kos7/enemy.gd` memakai jalur milik `level.gd` |
| E3 | `enemy.gd` `KIND.jagal` | `bagian` 4,0: tanpa itu dua peluru di kepala sudah merobohkannya |
| E4 | `enemy.gd` `_disguise()`, `_stalk()`, `_accompany()`, `reveal_now()`; `body.gd` `reveal()`; `sutradara.gd` `_disguise()` | Label nama harus sama persis dengan label pemain. Terbongkar di jarak 2,6 m atau saat dilukai |
| E5 | `enemy.gd` `_sense()`, `_lose()`, `_search()`, `_closet()`; kelas `Walk` | Melihat 14 m, merasakan 3 m. Memeriksa lemari dalam 6 m tanpa membukanya. Mendobrak pintu 1,5 detik lewat `Game.set_door()`; tanpa J3, buang bagian pintunya |
| E6 | `boss.gd` `_think()`, `_aim_at()`, `_stab()`, `hit()` | Tanda di lantai 1,2 detik sebelum serangan, radius 1,5 m. Pastikan tidak ada perabot yang menutupi titik lemahnya |
| E7 | `sutradara.gd` `DIR`, `_dark_cell()`, `_spawn_one()`, `_process()` | Jarak muncul 9-24 m. Batasnya naik satu per pemain tambahan |
| E8 | `matilampu/enemy.gd` `_kena_senter()`, `_disorot`; ringkas: `ruang_aki/musuh.gd` | Kecepatan jadi 0,45 kali (`apung`) atau 0,8 kali (`kepiting`). Kena kalau jaraknya di bawah 13 m, dekat tengah sinar, dan tidak terhalang |
| E9 | `matilampu/enemy.gd` cabang `kind == "penyelam"` di `_sees()`, `_sense()`, `hear()` | Merasakan 2,4 m, atau 1,5 m kalau pemain jongkok |
| E10 | `matilampu/enemy.gd` `_senter`, `_sorot_t`, `padamkan()`; `look.senter` | Terbongkar setelah disorot 1,2 detik dari jarak di bawah 8 m. Senter palsunya harus model yang sama dengan yang asli |

## F. Kejutan

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| F1 | `matilampu/game.gd` `kejut()`; `matilampu/player.gd` `tarik()`, `_urus_tarik()`, `_pecah()`; `matilampu/level.gd` `clear_face()` | Baca `jumpscare.md` dulu. Ringkas dan langsung jalan: `ruang_kaget/kejutan.gd`. 1,3-1,8 detik. Monster beku, pemain kebal sampai 0,8 detik sesudahnya. Semua melihat dari mata pemain yang didatangi; kamera di lokasi hanya cadangan (lebih dari 9 m, wajah terhalang, atau boss). `kos7/` memakai versi yang sama dengan nama aslinya, ditambah `wajah = false` untuk sosok yang cuma diperlihatkan. Sosok itu tetap harus diputar menghadap kamera, dan kalau ia ada di balik pintu, tunggu daunnya terbuka (0,25 detik) sebelum memanggil `kejut()`. Tes urutannya, dengan pemain diam dan pemain lari: `kos7/tests/kejut.gd` |
| F2 | `game.gd` `_local()`; `player.gd` `scare()` | Musik kejaran dalam 16 m, berhenti 2,5 detik setelah lepas. Kaget sekali per monster |
| F3 | `matilampu/sutradara.gd` `_sunyi()`, `_ramai()`, `_cari_belakang()` | Matikan suara latar 2-6 detik dulu. Titiknya 4-7 m di belakang, di luar pandangan semua orang |
| F4 | `matilampu/sutradara.gd` `_mendekat()`; `matilampu/enemy.gd` `kuntit`, `laju_kuntit` | Mulai 1,9 m/dtk, makin cepat. Pecah di 1,1 m, atau 1,8 m kalau pemain menoleh. Angka lain di `jumpscare.md` |
| F5 | `matilampu/sutradara.gd` `_televisi()`, `_warga()` | Terlihat sekitar 1,5 detik, lalu tempatnya kosong. Tanpa suara keras. Paling banyak 2-3 per game |
| F6 | `kejut(..., ramah = true)`; `matilampu/sfx.gd` `kejut("sentak")` | Wajah tetap biasa. Orangnya kebal selama mendekat (`asli = true`, `_taken[0] = -INF`), dan baru bicara setelah kejutannya |

## G. Pendamping

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| G1 | `ratri.gd` `follow()`, `_follow()`, `_say()`, `JEDA`; `game.gd` `bark()` | Menghindari garis tembak pemain. Diam sampai ia resmi ikut |
| G2 | `ratri.gd` `_hand_over()`; `game.gd` `_use_ratri()` | 8 peluru pistol atau 4 shotgun. Mengobati di bawah 70 darah, jeda 75 detik |
| G3 | `ratri.gd` `_sembunyi()`, `_lemari_kosong()`, `_keluar()` | Kalau tidak ada lemari kosong, ia jongkok |
| G4 | `game.gd` `W.akrab`, `_use_ratri()` | Tiap poin: obat +6 darah, jeda -8 detik |
| G5 | `ratri.gd` `hit()`; `game.gd` `pindah_jalur()` | Monster hanya menjatuhkannya. Selama ada musuh yang bukan penyamar dalam 20 m, damage pemain dikali 0,3 dan darahnya tertahan minimal 5 (`matilampu/wulan.gd` `hit()`). Syarat `threat` di `kos7/ratri.gd` kosong begitu ancamannya hilang sesaat, jadi ia masih bisa terbunuh peluru nyasar |
| G6 | `game.gd` `_ratri_bisa()`, `_ratri_menolong()` | Dalam 16 m. Jatah di `W.tolong`, aturannya di `Net.TINGKAT` |

## H. Mati dan tingkat kesulitan

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| H1 | `game.gd` `damage_player()`, `_urus_jatuh()`, `_bangkitkan()`, `tegak()`, `_tertinggal()` | Bangun dengan 40 darah, kebal 3 detik. Pindah area dilarang selama ada yang tergeletak. Main sendiri tanpa G6 berarti langsung tamat |
| H2 | `game.gd` `_hilangkan_badan()`, `kejut()`; `sutradara.gd` `_disguise()` | Urutan: hentikan cerita dan monster, hilangkan badannya, biarkan lantainya kosong 1,6 detik, datangkan penyamar bernama sama dari belakang yang masih hidup (F4), `reveal_now()`, `kejut()`, ending. Badan yang bangkit di tempat tidak sempat mendekat, karena pemain lain biasanya berdiri di sebelahnya. Kalau semua jatuh, langsung ending |
| H3 | `game.gd` `_jatuh[id].oleh` | Berisi jenis monster, atau id pemain kalau teman yang menjatuhkan |
| H4 | `game.gd` `catat_titik()`, `pulihkan()`; `net.gd` `ulangi()`; `main.gd` `_ulang()` | Catat di awal bab, sebelum adegannya jalan. Titik hilang kalau game ditutup. Komputer yang lambat datang setelah bab diulang; `kos7/game.gd` `_bekali()` mengembalikan senjata dan pelurunya sendiri, sedangkan `matilampu/` memberinya bekal baku. Tes: `kos7/tests/lambat.tscn` |
| H5 | `net.gd` `TINGKAT`; `game.gd` `tk()`; `main.gd` `_kertas_tingkat()` | Semua angka tingkat ada di satu tabel. Server tanpa pemain: siapa pun boleh memilih |

## I. Cerita

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| I1 | `hud.gd` `ending()`; `game.gd` `flags` | Bot harus menamatkan setiap ending |
| I2 | `game.gd` `tanya()`, `pemenang()`; `hud.gd` `pilihan()` | 14 detik. Seri diundi di antara yang seri. -1 berarti tidak ada yang menjawab; siapkan balasannya |
| I3 | `game.gd` `adegan`, `lewati`, `_cek_lewat()`, `wait()` | Jangan tandai kejutan sebagai adegan yang bisa dilewati |
| I4 | `hud.gd` `note()`; `perabot.gd` `kertas()` | Isi catatan disimpan di naskah, bukan dikirim lewat jaringan |
| I5 | `sfx.gd` `voice()`, `_dubbing()`; `references/suara.md` | |
| I6 | `game.gd` `flag()`, `last_progress` | Setiap `flag()` menghitung ulang 100 detiknya |
| I7 | `matilampu/game.gd` `_segarkan_panah()`; `matilampu/level.gd` `set_prop()` cabang `"panah"` | Statusnya di `W.props`, supaya sama di semua pemain. Ujung panahnya di +Z lokal, jadi pakai `Basis.looking_at(-arah)`; kalau terbalik tes tetap lulus, jadi cek di foto. Ringkas: `ruang_aki/main.gd` `_panah()`. Tesnya tiru dari `sebab.tscn` |
| I8 | `matilampu/hud.gd` `ending()`, `_foto_akhir()`; `matilampu/konsol.gd` `Kredit` | Gambar 960x540 difoto dari dunia gamenya sendiri dengan `baris` 270, tokohnya dari `Body`. Dua baris teks per layar, bukan empat, jadi waktu tunggu server di ending ikut dinaikkan (40 ke 52 detik). Skrip pemotretnya tidak disertakan karena berisi ending. Jangan tampilkan gambarnya ke pengguna. Nama di `Kredit` khusus Mati Lampu; tanyakan untuk game lain |

## J. Teka-teki

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| J1 | `game.gd` `scatter()`, `_take()`, `hold_time()` | Satu ruangan paling banyak satu benda. Pastikan ruangannya tidak terkunci |
| J2 | `perabot.gd` `katup()`; `game.gd` `hold_time()` | Tahan 2,5 detik. Tiap katup memajukan kemunculan berikutnya ke 3 detik |
| J3 | `level.gd` `set_door()`, `door_between()`; `game.gd` `_use_door()` | 0 tertutup, 1 terbuka, 2 terkunci |
| J4 | `matilampu/game.gd` `taruh()`, `drop()`, `_on_left()`; `matilampu/player.gd` `bawa`, `atur_bawaan()`; `matilampu/senjata.gd` `pakai()`; ringkas: `ruang_aki/pemain.gd` `atur_bawa()`, `ruang_aki/main.gd` `taruh_aki()` | Jalan 0,78 kali. F atau klik menaruhnya. Dijatuhkan kalau pembawanya keluar dari permainan |

## K. Main bareng dan setelan

| Kode | Fungsi | Angka dan jebakan |
|---|---|---|
| K1 | `net.gd`; `main.gd` `_lobi()` | Port 7777/udp, versi harus sama |
| K2 | `game.gd` `_hello()`, `_welcome()`, `_bekali()` | Tes satu kali untuk tiap bab, lalu pemain pertama keluar dan yang menyusul harus bisa menamatkannya sendiri |
| K3 | `main.gd` `_pasang_fps()`; `net.gd` `ping()` | |
| K4 | `net.gd` `terap_gambar()`; `benda.gd` `radio()`; `_batas_fps()` di `benda.gd` atau `matilampu/setelan.gd` | Butuh `baris` di `[shader_globals]`; nilainya tetap 360 untuk semua pemain (`BARIS`). VSync mati kalau batas FPS di atas Hz layar, karena VSync menahannya di Hz itu |
| K5 | `benda.gd`; `hud.gd` `kertas()`, `tema()` | Rancang ulang bendanya sesuai latar game baru; memakai lagi benda game lama ditolak pengguna. Warna, huruf, dan tema ditulis di satu file (contoh: `matilampu/konsol.gd`), supaya menu dan layar main bisa dikerjakan terpisah |
| K6 | `matilampu/pemuat.gd`; `matilampu/main.gd` `_buat_latar()`; `matilampu/level.gd` `langkah()`; gambarnya dibuat `matilampu/tests/gambar_muat.gd` | Baca "Hitam saat dibuka" di `rilis.md`. Tesnya `matilampu/tests/buka.tscn` |
