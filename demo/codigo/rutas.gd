extends RefCounted
class_name Rutas
## Por donde se puede caminar en el campus. La cuadricula viene horneada en
## demo/datos/nav.bin (ver hornear_nav.gd) y el tipo de piso en piso.bin.

const X0 := -200.0
const Z0 := -310.0
const ANCHO := 180
const ALTO := 205
const C := 2.0
static var _a: AStarGrid2D
static var _piso: PackedByteArray

static func _piso_crudo(x: float, z: float) -> int:
	if _piso.is_empty():
		_piso = FileAccess.get_file_as_bytes("res://demo/datos/piso.bin")
	var c := floori(x + 200.0)
	var f := floori(100.0 - z)
	if c < 0 or c >= 360 or f < 0 or f >= 410:
		return 0
	return _piso[f * 360 + c]

## 0 pasto, 1 asfalto, 2 grava, 3 adoquin, 4 losa
static func piso(p: Vector3) -> int:
	return 4 if p.y > 0.3 else _piso_crudo(p.x, p.z)

static func malla() -> AStarGrid2D:
	if _a:
		return _a
	_a = AStarGrid2D.new()
	_a.region = Rect2i(0, 0, ANCHO, ALTO)
	_a.cell_size = Vector2(C, C)
	_a.offset = Vector2(X0 + 1.0, Z0 + 1.0)
	_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_a.update()
	var b := FileAccess.get_file_as_bytes("res://demo/datos/nav.bin")
	for i in b.size():
		var id := Vector2i(i % ANCHO, i / ANCHO)
		if b[i] == 0:
			_a.set_point_solid(id)
		elif _piso_crudo(X0 + id.x * C + 1.0, Z0 + id.y * C + 1.0) == 0:
			_a.set_point_weight_scale(id, 2.6)
	return _a

static func celda(p: Vector3) -> Vector2i:
	var g := malla()
	var c := Vector2i(clampi(floori((p.x - X0) / C), 0, ANCHO - 1), clampi(floori((p.z - Z0) / C), 0, ALTO - 1))
	if not g.is_point_solid(c):
		return c
	for r in range(1, 12):
		var mejor := Vector2i(-1, -1)
		var d := INF
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if g.is_in_boundsv(q) and not g.is_point_solid(q) and Vector2(x, y).length() < d:
					d = Vector2(x, y).length()
					mejor = q
		if mejor.x >= 0:
			return mejor
	return c

static func camino(a: Vector3, b: Vector3) -> PackedVector3Array:
	var r := PackedVector3Array()
	for p in malla().get_point_path(celda(a), celda(b)):
		r.append(Vector3(p.x, 0, p.y))
	# suaviza las esquinas de la cuadricula
	for _k in 2:
		for i in range(1, r.size() - 1):
			r[i] = r[i] * 0.5 + (r[i - 1] + r[i + 1]) * 0.25
	return r
