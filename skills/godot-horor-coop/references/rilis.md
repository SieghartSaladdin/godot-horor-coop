# FPS, ekspor, dan server

## FPS

Diukur di RTX 3050 Laptop, driver NVK, layar 2880x1620, satu ruangan, grafik Tinggi / Ringan:

| Baris gambar 3D | FPS |
|---|---|
| 360 sampai 720 | 76 / 133 |
| 1080 | 47 / 98 |
| setinggi layar | 25 / 62 |

- 360 sampai 720 sama cepatnya, karena 3D tidak pernah dirender di bawah 720 baris; sisanya dikecilkan oleh shader (`terap_gambar()` di `kos7/net.gd`). Kedua game dikunci di 360 baris, jadi hanya baris pertama yang berlaku.
- Grafik Tinggi berarti kabut volumetrik, SSAO, dan bayangan lampu ruangan. Senter pemain selalu berbayangan.
- Di laptop yang sama game lebih lancar di Windows. Linux-nya memakai driver bawaan `nouveau`/NVK, bukan driver resmi NVIDIA. Cek dengan `lspci -k` sebelum menyalahkan gamenya.
- Tampilkan FPS dan ping di pojok, dengan tombol untuk menyembunyikannya.

## Layar palsu

- `MESA_VK_WSI_DEBUG=sw` hanya untuk driver Mesa. Tanpa itu Vulkan jatuh ke `llvmpipe` dan tes foto tidak menghasilkan foto. Kalau driver NVIDIA resmi terpasang, cek ulang cara ini.
- OpenGL di Xvfb selalu memakai prosesor.

## Ekspor

- Template ekspor harus sama persis versinya dengan Godot. Mengunduhnya perlu izin pengguna.
- Contoh yang sudah dipakai: `contoh/kos7/export_presets.cfg` (Windows dan Linux), `project.godot`, dan `kos7.service` (layanan server, belum pernah dites). Ganti namanya untuk game baru.
- `embed_pck=true` menghasilkan satu file per sistem. Kecualikan `tests/*,tools/*,server/*`.
- `run/flush_stdout_on_print=true` wajib untuk server. Tanpa itu log build rilis tertahan dan server terlihat diam.
- Naikkan `VERSION` **sebelum** mengekspor, setiap RPC (termasuk tambahan satu parameter) atau isi `W`/`P` berubah. Server menolak versi yang berbeda dengan pesan jelas.
- Pengguna tidak mau logo Godot saat game dibuka. Di `[application]` pada `project.godot`: `boot_splash/show_image=false` (atau gambar sendiri, lihat "Hitam saat dibuka"), `boot_splash/bg_color=Color(0, 0, 0, 1)`, dan `config/icon` ke ikon game sendiri. Ikon itu ikut masuk ke `.exe` tanpa alat tambahan. Sisa bawaan Godot yang masih terlihat adalah latar abu-abu sebelum dunianya selesai dimuat; `environment/defaults/default_clear_color=Color(0, 0, 0, 1)` di `[rendering]` menghitamkannya.
- Uji hasil ekspor, bukan hanya proyeknya: satu server dan dua klien dari file rilis.
- `.exe` tanpa tanda tangan memunculkan SmartScreen. Tulis cara membukanya di panduan.

## Hitam saat dibuka

Keluhan pengguna di Windows: "saat masuk kayak hitam ngebug abis itu normal". Penyebabnya peta dirakit dalam satu frame dan shader disiapkan saat pertama tergambar. Tiru komputer yang baru pertama membuka gamenya, karena di laptop pembuatnya semua sudah tersimpan:

```bash
MESA_SHADER_CACHE_DISABLE=true XDG_DATA_HOME=<folder kosong> tests/diam.sh res://tests/buka.tscn
```

Pemecahannya di Mati Lampu (K6):

- `boot_splash/image` dan layar muat memakai PNG yang sama, jadi sambungannya tidak terlihat. Tulisannya ikut di gambar itu, karena huruf sistem di Windows berbeda. Yang digambar kode hanya kemajuannya.
- `Level.build()` dipecah jadi daftar potongan (`langkah()`), satu potongan per frame, supaya kemajuannya sungguhan. Matikan `_process` milik Level selama dirakit.
- **Sembunyikan peta sampai lengkap.** Peta setengah jadi yang tergambar di belakang layar muat ikut menyiapkan shader untuk setiap keadaan antaranya: totalnya 13,2 detik. Disembunyikan: 7,3 detik, macet terlama 1,3 detik.
- Tutup layar muat setelah 5 frame berturut-turut di bawah 100 ms, bukan begitu petanya jadi.
- Tahan semua tombol selama memuat. Menu di bawahnya sudah punya fokus, jadi Enter bisa memulai game diam-diam.
- `shader_baker/enabled=true` di `export_presets.cfg` menghemat sekitar 0,4 detik dan menambah 2-3 MB. Ekspornya dijalankan lewat `xvfb-run -a godot --path . --export-release ...`; dengan `--headless` belum dicoba.
- Belum terpecahkan: 1,5-3 detik hitam sebelum gambar pembukanya muncul. Hasilnya di Windows asli juga belum dicek.

## Server sendiri lewat Tailscale

- Server: `<file> --headless -- --server --port=7777`. Portnya **UDP**. Pemakaian terukur dengan 2 pemain: 165 MB RAM dan 4% satu inti.
- Teman cukup diberi akses ke mesin itu lewat Share di Tailscale, dibatasi ke `udp:7777`.
- Laptop pemain juga bisa menjadi server lewat "Buat room", tanpa mesin tambahan.
- Belum pernah dites: layanan systemd di server asli, dan main bareng lewat Tailscale sungguhan.
