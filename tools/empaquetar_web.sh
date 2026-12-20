#!/bin/sh
# Exporta la demo y la deja lista para subir como pagina: archivos chicos y comprimidos.
# Uso: tools/empaquetar_web.sh GODOT carpeta_salida
set -e
G="$1"; OUT="$2"; T=$(mktemp -d); mkdir -p "$OUT"; rm -f "$OUT"/*
"$G" --headless --export-release Web "$T/index.html" >/dev/null 2>&1
cp "$T/index.js" "$T/index.audio.worklet.js" "$OUT/"
gzip -9 -c "$T/index.wasm" > "$OUT/motor.bin"
gzip -9 -c "$T/index.pck" | split -b 15000000 -d -a 1 --additional-suffix=.bin - "$OUT/juego_"
J=$(cd "$OUT"; ls juego_*.bin | sed "s/.*/'&'/" | paste -sd, -); B=$(cat "$OUT"/*.bin | wc -c)
sed "s#/\*PARTES\*/.*/\*FIN\*/#{motor:['motor.bin'],juego:[$J],bytes:$B}#" "$(dirname "$0")/web/index.html" > "$OUT/index.html"
ls -la "$OUT"
