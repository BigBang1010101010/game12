extends Node3D
class_name Gente
## Estudiantes de fondo: caminan por rutas reales del campus o platican en
## grupos. Solo se mueven y animan los que estan cerca del jugador.

const ROPA := ["c0283c", "2a62b8", "2f8f5a", "e3a02a", "f2ede2", "1f2430", "e0703a", "7a3fa0", "2fa3a8", "e8a4bc", "8c1f2f", "3d4f8a", "e8c44a", "6b8f3a"]
const PANT := ["8fa0b8", "9fb0c8", "5a6475", "c9b48c", "2a2c33", "e8e2d4", "6b6b70", "7a8f5a"]
const PELO := {"g1": "6b4a30", "g2": "201815", "g3": "1c1715", "g4": "1c1614", "g5": "2a1e18", "g6": "8a5a34", "g7": "1e1714", "g8": "1c1715", "g9": "33231b", "g10": "231a17"}
const BASE := {
	"g1": ["m_claro", "blue", "abrigo", "short01", 1], "g2": ["m_oscuro", "brown", "sudadera", "afro01", 5], "g3": ["m_asia", "brown", "camisa", "short02", 6], "g4": ["m_moreno", "brown", "abrigo", "short04", 4], "g5": ["m_medio", "brown", "sueter", "short01", 5],
	"g6": ["f_claro", "green", "abrigo", "long01", 1], "g7": ["f_oscuro", "brown", "sudadera", "braid01", 5], "g8": ["f_asia", "brown", "camisa", "ponytail01", 6], "g9": ["f_medio", "brown", "sueter", "long01", 5], "g10": ["f_moreno", "brown", "abrigo", "ponytail01", 1]}
var jugador: Node3D
var lista := []
var destinos: Array[Vector3] = []
var alcance := 75.0
var _t := 0.0

static func uno(i: String, rng: RandomNumberGenerator) -> Persona:
	var b: Array = BASE[i]
	Persona.ficha("theo")
	Persona._ficha[i] = {"piel": b[0], "ojo": b[1], "ropa": b[2], "pelo": b[3], "zapato": b[4], "tinte": "808080", "pantalon": "8fa0b8", "color_pelo": PELO[i], "fondo": true}
	return Persona.nueva(i, {"tinte": ROPA[rng.randi() % ROPA.size()], "pantalon": PANT[rng.randi() % PANT.size()]})

func poblar(n: int, grupos: Array, semilla := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for i in n:
		var p := uno("g%d" % (i % 10 + 1), rng)
		add_child(p)
		var a: Vector3 = destinos[rng.randi() % destinos.size()]
		var e := {"p": p, "ruta": PackedVector3Array(), "i": 0, "v": rng.randf_range(1.25, 1.7), "rng": rng, "tipo": "anda"}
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
			var p := uno("g%d" % (k % 10 + 1), rng)
			k += 3
			add_child(p)
			var an := TAU * j / float(g[1]) + 0.4
			p.position = g[0] + Vector3(cos(an), 0, sin(an)) * 0.75
			p.rotation.y = atan2(cos(an), sin(an))
			p.tocar("Hablar" if j == 0 else "Quieto")
			lista.append({"p": p, "tipo": "grupo"})

func _ruta(e: Dictionary) -> void:
	var b: Vector3 = destinos[e.rng.randi() % destinos.size()]
	e.ruta = Rutas.camino(e.p.position, b)
	e.i = 0

func _process(dt: float) -> void:
	_t += dt
	var j := jugador.global_position if jugador else Vector3.ZERO
	for e in lista:
		var p: Persona = e.p
		var d: float = p.position.distance_to(j)
		var ver := d < alcance and is_visible_in_tree()
		if p.visible != ver:
			p.visible = ver
			p.process_mode = Node.PROCESS_MODE_INHERIT if ver else Node.PROCESS_MODE_DISABLED
		if e.tipo != "anda":
			continue
		if e.i >= e.ruta.size():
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
		p.position.y = 0.06
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-dir.x, -dir.z), clampf(dt * 5.0, 0, 1))
		if ver:
			p.tocar("Caminar", 0.2, v / 1.4)
