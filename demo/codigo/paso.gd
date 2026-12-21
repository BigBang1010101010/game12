extends RefCounted
class_name Paso
## Caminos dentro de un edificio: una rejilla de 25 cm sobre el cuarto, marcada donde hay muros
## o muebles a la altura del cuerpo. Sirve para que la flecha del objetivo lleve por las puertas
## en lugar de apuntar a traves de la pared.

const CELDA := 0.25
var grid: AStarGrid2D
var org := Vector3.ZERO
var tam := Vector2i.ZERO

## sala: el diccionario que regresa Interiores (nodo y marcas)
static func de_sala(sala: Dictionary, mundo: World3D) -> Paso:
	var p := Paso.new()
	var base: Vector3 = sala.nodo.global_position
	var mn := Vector2(1e9, 1e9)
	var mx := -mn
	for k in sala.marcas:
		var q: Vector3 = sala.marcas[k][0]
		mn = Vector2(minf(mn.x, q.x), minf(mn.y, q.z))
		mx = Vector2(maxf(mx.x, q.x), maxf(mx.y, q.z))
	mn -= Vector2(5, 5)
	mx += Vector2(5, 5)
	p.org = base + Vector3(mn.x, 0, mn.y)
	p.tam = Vector2i(ceili((mx.x - mn.x) / CELDA), ceili((mx.y - mn.y) / CELDA)).min(Vector2i(200, 200))
	p.grid = AStarGrid2D.new()
	p.grid.region = Rect2i(Vector2i.ZERO, p.tam)
	p.grid.cell_size = Vector2(CELDA, CELDA)
	p.grid.offset = Vector2(p.org.x, p.org.z)
	p.grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	p.grid.update()
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	# angosto a proposito: aqui solo importa por que puerta se pasa, no el ancho exacto
	s.radius = 0.2
	s.height = 1.0
	q.shape = s
	q.collision_mask = 1 | 4
	var ss := mundo.direct_space_state
	for x in p.tam.x:
		for y in p.tam.y:
			q.transform.origin = p.org + Vector3(x * CELDA, 0.9, y * CELDA)
			if not ss.intersect_shape(q, 1).is_empty():
				p.grid.set_point_solid(Vector2i(x, y))
	# junto a muros y muebles cuesta mas: el camino pasa por el centro de las puertas
	for x in p.tam.x:
		for y in p.tam.y:
			var k := Vector2i(x, y)
			if p.grid.is_point_solid(k):
				continue
			for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var w: Vector2i = k + v
				if p.grid.is_in_boundsv(w) and p.grid.is_point_solid(w):
					p.grid.set_point_weight_scale(k, 5.0)
					break
	return p

func _celda(w: Vector3) -> Vector2i:
	var c := Vector2i(roundi((w.x - org.x) / CELDA), roundi((w.z - org.z) / CELDA)).clamp(Vector2i.ZERO, tam - Vector2i.ONE)
	for r in 8:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var k := (c + Vector2i(x, y)).clamp(Vector2i.ZERO, tam - Vector2i.ONE)
				if not grid.is_point_solid(k):
					return k
	return c

func camino(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	for p in grid.get_point_path(_celda(a), _celda(b)):
		r.append(Vector3(p.x, a.y, p.y))
	return r
