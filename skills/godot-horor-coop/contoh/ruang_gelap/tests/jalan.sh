#!/usr/bin/env bash
# Jalankan bot tes secara paralel. Tiap argumen = "nama opsi-opsi bot". Berhenti cepat kalau ada error parse.
# Contoh: tests/jalan.sh "subuh --bab=8 --tamat=subuh" "pulang --bab=8 --tamat=pulang"
cd "$(dirname "$0")/.." || exit 1
LOG=${LOG:-$(mktemp -d)}; BATAS=${BATAS:-55}
satu() {
	local n=$1; shift
	timeout $((BATAS + 10)) godot --headless --path . res://tests/bot.tscn -- --nama=Bot --tingkat=0 --cepat="${CEPAT:-6}" --batas="$BATAS" "$@" > "$LOG/$n.log" 2>&1 &
	local p=$!
	while kill -0 $p 2>/dev/null; do
		grep -q "Parse Error" "$LOG/$n.log" && kill $p
		sleep 0.5
	done
	wait $p; echo "$n: keluar $?" >> "$LOG/hasil"
}
rm -f "$LOG/hasil"
for t in "$@"; do satu $t & done; wait
for t in "$@"; do n=${t%% *}; echo "== $n"; grep "\[bot" "$LOG/$n.log" | cut -c1-200
	grep -vE "^\s+at:|^\s*$|\[bot|^Godot Engine" "$LOG/$n.log" | sort | uniq -c | sort -rn | head -10; done
cat "$LOG/hasil"
