# Uji sebagai pemain

Bot membuktikan gamenya bisa tamat, bukan bahwa gamenya masuk akal. Di Mati Lampu semua bot lulus, lalu pengguna menemukan dua bug dalam beberapa menit: kertas melayang di samping meja, dan panah petunjuk yang sudah menyala sebelum ada yang menyuruh mengikutinya. Sesudah itu empat penguji menemukan 86 masalah lagi, satu di antaranya membuat permainan ramai tidak bisa tamat.

Lakukan setelah bot menamatkan semua ending dan sebelum game diserahkan ke pengguna.

## Empat peran

| Peran | Caranya |
|---|---|
| Mata, separuh peta pertama | Foto setiap benda dari tinggi mata 1,6 m dan dari dekat, senter mati dan nyala, **sebelum dan sesudah dipakai** |
| Mata, separuh peta kedua | Sama |
| Alur | Main dengan tombol asli tanpa melewati adegan. Catat waktu tiap ucapan, tujuan, dan tulisan E, lalu bandingkan yang sudah diberitahukan dengan yang sudah bisa dipakai |
| Usil dan ramai | Lakukan semuanya terlalu cepat, terbalik, atau dua kali. Keluar sambil membawa barang, menyusul, mengulang bab dengan satu komputer yang lambat |

Kalau peran ini dibagi ke agent, beri aturan yang sama ke semuanya:

- Penguji melapor, tidak membetulkan. Satu orang membetulkan semuanya di satu tempat, jadi tidak ada dua perbaikan yang bertabrakan.
- Tiap penguji punya salinan git sendiri (`git worktree`) dan folder sementara sendiri. Semua gambar lewat `tests/diam.sh`.
- Tiap temuan berisi: parah atau tidak (`buntu`, `salah`, `poles`), apa yang dilihat pemain, file dan barisnya, bukti, perbaikan terkecil, dan tingkat keyakinan (terlihat, terulang, dari kode, tebakan). Paling banyak 25, yang terpenting dulu.
- Laporan ditutup dengan apa yang **belum** diuji.
- Simpan laporan di luar `/tmp` kalau pekerjaannya bisa berlanjut besok.
- Laporan alur berisi cerita. Jangan dikutip ke pengguna.

Sesudah diperbaiki, ulangi bot semua ending: beberapa perbaikan alur mengubah syarat yang ditunggu bot.

## Yang harus dicari

**Sebab sebelum akibat**

| Yang terjadi | Aturan |
|---|---|
| Petunjuk jalan menyala sebelum disuruh, atau tetap menyala setelah selesai | Nyalakan di baris yang menyuruh, padamkan di baris yang selesai. Padamkan juga saat bab berganti, supaya satu teman yang tidak ikut tidak menahannya |
| Tujuan menyebut barang yang belum pernah diceritakan | Ganti tujuan setelah tokohnya selesai menjelaskan |
| Pilihan yang tidak bisa dibatalkan sudah aktif sebelum dijelaskan | Simpan "sudah ditawarkan" di `W`, bukan di `flags`: tulisan E dihitung di klien, dan `flags` tidak dikirim ke klien |
| Pemain memilih lebih dulu, lalu tujuan lama menimpa yang baru | Setelah setiap `await`, cek lagi apakah langkahnya masih berlaku sebelum mengganti tujuan atau bicara |
| Tokoh protes disorot padahal belum kena senter | Cek sinar senter yang sebenarnya, bukan jarak atau waktu |
| Tokoh bilang terkunci, tapi pintunya sudah bisa dibuka | Buka kuncinya setelah dialognya selesai |
| Monster memukul selama percakapan | Bersihkan monster sebelum adegan bicara. Selama ada pertanyaan, tombol 1-3 tidak bisa memilih senjata |

**Benda yang jujur**

| Yang terjadi | Aturan |
|---|---|
| Barang yang diambil tetap ada di tempatnya | Barang yang bisa diambil jangan digabung ke mesh ruangan. Pisahkan dengan `matilampu/perabot.gd` `lepas()` |
| Tuas, engkol, rantai, atau kaca tidak berubah setelah dipakai | Setiap benda yang dipakai punya bentuk "sesudah", dan status itu ikut di `W.props` |
| Tulisan E muncul tapi menekannya tidak melakukan apa-apa | Syarat tulisan dan syarat pakai harus sama. Cek juga saat kembali ke area lama di ending |
| Angka, jam, atau jumlah di gambar berbeda dengan ucapan | Cocokkan setiap angka di naskah dengan benda yang menampilkannya |
| Listrik mati total, tapi layar monitor masih menyala | Semua yang bercahaya ikut `set_power()` |
| Cahaya menembus tembok | Lampu kecil di dekat dinding perlu bayangan |
| Langit-langit atau tutup berkedip saat berjalan | Dua permukaan di bidang yang sama. Geser salah satunya |
| Panah atau papan petunjuk menunjuk ke arah yang salah | Lihat fotonya dari titik pemain berdiri. Bot tidak pernah membaca arah |
| Benda yang sudah dipakai masih bercahaya seperti belum | Cahaya penanda barang ikut dihapus saat barangnya dipakai |
| Pemain berjalan menembus monster | Beri monster badan di lapis sendiri, atau putuskan dengan sadar bahwa ia boleh ditembus |
| Ucapan panjang masih menutupi layar saat kejadian berikutnya datang | Pendekkan kalimatnya, atau hapus saat kejadian berikutnya mulai |
| Senjata yang baru diambil tidak tampak di tangan | Nomornya sama dengan pilihan awal, jadi fungsi ganti senjata tidak menggambar apa pun. Gambar tangan hanya lewat satu fungsi (`_segar()`), dan panggil setelah setiap perubahan |
| Pemain bertangan satu mendapat dua tangan lagi saat membawa barang | Sama: satu fungsi yang membaca semua status |
| Pintu atau gerbang tidak bisa dibidik, tulisan E tidak pernah muncul | Area interaksinya di belakang tabrakan daun pintunya, walau hanya 1 cm. Area harus menonjol di depan tabrakan. Bot cerita tetap lulus; hanya bot jalan kaki yang menemukannya |
| Wajah monster di kejutan utama tertutup kusen | Pakai `clear_face()`, bukan `clear_line()`: ia mengecek selebar wajah |

**Main ramai**

| Yang terjadi | Aturan |
|---|---|
| Pemain keluar sambil membawa barang wajib, sisanya tidak bisa tamat | Baris pertama `_on_left()` menjatuhkan bawaannya |
| Setelah mengulang bab, komputer yang lambat kembali tanpa senjata dan tidak bisa mengambilnya lagi | Saat ia akhirnya datang, kembalikan bekal yang tersimpan di komputernya sendiri (`kos7/game.gd` `_bekali()`). Uji dengan membekukan satu klien 8 detik: `kos7/tests/lambat.tscn` |
| Yang menyusul saat ending berjalan-jalan di dunia kosong | Biarkan layarnya hitam dengan tulisan bahwa permainannya hampir selesai |
| Tiga teman memicu tiga komentar yang keluar terbalik | Setelah jeda, batal kalau sudah ada pemicu yang lebih baru |

## Macet palsu di tes

Sebelum mencari bug di gamenya, jalankan tes yang sama di versi lama. Kalau macetnya sama, yang salah tesnya.

| Yang terjadi | Penyebab |
|---|---|
| Bot ramai macet di satu bab | `--bab` dan `--jatuh` dipasang di klien. Keduanya untuk server |
| Bad ending tidak pernah datang | Jatuh pertama masih ditolong pendamping. Pakai `--jatuh=9`, dan `--jatuh-di` berisi bab yang benar-benar dilewati |
| "Couldn't create an ENet host" | Tes yang jalan bersamaan memakai port yang sama |
| "lewat batas waktu" | Batasnya kurang. Permainan penuh tanpa melewati adegan pada `--cepat=6` butuh 108-114 detik |
| `uji.tscn` di `ruang_aki` gagal di laju monster dalam sinar | Terjadi 1 dari 12 kali di salinan yang tidak diubah, sebabnya belum dicari. Ulangi sekali sebelum menyalahkan perubahanmu |
| `sebab.tscn` menggantung tanpa keluaran | Harus dijalankan dengan `-- --solo` |
| `ui.tscn` gagal di menu | Diberi `--solo`, jadi menunya terlewati |

## Tes otomatis yang lahir dari sini

Ada di `contoh/matilampu/tests/`. Semuanya memakai `Level` milik game itu; sesuaikan nama area dan titiknya.

| Tes | Yang dibuktikan |
|---|---|
| `melayang.tscn` | Setiap perabot berdiri, menempel, atau tergantung di sesuatu. Temuan pertamanya 238, termasuk 108 titik barang yang tidak tepat di permukaan. Butuh `Perabot.lepas()`. Pengecualian yang disengaja ditulis di `BOLEH` beserta alasannya |
| `tulisan.tscn` | Tidak ada tulisan 3D yang tertutup benda, dari depan dan dari mata pemain. Jalankan lewat `diam.sh` |
| `sebab.tscn` | Petunjuk dan ucapan tertentu tidak muncul sebelum sebabnya. Isinya khusus game itu; tiru caranya |
| `foto_gelap.tscn` | Terang rata-rata di sepanjang jalan menuju senter, mati dan nyala |
