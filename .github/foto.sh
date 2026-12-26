#!/bin/bash
# foto.sh "nombre dia objetivos club cada [VAR=valor...]" : corre esas escenas del juego y guarda fotos (y clips si trae CLIP)
set -- $1; N=$1; DIA=$2; OBJ=$3; CLUB=$4; CADA=$5; shift 5
D=$PWD/fotos/$N; mkdir -p "$D"; for x in "$@"; do export "$x"; done
[ -n "$CLIP" ] && FIJO="--fixed-fps 24"
if [ -n "$UNDIA" ]; then
# la demo "Un dia": solo se dibujan los cuadros que se guardan. MET=gl_compatibility se ve como en la web
printf '[rendering]\ntextures/default_filters/anisotropic_filtering_level=0\nanti_aliasing/quality/msaa_3d=0\nlights_and_shadows/directional_shadow/size=2048\n' > override.cfg
M=${MET:-gl_compatibility}; DRV=opengl3; [ "$M" = mobile ] && DRV=vulkan
SIN_MSAA=1 CAL=${CAL:-1} AUTO=${QUIEN:-bien,primera,1} FOTOS=$D CADA=$CADA timeout ${SEG:-2400} xvfb-run -a -s "-screen 0 1920x1920x24" ./godot --rendering-method $M --rendering-driver $DRV --audio-driver Dummy --fixed-fps 30 --resolution ${RES:-1280x720} demo/inicio.tscn > "$D/log.txt" 2>&1
grep -A4 "SCRIPT ERROR" "$D/log.txt" | head -20; mkdir -p salida; cd "$D"; for f in *.jpg; do [ -f "$f" ] && cp "$f" "../../salida/${N}_$f"; done; cp log.txt "../../salida/${N}_log.txt"; exit 0
fi
for v in 1 2; do
HISTORIA=$CLUB HCLUB=$CLUB HDIA=$DIA HOBJ=$OBJ CADA=$CADA EMPIEZA=semestre FOTOS=$D GRANDE=1 ALTA=2 PAPAS=${PAPAS:-lupe+michael+m} AUTO=cohetes,mexico,Elias,3,azar VEL=${VEL:-3} \
 timeout ${SEG:-3000} xvfb-run -a -s "-screen 0 1920x1080x24" ./godot --rendering-method mobile --rendering-driver vulkan --audio-driver Dummy --resolution ${RES:-1280x600} $FIJO demo/inicio.tscn > "$D/log.txt" 2>&1
ls "$D" | grep -q jpg && break; done
grep -A4 "SCRIPT ERROR\|no hay uso" "$D/log.txt" | head -20; grep "^FOTO\|^CLIP" "$D/log.txt"
mkdir -p salida; cd "$D"
ls c_*.jpg > /dev/null 2>&1 && tar cf "../../salida/${N}.tar" c_*.jpg
for f in a*.jpg; do [ -f "$f" ] && cp "$f" "../../salida/${N}_$f"; done; cp log.txt "../../salida/${N}_log.txt"; ls -la ../../salida | awk '{print $5,$9}'
