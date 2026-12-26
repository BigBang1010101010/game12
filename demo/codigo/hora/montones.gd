extends Node3D
class_name Montones
## Los montones de hojas del camino. Atravesarlos truena, suena más agudo si llevas racha y queda en la cuenta.
## Alguien los vuelve a juntar: esa es la pista que está en todos lados.

var u: UnDia
var lista := []                 # {p, n, vivo, t}
var racha := 0
static var _mallas := []

static func crear(x: UnDia) -> Montones:
	var m := Montones.new()
	m.u = x
	m.name = "Montones"
	x.d.add_child(m)
	return m

## Un montón: loma chica cubierta de hojas sueltas de verdad (cuatro dibujos distintos)
static func malla(k: int) -> Mesh:
	while _mallas.size() < 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + _mallas.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 230:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.92
			var h := 0.44 * exp(-r * r * 2.6) * rng.randf_range(0.55, 1.06) + 0.015
			var c := Vector3(cos(a) * r, h, sin(a) * r)
			# cada hoja sigue más o menos la loma, con su propio desorden
			var n := Vector3(cos(a) * r * 1.5, 1.0, sin(a) * r * 1.5).normalized()
			n = (n + Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.8), rng.randf_range(-1, 1)) * 0.5).normalized()
			var t := n.cross(Vector3(cos(a * 7.0), 0.2, sin(a * 7.0))).normalized()
			var b := n.cross(t)
			var s := rng.randf_range(0.085, 0.135)
			var cual := float(rng.randi() % 4) * 0.25
			var tono := rng.randf_range(0.75, 1.0) * lerpf(0.62, 1.0, clampf(h / 0.4, 0.0, 1.0))
			var pts := [c - t * s - b * s, c + t * s - b * s, c + t * s + b * s, c - t * s + b * s]
			var uv := [Vector2(cual + 0.005, 0), Vector2(cual + 0.245, 0), Vector2(cual + 0.245, 1), Vector2(cual + 0.005, 1)]
			for q in [0, 1, 2, 0, 2, 3]:
				st.set_color(Color(tono, tono, tono))
				st.set_normal((n + Vector3.UP * 0.8).normalized())
				st.set_uv(uv[q])
				st.add_vertex(pts[q])
		_mallas.append(st.commit())
	return _mallas[k % 3]

static var _mt: StandardMaterial3D
static func material() -> Material:
	if _mt == null:
		_mt = StandardMaterial3D.new()
		_mt.albedo_texture = load(Arte.textura("hojas_sueltas.png", "texturas_hd"))
		_mt.vertex_color_use_as_albedo = true
		_mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mt.alpha_scissor_threshold = 0.42
		_mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mt.roughness = 0.85
		_mt.emission_enabled = true
		_mt.emission_texture = _mt.albedo_texture
		_mt.emission_energy_multiplier = 0.22
	return _mt

static func uno(k: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = malla(k)
	n.material_override = material()
	n.visibility_range_end = 95.0
	return n

func pon(puntos: Array) -> void:
	for x in lista:
		x.n.queue_free()
	lista.clear()
	for i in puntos.size():
		var n := uno(i)
		add_child(n)
		n.position = puntos[i]
		n.rotation.y = i * 1.7
		n.scale = Vector3.ONE * (0.9 + 0.25 * ((i * 7) % 5) / 4.0)
		lista.append({"p": puntos[i], "n": n, "vivo": true, "t": 0.0})

## A lo largo de las rutas entre los lugares del día, un poco a un lado y al otro
func reparte(rutas: Array, cada := 15.0) -> void:
	var ps := []
	for r in rutas:
		var c := Rutas.camino(r[0], r[1])
		var s := 0.0
		var meta := cada * 0.7
		for i in range(1, c.size()):
			s += c[i].distance_to(c[i - 1])
			if s > meta:
				meta += cada
				var v := (c[i] - c[i - 1]).normalized()
				var q: Vector3 = c[i] + v.cross(Vector3.UP) * (0.8 if ps.size() % 2 else -0.8)
				q.y = maxf(u.d.m.altura(q.x, q.z), 0.04)
				if ps.all(func(z): return z.distance_to(q) > cada * 0.75):
					ps.append(q)
	pon(ps)

## Ya los volvieron a juntar
func junta() -> void:
	for x in lista:
		if not x.vivo and x.p.distance_to(u.j.global_position) > 14.0:
			x.vivo = true
			x.n.visible = true
			x.n.scale = Vector3.ONE * 1.05

func rotos() -> Array:
	return lista.filter(func(x): return not x.vivo)

func _process(_dt: float) -> void:
	if not visible or u.j == null or u.j.dentro:
		return
	var p := u.j.global_position
	var vel := Vector2(u.j.velocity.x, u.j.velocity.z).length()
	if vel < 1.6:
		return
	for x in lista:
		if x.vivo and absf(x.p.x - p.x) < 1.3 and absf(x.p.z - p.z) < 1.3 and Vector2(x.p.x - p.x, x.p.z - p.z).length() < 1.05:
			truena(x)

func truena(x: Dictionary) -> void:
	x.vivo = false
	x.n.visible = false
	u.g.montones = int(u.g.get("montones", 0)) + 1
	Jugo.toca("h_monton%d" % (randi() % 3), -3, randf_range(0.94, 1.08))
	var r := Jugo.racha("montones", "toque", -13, 12, 9.0)
	Jugo.vibra(14)
	Jugo.estalla(self, x.p + Vector3(0, 0.25, 0), "hoja", 34, 4.6)
	u.ui.salta(str(u.g.montones), x.p + Vector3(0, 1.0, 0), HoraUI.SOL if r > 2 else HoraUI.BLANCO, 40 + mini(r, 6) * 4)
	u.bita.ev("monton", {"r": r})
