# Progreso del encargo "La carta que no escribiste"

Encargo recibido el 25 de diciembre de 2026. Rama `personajes`. Si la conversación se corta, seguir desde el primer pendiente.
`[x]` hecho y probado · `[~]` a medias · `[ ]` pendiente

## Reglas que no se rompen
- No tocar, abrir ni renderizar nacimiento, vientre o bebé. No abrir imágenes de cabezas o cuerpos sueltos.
- No tocar `main` ni `campus`. Sin compras, sin cuentas, sin cancelar procesos de GitHub.
- Personas reales vivas: solo datos históricos. Sin escudos ni logos. Clubes reales: solo hechos con fuente.
- Nadie aparece sin ropa: `Persona._con_ropa` lo impide. Las pruebas usan ese mismo camino.
- Romance entre adultos, sin contenido sexual. Mateo tiene 15: es alumno, nunca romance.
- Todo dato de Harvard con fuente. Fuera: iPhone, Safari, otro motor, otras universidades.
- Máximo 6 líneas sin acción; 140 letras por línea; cada minijuego distinto y claro en 5 segundos; ayuda tras 2 fallos.

## Fase 1: historia, clubes y catálogo de arte
- [x] Leer guiones y datos actuales
- [x] `HISTORIA.md` con dos vueltas de editor
- [x] `clubes.json` con qué es, año, cómo se entra, dato y fuente
- [x] Quitar el punch de primer año (se ve desde afuera; nota bajo la puerta al final)
- [x] `arte/catalogo.json`, cargador con provisional y final, sin rutas en el código
- [~] Luces y cámaras por escena en datos (interiores de la historia: sí; primer día y exteriores: falta)
- [x] `ARTE.md`
- [x] Prueba: cambiar personaje, edificio y mueble solo con el catálogo
- [x] El juego corre por los dos caminos sin errores

## Fase 2: capítulos 1 a 3 reescritos
- [x] Primer día sin la revelación de Grace; `reconoce_*` y `oculto_*` guardados para el 8
- [x] Capítulo 1 (rumor, solicitud en blanco) · [x] Capítulo 2 (rechazo, registro) · [x] Capítulo 3 (cierre de Eleanor)
- [x] Días del 3 a 21, 29, 37 y 44 para que la regata caiga en octubre
- [x] Probado solo: 2 caminos, 3 orígenes, opciones primera, última y al azar
- [ ] Falta: jugarlo a mano en un teléfono; duración real de cada capítulo (meta 30 a 45 min)
- [x] Las elecciones del rumor (cap. 4) y del rechazo (cap. 7) se notan después

## Fase 3: capítulos 4 y 5
- [x] 4: regata, abrigos, cena · [x] 5: estudio, examen, expediente

## Fase 4: capítulos 6 y 7
- [x] 6: trapear, rastrear cartas, prototipo, disculpa · [x] 7: bloque, Housing Day, una noche

## Fase 5: capítulo 8 y finales
- [x] Recuerdo, carta de Mateo, última vuelta · [x] 6 finales alcanzados en prueba · [x] Resumen con carreras
- [x] Año completo de septiembre a mayo por los 2 caminos, sin errores (piloto automático)
- [~] Final secreto: alcanzado usando los 5 rastros en el campus; falta encontrarlos caminando a mano
- [ ] La gráfica del camión, la nevada y la ropa de invierno en escenas de afuera sin revisar en imagen
- [ ] Nadie lo ha jugado con las manos. Duración real de cada capítulo sin medir (meta 30 a 45 min)

## Fase 6: clubes reales
- [x] 8 a fondo: prueba, 3 actividades, persona con problema propio, ascenso y efecto en la historia (`clubes_vivos.gd`, `clubes.txt`)
- [x] 9 cortos con un juego distinto cada uno (`juegos_club.gd`)
- [x] Calle de los final clubs: 14 fachadas inventadas, dato con fuente, rumor, misión de fotos, las dos posturas (`calle_clubes.gd`)
- Cada club grande usa una sola mecánica que sube de nivel en sus 4 visitas

## Fase 7
- [x] 12 historias secundarias con búsqueda, juego y cierre; todas cambian líneas de la historia (`secundarias.gd`, `juegos_sec.gd`)
- [x] Romance: ya existía con 9 personas (3 citas, pelea, etapa seria o ruptura)
- [x] 4 trabajos (`trabajos.gd`) · [x] Básquet 3 contra 3 (`basquet.gd`) · [x] Regatas de temporada en el río nuevo
- [x] 17 materias con actividad propia (`materias.gd`)
- [x] Celular: papás que recuerdan lo contado, fotos y publicar

## Fase 8
- [x] 25 secretos (`secretos.json` + 5 huellas de Julian) · [x] Premios, pósters, muebles, pintura de scooter (`premios.gd`)
- [x] 5 noches (`noches.gd`) · [x] Música por capítulo y estación

## Fase 9 (todo con piloto automático)
- [x] Año completo por 2 caminos y 3 orígenes, 0 errores
- [x] Año completo haciendo además clubes, historias, secretos, noches, trabajos, básquet y llamadas, 0 errores
- [x] 6 finales alcanzados sin forzarlos (dos de ellos empezando en el capítulo 6)
- [x] Juegos nuevos probados bien, mal y sin tocar (ajedrez y baile solo con el piloto fijo)
- [ ] Nadie lo ha jugado con las manos ni en un teléfono: duración, dificultad y toques sin medir
- [ ] Los secretos se probaron llegando directo al lugar, no buscándolos

## Modos de prueba (variables de entorno, ver `historia.gd: piloto`)
`CLUB=todos|id` `MAT=todas|id` `SEC=todas|id` `SECRETOS=1` `NOCHES=1` `TRABAJO=1` `BASQUET=1` `REGATA=regata` `LLAMADAS=1` `PANTALLAS=1` `TODO=1`

## Demo "Un día" (26 de diciembre)
El año completo quedó guardado en la rama `ano-completo`. La demo vive en `demo/codigo/hora/`; diseño, estudios y versión web en `DEMO.md`.
- [x] De principio a fin: prólogo, siete turnos (nueve juegos posibles), río, fiesta, persecución, carta y cierre
- [x] Corrida completa sin errores de código dentro de un navegador, y sola con tres jugadores simulados: hábil, torpe y uno que no toca nada
- [x] Cada juego, la hoja, la libreta, la foto, la carta y el reporte probados a mano con toques de verdad en un navegador del tamaño de un teléfono (muy lento en esta máquina: sirve para los toques, no para medir fluidez)
- [x] Acostado y parado
- [ ] Falta: que una persona la juegue. Diversión, duración real y dificultad real no están probadas
- [ ] Falta: cuadros por segundo, calor y memoria en el iPhone (el reporte del final los apunta)
- [ ] El sonido no se ha oído en un teléfono

