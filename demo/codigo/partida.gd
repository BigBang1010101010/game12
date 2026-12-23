extends RefCounted
class_name Partida
## Todo lo que el juego recuerda de esta partida: un solo diccionario plano.
## Lo que sabe cada personaje se guarda como "sabe.<personaje>.<dato>".

const UNIVERSIDAD := "Harvard University"
const CORTO := "Harvard"
const ARCHIVO := "user://wexcombe.json"
static var v := {}
static var cfg := {"sens": 1.0, "volumen": 0.8, "tunel": 1.0, "calidad": Graficos.calidad_inicial(), "invertir": false}
static var paises: Dictionary
static var historias: Dictionary

static func nueva() -> void:
	v = {"escena": "maleta", "nombre": "", "pais": "mexico", "genero": "m", "cuerpo": "jm2", "historia": "cohetes", "tunel": 0.0, "t0": Time.get_ticks_msec()}

static func datos() -> void:
	if paises.is_empty():
		paises = Mundo.leer_json("res://demo/datos/paises.json")
		historias = Mundo.leer_json("res://demo/datos/historias.json")

static func guardar() -> void:
	var f := FileAccess.open(ARCHIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"v": v, "cfg": cfg}))

static func hay() -> bool:
	var d = _leer()
	return d is Dictionary and d.get("v", {}).get("escena", "maleta") not in ["maleta", "fin"]

static func _leer():
	if not FileAccess.file_exists(ARCHIVO):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(ARCHIVO))

static func cargar(partida := true) -> void:
	var d = _leer()
	if d is Dictionary:
		cfg.merge(d.get("cfg", {}), true)
		if partida:
			v = d.get("v", {})

static func num(k: String) -> float:
	var x = v.get(k, 0)
	return float(x) if x is float or x is int else (1.0 if x else 0.0)

static func suma(k: String, n := 1.0) -> void:
	v[k] = num(k) + n

## Condicion escrita en los guiones: "a & !b & pais=mexico & veces>2"
static func cumple(c: String) -> bool:
	for p in c.split("&", false):
		p = p.strip_edges()
		var neg := p.begins_with("!")
		if neg:
			p = p.substr(1)
		var r: bool
		if ">" in p:
			var a := p.split(">")
			r = num(a[0].strip_edges()) > float(a[1])
		elif "=" in p:
			var a := p.split("=")
			r = str(v.get(a[0].strip_edges(), "")) == a[1].strip_edges()
		else:
			var x = v.get(p, 0)
			r = (x is String and x != "") or (not x is String and num(p) > 0.0)
		if r == neg:
			return false
	return true

## Efectos: "tunel-0.05, sabe.walter.nombre=1, recordaron+1"
static func efectos(e: String) -> void:
	for p in e.split(",", false):
		p = p.strip_edges()
		var m := RegEx.create_from_string("^([\\w.]+)\\s*([=+-])\\s*(.+)$").search(p)
		if m == null:
			v[p] = 1
			continue
		var k := m.get_string(1)
		var s := m.get_string(3)
		match m.get_string(2):
			"=": v[k] = float(s) if s.is_valid_float() else s
			"+": suma(k, float(s))
			"-": suma(k, -float(s))
		if k == "tunel":
			v.tunel = clampf(v.tunel, 0.0, 1.0)

## Sustituye <nombre>, <plato>... y elige genero en <o|a>
static func texto(t: String) -> String:
	if not "<" in t:
		return t
	datos()
	var r := RegEx.create_from_string("<([^<>]*)>")
	var m := r.search(t)
	while m:
		var c := m.get_string(1)
		var s: String
		if "|" in c:
			s = c.split("|")[1 if v.get("genero", "m") == "f" else 0]
		elif c == "universidad":
			s = UNIVERSIDAD
		elif c == "u":
			s = CORTO
		elif v.has(c):
			s = str(v[c])
		else:
			s = str(paises[v.pais].get(c, "?" + c + "?"))
		t = t.substr(0, m.get_start()) + s + t.substr(m.get_end())
		m = r.search(t)
	return t
