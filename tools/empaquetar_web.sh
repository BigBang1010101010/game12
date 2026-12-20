#!/bin/sh
# Exporta la demo y la deja lista para subir como pagina: archivos chicos y comprimidos.
# Uso: tools/empaquetar_web.sh GODOT carpeta_salida
set -e
G="$1"; OUT="$2"; T=$(mktemp -d); mkdir -p "$OUT"; rm -f "$OUT"/*
"$G" --headless --export-release Web "$T/index.html" >/dev/null 2>&1
cp "$T/index.js" "$T/index.audio.worklet.js" "$OUT/"
python3 - "$T" "$OUT" "$(dirname "$0")/web/index.html" <<'P'
import sys, os, zipfile
T, O, H = sys.argv[1:]; TAM = 20_000_000
def zipea(n, nombre, b):
    z = zipfile.ZipFile(f'{O}/{n}.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9); z.writestr(zipfile.ZipInfo(nombre, (2026, 1, 1, 0, 0, 0)), b, zipfile.ZIP_DEFLATED); z.close(); return f'{n}.zip'
m = [zipea('motor', 'index.wasm', open(T + '/index.wasm', 'rb').read())]; p = open(T + '/index.pck', 'rb').read(); j = [zipea(f'juego_{i}', f'index.pck.{i}', p[k:k + TAM]) for i, k in enumerate(range(0, len(p), TAM))]
t = open(H).read(); a, b = t.index('/*PARTES*/'), t.index('/*FIN*/') + 7; total = sum(os.path.getsize(f'{O}/{x}') for x in m + j)
open(O + '/index.html', 'w').write(t[:a] + f"{{motor:{m!r},juego:{j!r},bytes:{total}}}" + t[b:])
P
ls -la "$OUT"
