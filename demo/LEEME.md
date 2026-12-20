# Wexcombe: el primer día

Demo de unos 25 minutos en un campus ficticio. El trazo del campus sale de datos abiertos; interiores, personas e historia son inventados. El nombre de la universidad está en una sola constante: `Partida.UNIVERSIDAD`.

## Para cambiar textos sin tocar código
- `demo/datos/dia.txt`: todo el día. `demo/datos/origen.txt`: las tres historias. El formato se explica al principio de `demo/codigo/guion.gd`.
- `demo/datos/cartas.json`, `paises.json`, `carreras.json`, `turno.json`, `testimonio.json`.
- `<o|a>` elige según el género del personaje; `<plato>`, `<lugar>`, `<apodo>` salen del país.

## Cómo está armado
- `director.gd` lleva las escenas en orden (`ORDEN`). Cada una se prepara sola, así que la partida se puede continuar desde cualquiera.
- `partida.gd` guarda todo en un diccionario: lo que recuerda cada personaje es `sabe.<personaje>.<dato>`.
- `mundo.gd` campus, luz y hora. `interiores.gd` y `obra.gd` cuartos. `jugador.gd`, `gente.gd`, `persona.gd`.
- `reto_puente.gd`, `reto_turno.gd`, `reto_testimonio.gd`: las tres actividades.

## Cómo se genera lo demás
- `tools/campus.py` geometría, colisión, rutas y tipo de piso. `tools/texturas.py` texturas. `tools/personajes.py` y `tools/ropa.py` personajes. `tools/sonidos.py` sonidos y música.

## Pruebas
`AUTO=historia,pais,nombre,semilla,politica godot demo/inicio.tscn` juega la demo completa con teclas y ratón de verdad (`politica`: primera, ultima, azar, bueno). Con `FOTOS=carpeta` guarda capturas.

## Lo que no hay que quitar
`threaded_cull_minimum_instances` en `project.godot`: sin eso la versión web no dibuja el campus.
