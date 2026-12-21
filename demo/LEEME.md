# Ivy League Road: el primer día (Harvard)

Demo de unos 30 minutos. Empieza antes de nacer (apertura) y sigue con el primer día en Harvard. El trazo del campus sale de datos abiertos; interiores, personas e historia son inventados. El nombre de la universidad está en una sola constante: `Partida.UNIVERSIDAD`.

## Para cambiar textos sin tocar código
- `demo/datos/dia.txt`: todo el día. `demo/datos/origen.txt`: las tres historias. El formato se explica al principio de `demo/codigo/guion.gd`.
- `demo/datos/cartas.json`, `paises.json`, `carreras.json`, `turno.json`, `testimonio.json`.
- `<o|a>` elige según el género del personaje; `<plato>`, `<lugar>`, `<apodo>` salen del país.

## Cómo está armado
- Para cambiar sin romper: las escenas del día están cada una en `demo/codigo/escenas/<escena>.gd` y las fases de la apertura en `demo/codigo/apertura/<fase>.gd`. Los lugares del campus que usan las escenas están en `demo/datos/lugares.json` y todo lo de la apertura (textos, juguetes, posiciones, universidades) en `demo/datos/apertura.json`. Lo que debe traer un personaje para entrar al juego está en `demo/PERSONAJES.md`. Lo que cambia entre navegador y PC está en `graficos.gd`.
- `apertura.gd`: texto en negro, el vientre, elegir a los padres (`demo/datos/padres.json`), la sala a los tres años (el juguete define la carrera) y la pantalla de la Ivy League. Cada parte vive en su propio SubViewport con `sueno.gdshader` encima. `APERTURA=vientre|texto|padres|infancia|uni` salta a una parte para revisarla.
- `director.gd` lleva las escenas en orden (`ORDEN`) y tiene las herramientas que comparten (poner personajes, hablar, puertas, cámara). Cada una se prepara sola, así que la partida se puede continuar desde cualquiera.
- `partida.gd` guarda todo en un diccionario: lo que recuerda cada personaje es `sabe.<personaje>.<dato>`.
- `mundo.gd` campus, luz y hora. `interiores.gd` y `obra.gd` cuartos. `jugador.gd`, `gente.gd`, `persona.gd`.
- `reto_puente.gd`, `reto_turno.gd`, `reto_testimonio.gd`: las tres actividades. El puente termina con una maqueta 3D en el taller; detrás de los retos se ve el cuarto desenfocado (`desenfoque.gdshader`).
- `recorrido.gd` + `datos/harvard.json`: lugares reales con dato y fuente, estatua de John Harvard, fotos del logro y mapa con viaje rápido (M o Tab).
- `tactil.gd`: palanca y botones en pantallas táctiles (para probar en PC: `TACTIL=1`).
- Shaders: `cielo.gdshader` (nubes de una foto HDRI teñidas por la hora), `suelo.gdshader` (pasto y pisos sin repetición, hojas caídas), `piel.gdshader` (luz envolvente). La boca de quien habla sigue las vocales de la línea (`persona.gd`).

## El semestre (después del primer día)
- `semestre.gd`: plan semanal, resumen de cada semana, exámenes, becas, préstamos y el perfil de empleo. Tecla P planea, T abre el teléfono.
- `vida.gd` + `datos/vida.json`: energía, salud, sueño, café, habilidades, cursos, cuota de trabajo, empleos, becas. Todos los números del balance están en el JSON.
- `ventaja.gd` + `apertura/sorteo.gd`: puntos de privilegio (fácil, medio, difícil, realista en campana) y economía familiar.
- `deportes.gd`: inscripción con tres caminos, equipos y competencias. Juegos: `carrera_nado.gd`, `carrera_remo.gd`, `juego_basquet.gd`, `juego_americano.gd` (base común `carrera.gd`, poses a mano en `nado.gd`).
- `clubes.gd` + `datos/clubes.json`: comp, punch de final clubs (solo datos públicos con fuente) y la sociedad inventada.
- `telefono.gd`: mensajes, la red social inventada "Patio", banco y calendario.
- Pruebas: `EMPIEZA=semestre` (con `SOLO_DEPORTE=natacion,remo`) juega el semestre completo solo.

## Cómo se genera lo demás
- `tools/casa.py` arma la sala con muebles de Poly Haven y hornea la luz con Cycles (tarda unos 40 min en 2 núcleos). `tools/juguetes.py`, `tools/bebe.py`, `tools/nino.py`, `tools/retratos.py` (fotos de los padres) y `tools/sonidos_apertura.py`.
- `tools/campus.py` geometría, colisión, rutas y tipo de piso. `tools/texturas.py` texturas. `tools/personajes.py` y `tools/ropa.py` personajes. `tools/sonidos.py` sonidos y música.

## Pruebas
En una máquina sin Vulkan hay que abrir el juego con `--rendering-method gl_compatibility`.
`AUTO=historia,pais,nombre,semilla,politica godot demo/inicio.tscn` juega la demo completa con teclas y ratón de verdad (`politica`: primera, ultima, azar, bueno). Con `FOTOS=carpeta` guarda capturas.

## Lo que no hay que quitar
`threaded_cull_minimum_instances` en `project.godot`: sin eso la versión web no dibuja el campus.
