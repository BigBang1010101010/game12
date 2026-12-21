extends RefCounted
class_name Registro
## Bitácora del año: lo que pasó cada día. El teléfono, los resúmenes y las pruebas la leen.

static func nota(v: Dictionary, d: int, tipo: String, texto: String) -> void:
	var l: Array = v.get("log", [])
	l.append([d, tipo, texto])
	if l.size() > 600:
		l = l.slice(l.size() - 600)
	v.log = l

static func del_dia(v: Dictionary, d: int) -> Array:
	return v.get("log", []).filter(func(x): return int(x[0]) == d)

static func mensaje(v: Dictionary, d: int, de: String, texto: String) -> void:
	var l: Array = v.get("mensajes", [])
	l.push_front([de, texto, d])
	v.mensajes = l.slice(0, 60)
	nota(v, d, "mensaje", "%s: %s" % [de, texto])
