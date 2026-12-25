# godot-horor-coop

Skill untuk Claude Code: membuat game horor co-op first-person di Godot 4 dengan GDScript. Isinya masalah yang pernah terjadi waktu membuat
dua game penuh (Kos Nomor 7 dan Mati Lampu), cara membetulkannya, dan contoh kode yang sudah dites.

- `skills/godot-horor-coop/SKILL.md`: cara memulai, masalah alur cerita, angka gelap dan senter, dan cara mengetes.
- `skills/godot-horor-coop/references/`: jumpscare, mekanik, suara dan dubbing, rilis, dan uji pemain.
- `skills/godot-horor-coop/contoh/MEKANIK.md`: daftar mekanik yang tinggal dicentang.
- `skills/godot-horor-coop/contoh/ruang_gelap`: proyek Godot kecil yang langsung jalan. `ruang_sadis`, `ruang_aki`, dan `ruang_kaget`
  dipasang di atasnya; perintahnya ada di `SKILL.md`.
- `skills/godot-horor-coop/contoh/kos7` dan `contoh/matilampu`: modul kedua game tanpa naskahnya, jadi tidak bisa dijalankan sendiri.

Pasang dengan menyalin foldernya ke `~/.claude/skills/`, karena perintah di dalam skill memakai lokasi itu:

```bash
git clone https://github.com/SieghartSaladdin/godot-horor-coop && mkdir -p ~/.claude/skills && cp -r godot-horor-coop/skills/godot-horor-coop ~/.claude/skills/
```

Dites di Linux dengan Godot 4.8. Foto otomatis butuh `xvfb`. Dubbing butuh kunci Gemini milikmu sendiri lewat `GEMINI_API_KEY`.

Untuk UI, pasang juga skill [anti-slop](https://github.com/miqdadbadjuber/anti-slop) (bagian `antislop-ui`). Skill itu buatan orang lain dan tidak ikut di repo ini.

Contoh dan referensinya memuat bocoran isi kedua game.
