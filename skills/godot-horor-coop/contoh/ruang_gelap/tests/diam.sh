#!/usr/bin/env bash
# Jalankan Godot di layar palsu (Xvfb): gambarnya nyata dan bisa difoto, jendelanya tidak muncul di layar.
# Contoh: tests/diam.sh res://tests/bot.tscn -- --solo --foto=/tmp/foto
# MESA_VK_WSI_DEBUG=sw: tanpa ini Mesa menolak GPU di Xvfb dan memakai prosesor. FPS di sini bukan ukuran FPS asli.
cd "$(dirname "$0")/.." || exit 1
exec env MESA_VK_WSI_DEBUG=sw xvfb-run -a -s "-screen 0 ${LAYAR:-1280x720}x24" \
	godot --path . --windowed --resolution "${LAYAR:-1280x720}" --audio-driver Dummy "$@"
