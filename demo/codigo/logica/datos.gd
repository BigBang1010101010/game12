extends RefCounted
class_name Datos
## Lee los JSON de demo/datos una sola vez. La lógica del juego no depende de nodos:
## todas sus funciones reciben el estado de la partida (v) como diccionario.

static var _cache := {}

static func de(nombre: String) -> Dictionary:
	if not _cache.has(nombre):
		var f := FileAccess.open("res://demo/datos/%s.json" % nombre, FileAccess.READ)
		_cache[nombre] = JSON.parse_string(f.get_as_text()) if f else {}
	return _cache[nombre]

## Lee un número del estado (con ruta "a.b.c") o devuelve el valor por omisión
static func n(v: Dictionary, ruta: String, omision := 0.0) -> float:
	var x = v
	for p in ruta.split("."):
		if x is Dictionary and x.has(p):
			x = x[p]
		else:
			return omision
	return float(x) if (x is float or x is int) else omision

## Escribe un número en una ruta, creando diccionarios intermedios
static func pon(v: Dictionary, ruta: String, valor) -> void:
	var partes := ruta.split(".")
	var x: Dictionary = v
	for i in partes.size() - 1:
		if not x.has(partes[i]) or not x[partes[i]] is Dictionary:
			x[partes[i]] = {}
		x = x[partes[i]]
	x[partes[-1]] = valor

static func suma(v: Dictionary, ruta: String, d: float, minimo := -INF, maximo := INF) -> float:
	var r := clampf(n(v, ruta) + d, minimo, maximo)
	pon(v, ruta, r)
	return r

static func get_dict(v: Dictionary, ruta: String) -> Dictionary:
	var x = v
	for p in ruta.split("."):
		if not x is Dictionary or not x.has(p):
			pon(v, ruta, {})
			return get_dict(v, ruta)
		x = x[p]
	return x
