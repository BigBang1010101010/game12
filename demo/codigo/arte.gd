extends RefCounted
class_name Arte
## La unica puerta entre el juego y sus archivos de arte. El codigo pide "eleanor", "widener" o "silla";
## arte/catalogo.json dice que modelo, textura y escala usa cada uno.
## Cada pieza tiene "provisional" y "final". Si el archivo final no existe, se usa el provisional.
## Pieza: {"modelo": ruta, "parte": nodo, "escala": 1, "giro": grados, "mover": [x, y, z]}
## Todo entra como glTF, en metros, con el frente hacia +Z y el origen en el piso.

const CATALOGO := "res://arte/catalogo.json"
const ESCENAS := "res://arte/escenas.json"
static var _cat := {}
static var _esc := {}

static func catalogo() -> Dictionary:
	if _cat.is_empty():
		var r := OS.get_environment("CATALOGO")
		_cat = JSON.parse_string(FileAccess.get_file_as_string(r if r != "" else CATALOGO))
	return _cat

static func _def(tipo: String, n: String) -> Dictionary:
	return catalogo().get(tipo, {}).get(n, {})

## La version final de una pieza, o {} si todavia no hay archivo
static func final(tipo: String, n: String) -> Dictionary:
	var f = _def(tipo, n).get("final")
	if f is Dictionary and ResourceLoader.exists(str(f.get("modelo", ""))):
		return f
	return {}

## Lo que toca usar hoy: final si existe, si no provisional
static func pieza(tipo: String, n: String) -> Dictionary:
	var f := final(tipo, n)
	return f if not f.is_empty() else _def(tipo, n).get("provisional", {})

static func hay(tipo: String, n: String) -> bool:
	return not final(tipo, n).is_empty()

static func ruta(tipo: String, n: String) -> String:
	var r := str(pieza(tipo, n).get("modelo", ""))
	if r == "":
		push_error("El catalogo no tiene %s '%s'" % [tipo, n])
	return r

## El modelo listo para ponerse, con su escala, giro y ajuste
static func escena(tipo: String, n: String) -> Node3D:
	var p := pieza(tipo, n)
	var fuera := Node3D.new()
	fuera.name = n
	var r := str(p.get("modelo", ""))
	if not ResourceLoader.exists(r):
		push_error("Falta el modelo de %s '%s': %s" % [tipo, n, r])
		return fuera
	var x: Node3D = load(r).instantiate()
	fuera.add_child(x)
	x.scale *= float(p.get("escala", 1.0))
	x.rotation.y += deg_to_rad(float(p.get("giro", 0.0)))
	var m: Array = p.get("mover", [0, 0, 0])
	x.position += Vector3(m[0], m[1], m[2])
	return fuera

## Texturas: el nombre se busca en "texturas" (por si hay una final) y si no, en su carpeta
static func textura(n: String, carpeta := "texturas") -> String:
	var f := str(_def("texturas", n).get("final", ""))
	if f != "" and ResourceLoader.exists(f):
		return f
	return carpeta_de(carpeta) + n

static func carpeta_de(n: String) -> String:
	return str(catalogo().carpetas[n])

## Luz, camara y color de una escena: arte/escenas.json
static func luz(n: String) -> Dictionary:
	if _esc.is_empty():
		_esc = JSON.parse_string(FileAccess.get_file_as_string(ESCENAS))
	if not _esc.has(n):
		push_error("arte/escenas.json no tiene la escena '%s'" % n)
	return _esc.get(n, {"luz": "c9b9a4", "energia": 0.6})

## Caja que ocupa un modelo completo
static func caja(x: Node3D) -> AABB:
	var bb := AABB()
	var primera := true
	for m in x.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var q: Node = m
		while q != x and q != null:
			if q is Node3D:
				t = q.transform * t
			q = q.get_parent()
		var a: AABB = t * m.get_aabb()
		bb = a if primera else bb.merge(a)
		primera = false
	return bb
