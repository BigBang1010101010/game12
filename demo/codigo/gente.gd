extends Node3D
class_name Gente
## Estudiantes de fondo: caminan por rutas reales del campus o platican en
## grupos. Solo se mueven y animan los que estan cerca del jugador.

## Cabeza, piel, ojos, peinados posibles, colores de pelo, estatura y complexion
const BASE := {
	"g1": ["m_claro", "blue", ["corto", "despeinado"], ["6b4a30", "3c2a1c"], 1.02, 0.1], "g2": ["m_oscuro", "brown", ["afro", "rizo_corto"], ["17110e"], 1.03, 0.0],
	"g3": ["m_asia", "brown", ["puas", "corto"], ["15110f"], 0.98, 0.0], "g4": ["m_moreno", "brown", ["corto", "rizado"], ["15100e"], 1.0, 0.25],
	"g5": ["m_medio", "brown", ["rizado", "corto"], ["241811"], 0.99, 0.35], "g6": ["f_claro", "green", ["hombro", "lacio"], ["8a5a34", "b98a4e"], 1.0, 0.0],
	"g7": ["f_oscuro", "brown", ["trenza", "rizado_largo"], ["17100d"], 1.0, 0.3], "g8": ["f_asia", "brown", ["lacio", "cola"], ["14100e"], 0.96, -0.1],
	"g9": ["f_medio", "brown", ["hombro", "cola"], ["2a1b14", "4a2c1a"], 0.97, 0.2], "g10": ["f_moreno", "brown", ["lacio", "trenza"], ["1a120e"], 0.98, 0.1],
	"g11": ["m_pecas", "bluegreen", ["despeinado", "rizado"], ["9a4a22", "a8763c"], 1.05, 0.0], "g12": ["f_pecas", "blue", ["rizado_largo", "cola"], ["a04a20", "7a4426"], 1.02, 0.25],
	"g13": ["m_oscuro", "brown", ["rapado", "rizo_corto"], ["130e0c"], 1.06, 0.3], "g14": ["f_asia", "brown", ["hombro", "lacio"], ["17120f", "4a3020"], 0.95, 0.15],
	"g15": ["m_moreno", "brownlight", ["corto", "rizado"], ["17100d"], 1.01, 0.1], "g16": ["f_oscuro", "brown", ["afro", "rizado"], ["17100d"], 1.01, -0.1]}
const ROPA := ["7d2230", "2f4a6e", "2f5a45", "c08a2e", "e8e2d2", "23262e", "b5583a", "5a4470", "3a7a80", "c98a94", "5c4634", "8a9098", "d8b86a", "66753f", "9fb4c6"]
const PANT := ["48566b", "7f90a6", "3a4252", "a8946f", "2a2c33", "5c4a3a", "6b6b70", "66704e"]
const M := {"arriba": ["sudadera", "sueter", "camisa", "cuello_alto", "cuello_alto", "playera", "sueter_ochos", "nordico"], "abajo": ["jeans", "jeans", "chinos", "pinzas", "cargo", "corto"], "zapatos": ["tenis", "correr", "lona", "cancha", "botines", "altos"]}
const F := {"arriba": ["sudadera", "sueter_ochos", "cuello_alto", "nordico", "playera_f", "rayas", "cuello_alto", "sueter_ochos"], "abajo": ["jeans_f", "rectos", "chinos_f", "lana", "falda_larga", "acampanados", "falda_holanes"], "zapatos": ["tenis", "correr", "lona", "cancha", "botines_f", "flats"]}
const CUANTOS := 16
var jugador: Node3D
var mundo: Mundo
var lista := []
var destinos: Array[Vector3] = []
var alcance := 75.0
var _t := 0.0

static func uno(i: String, rng: RandomNumberGenerator) -> Persona:
	var b: Array = BASE[i]
	var g: Dictionary = M if String(b[0]).begins_with("m") else F
	var de := func(l: Array): return l[rng.randi() % l.size()]
	var gris: String = ["d8d4cc", "9a9690", "3a3a40", "7a2a30"][rng.randi() % 4]
	var at := {"arriba": [de.call(g.arriba), de.call(ROPA)], "abajo": [de.call(g.abajo), de.call(PANT)], "zapatos": [de.call(g.zapatos), gris]}
	# los tenis de lona pesan 154 mil triangulos el par: en la demo del telefono se cambian por otros
	if at.zapatos[0] == "lona" and UnDia.pedido():
		at.zapatos[0] = "correr"
	if rng.randf() < 0.22:
		at["lentes"] = [de.call(["lentes_pasta", "lentes_finos"]), ""]
	if rng.randf() < 0.12:
		at["gorro"] = [de.call(["gorra", "boina", "gorra", "fedora"]), de.call(ROPA)]
	# nadie trae el mismo corte: largo, volumen y uno que otro reflejo
	var corte := {"corte_pelo": 0, "volumen_pelo": [0, 1, 1, 2][rng.randi() % 4]}
	var suyo: Array = Rostro.datos().gente.get(i, [])
	if suyo.size() > 4 and rng.randf() < 0.75:
		var rizado: bool = suyo[4] in ["rizos", "afro_f", "afro", "rizos_cortos", "chongo_alto"]
		corte.peinado = de.call(["rizos", "afro_f", "chongo_alto", "cola", "chongo"] if rizado else ["lacio", "ondas", "melena", "bob", "bob_fleco", "fleco", "cola", "cola_baja", "chongo", "pixie", "chongo_alto"]) if g == F else de.call(["afro", "rizos_cortos"] if rizado else ["lado", "texturizado", "copete", "degradado", "atras", "medio"])
	if g == F and rng.randf() < 0.24:
		corte.merge({"puntas_pelo": de.call(["b5793c", "8a4a26", "d9b27a", "a8342a", "2f6f9e"]), "mechas_pelo": rng.randi() % 3})
	Persona.ficha("theo")
	Persona._ficha[i] = {"piel": b[0], "ojo": b[1], "pelo": de.call(b[2]), "color_pelo": de.call(b[3]), "estatura": b[4] * rng.randf_range(0.985, 1.015), "robusto": b[5], "rasurado": rng.randf_range(0.0, 0.35), "atuendo": at, "fondo": true}
	return Persona.nueva(i, corte)

func poblar(n: int, grupos: Array, semilla := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for i in n:
		var p := uno("g%d" % (i % CUANTOS + 1), rng)
		add_child(p)
		var a: Vector3 = destinos[rng.randi() % destinos.size()]
		var e := {"nombre": "", "carrera": "", "para": 0.0, "p": p, "ruta": PackedVector3Array(), "i": 0, "v": rng.randf_range(1.25, 1.7), "rng": rng, "tipo": "anda"}
		p.position = a
		_ruta(e)
		# arranca a media ruta para que el campus ya este vivo
		if e.ruta.size() > 2:
			e.i = rng.randi() % (e.ruta.size() - 1)
			p.position = e.ruta[e.i]
		lista.append(e)
	var k := 3
	for g in grupos:
		for j in int(g[1]):
			var p := uno("g%d" % (k % CUANTOS + 1), rng)
			k += 3
			add_child(p)
			var an := TAU * j / float(g[1]) + 0.4
			p.position = g[0] + Vector3(cos(an), 0, sin(an)) * 0.75
			p.rotation.y = atan2(cos(an), sin(an))
			p.tocar("Hablar" if j == 0 else "Quieto")
			lista.append({"p": p, "tipo": "grupo", "nombre": "", "carrera": "", "para": 0.0, "base": "Hablar" if j == 0 else "Quieto", "giro": p.rotation.y})

## Nombre y carrera para cada quien; siempre los mismos porque salen en orden
func nombrar() -> void:
	var g: Dictionary = Datos.de("armario").gente
	var k := {"m": 0, "f": 0}
	for e in lista:
		var l: Array = g[e.p.genero]
		var x: Array = l[k[e.p.genero] % l.size()]
		e.nombre = x[0] if k[e.p.genero] < l.size() else x[0] + " " + "ABCDEFG"[k[e.p.genero] % 7] + "."
		e.carrera = x[1]
		k[e.p.genero] += 1

## A donde va la gente segun la hora: clases en la manana, comida al mediodia, casa en la noche.
## Los indices son los de destinos (director.gd): oficina, entrada, capilla, dormitorio, patio, plaza, escalinata, ciencias, comedor
var hora := 10.0
func _pesos() -> Array:
	if hora < 9.0: return [2, 1, 2, 4, 2, 1, 3, 3, 5]
	if hora < 12.0: return [2, 1, 2, 1, 3, 2, 5, 6, 1]
	if hora < 14.5: return [1, 2, 1, 1, 3, 4, 2, 2, 8]
	if hora < 18.0: return [1, 2, 1, 2, 5, 3, 3, 4, 1]
	return [0, 2, 1, 6, 1, 3, 1, 1, 6]

func _elige(rng: RandomNumberGenerator, meta := -1) -> Vector3:
	if meta >= 0 and meta < destinos.size() and rng.randf() < 0.8:
		return destinos[meta] + Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0))
	var w := _pesos()
	var n := mini(w.size(), destinos.size())
	var tot := 0
	for i in n: tot += w[i]
	var k := rng.randi() % maxi(tot, 1)
	for i in n:
		k -= w[i]
		if k < 0:
			return destinos[i] + Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
	return destinos[0]

func _ruta(e: Dictionary) -> void:
	var b := _elige(e.rng, int(e.get("meta", -1)))
	e.erase("meta")
	e.ruta = Rutas.camino(e.p.position, b)
	e.i = 0

func _process(dt: float) -> void:
	_t += dt
	if mundo:
		hora = mundo.hora
	var j := jugador.global_position if jugador else Vector3.ZERO
	for e in lista:
		if e.has("prestado") or not is_visible_in_tree():
			continue
		var p: Persona = e.p
		var d: float = p.position.distance_to(j)
		var ver := d < alcance and is_visible_in_tree()
		if p.visible != ver:
			p.visible = ver
			p.process_mode = Node.PROCESS_MODE_INHERIT if ver else Node.PROCESS_MODE_DISABLED
		# se detuvo a saludar
		if e.para > 0.0:
			e.para -= dt
			if e.para <= 0.0:
				p.gesto = ""
				if e.tipo == "grupo":
					p.tocar(e.base, 0.4)
					p.rotation.y = e.giro
			continue
		if e.tipo != "anda":
			continue
		if e.i >= e.ruta.size():
			# al llegar se queda un rato: mira alrededor, busca algo o platica con quien este cerca
			if not e.has("espera"):
				e.espera = e.rng.randf_range(4.0, 16.0)
				var otro: Persona = null
				for x in lista:
					if x.p != p and x.tipo == "anda" and x.has("espera") and x.p.position.distance_to(p.position) < 3.0:
						otro = x.p
				if otro:
					var h2 := otro.position - p.position
					p.rotation.y = atan2(-h2.x, -h2.z)
					otro.rotation.y = p.rotation.y + PI
					p.tocar("Hablar", 0.4)
				else:
					p.tocar("Quieto", 0.4)
			e.espera -= dt
			if e.espera > 0.0:
				continue
			e.erase("espera")
			_ruta(e)
			if e.ruta.is_empty():
				p.position = destinos[0]
			continue
		var m: Vector3 = e.ruta[e.i] - p.position
		m.y = 0
		if m.length() < 0.6:
			e.i += 1
			continue
		var dir := m.normalized()
		var v: float = e.v
		# cede el paso al jugador
		var h := j - p.position
		h.y = 0
		if h.length() < 1.3 and h.normalized().dot(dir) > 0.2:
			dir = (dir + dir.cross(Vector3.UP) * 1.4).normalized()
			v *= 0.6
		p.position += dir * v * dt
		p.position.y = lerpf(p.position.y, maxf(mundo.altura(p.position.x, p.position.z), 0.06) if mundo else 0.06, 0.3)
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-dir.x, -dir.z), clampf(dt * 5.0, 0, 1))
		if ver:
			p.tocar("Caminar", 0.2, v / 1.4)
