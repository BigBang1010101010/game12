extends Node
class_name Bitacora
## Apunta todo lo que pasa con su segundo de juego. De aquí salen las hojas que te escriben,
## la carta del final, las carreras que te quedan y el medidor de diversión (tools/medidor.py).

var t := 0.0                     # segundos jugados, sin contar pausas
var evs := []
var control := 0.0               # segundos en que tú mandas (te mueves, juegas o escoges)
var decide := 0.0                # de esos, los que son escoger
var lee := 0.0                   # segundos con pura letra o puro mirar
var palabras := 0
var primer_control := -1.0
var _modo := "mira"
var _tramo := 0.0
var _peor := 0.0                 # el rato más largo sin poder hacer nada
var _peor_en := 0.0
var _peor_que := ""
var que := ""                    # en qué parte vas

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(dt: float) -> void:
	t += dt
	if _modo != "mira":
		control += dt
		if _modo == "decide":
			decide += dt
	else:
		lee += dt
		_tramo += dt

## "juega" cuando la persona manda; "decide" cuando tiene algo que escoger; "mira" cuando no puede hacer nada
func modo(m: String) -> String:
	var antes := _modo
	if m == _modo:
		return antes
	_modo = m
	if m != "mira":
		if primer_control < 0.0:
			primer_control = t
		_corte()
	return antes

func _corte() -> void:
	if _tramo > _peor:
		_peor = _tramo
		_peor_en = t - _tramo
		_peor_que = que
	_tramo = 0.0

## Cualquier decisión o toque con efecto corta el rato pasivo
func ev(tipo: String, dt := {}) -> void:
	if tipo in ["elige", "encierra", "toca", "tacha"]:
		_corte()
	var e := {"t": snappedf(t, 0.01), "k": tipo, "en": que}
	e.merge(dt)
	evs.append(e)

## Cuadros por segundo de cada par de segundos: al final se sabe si el teléfono aguantó
var fps_n := 0
var fps_suma := 0.0
var fps_peor := 999.0
func cuadros(f: float) -> void:
	fps_n += 1
	fps_suma += f
	fps_peor = minf(fps_peor, f)

func leyo(s: String) -> void:
	palabras += s.split(" ", false).size()

func de(tipo: String) -> Array:
	return evs.filter(func(e): return e.k == tipo)

func reporte() -> Dictionary:
	_corte()
	return {"t": snappedf(t, 0.1), "control": snappedf(control, 0.1), "decide": snappedf(decide, 0.1), "lee": snappedf(lee, 0.1), "palabras": palabras, "primer_control": snappedf(primer_control, 0.1),
		"peor": [snappedf(_peor, 0.1), snappedf(_peor_en, 0.1), _peor_que], "evs": evs}

func guarda(ruta: String) -> void:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(reporte()))
