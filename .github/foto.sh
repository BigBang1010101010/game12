#!/bin/bash
# foto.sh "nombre dia objetivos club cada [VAR=valor...]" : corre esas escenas del juego y guarda fotos (y clips si trae CLIP)
set -- $1; N=$1; DIA=$2; OBJ=$3; CLUB=$4; CADA=$5; shift 5
D=$PWD/fotos/$N; mkdir -p "$D"; for x in "$@"; do export "$x"; done
[ -n "$CLIP" ] && FIJO="--fixed-fps 24"
for v in 1 2; do
HISTORIA=$CLUB HCLUB=$CLUB HDIA=$DIA HOBJ=$OBJ CADA=$CADA EMPIEZA=semestre FOTOS=$D GRANDE=1 ALTA=2 PAPAS=${PAPAS:-lupe+michael+m} AUTO=cohetes,mexico,Elias,3,azar VEL=${VEL:-3} \
 timeout ${SEG:-3000} xvfb-run -a -s "-screen 0 1920x1080x24" ./godot --rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --resolution ${RES:-1280x600} $FIJO demo/inicio.tscn > "$D/log.txt" 2>&1
ls "$D" | grep -q jpg && break; done
grep -A4 "SCRIPT ERROR\|no hay uso" "$D/log.txt" | head -20; grep "^FOTO\|^CLIP" "$D/log.txt"
mkdir -p salida; cd "$D"
for p in $(ls c*_000.jpg 2>/dev/null | sed 's/_000.jpg//'); do ffmpeg -loglevel error -y -framerate 24 -i "${p}_%03d.jpg" -c:v libx264 -crf 14 -pix_fmt yuv420p "../../salida/${N}_${p}.mp4"; done
for f in a*.jpg; do [ -f "$f" ] && cp "$f" "../../salida/${N}_$f"; done; cp log.txt "../../salida/${N}_log.txt"; ls -la ../../salida | awk '{print $5,$9}'
