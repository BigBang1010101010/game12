extends Node3D
class_name BoteOcho
## Un bote de ocho con timonel: casco, soportes, remos y tripulación. Avanza hacia -Z y todos
## reman viendo hacia atrás (+Z), como de verdad. rema(f) acomoda a los ocho: f = 0 las palas
## entran al agua, f = JALON salen; de ahí a 1 el cuerpo regresa.

const ASIENTO0 := -5.6         # z del asiento de la proa
const PASO := 1.45
const PERNO := Vector3(0.80, 0.20, 0.12)   # donde gira el remo, medido desde el asiento
const PALA := 2.66             # del perno al centro de la pala
const JALON := 0.43            # parte de la palada con la pala en el agua
const AGUA := -0.21
const LARGO := 8.8
const ENTRA := 0.70             # angulo del remo cuando la pala entra (40 grados hacia la proa)
const SALE := -0.50            # y cuando sale

var gente: Array = []
var timonel: Persona
var _voz := 0.0

## Quien rema: guarda sus huesos y resuelve cuerpo, piernas y brazos en cada cuadro
class Remero:
	var p: Persona
	var k: Skeleton3D
	var z := 0.0
	var lado := 1.0
	var e := 1.0
	var h := {}
	var q := {}
	var lp := Vector3.ZERO     # del punto del bote al esqueleto
	var piv: Node3D
	var remo: Node3D
	var asiento: Node3D
	var brazo := 0.53
	var pierna := 0.87
	var pie := 0.4             # z de los tobillos en la tablilla
	var fin_z := -0.42         # z de la cadera al final del jalon
	var pies := {}
	var tarde := 0.0           # cuanto va atrasado (0 a 1 de palada)
	var angulo := 0.0

	var _nace := 0
	var listo := false

	func _init(per: Persona, zz: float, ld: float) -> void:
		p = per
		k = p.esqueleto
		z = zz
		lado = ld
		e = p.modelo.scale.x
		_nace = Engine.get_process_frames()
		p.actual = "Remo"
		if p.porte:
			p.porte.libre = [false, false]

	## Toma medidas. El esqueleto da posiciones buenas hasta que ya paso un cuadro desde que se creo
	func preparar() -> bool:
		if listo:
			return true
		if Engine.get_process_frames() < _nace + 2:
			return false
		listo = true
		for n in ["Root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
				"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r", "middle_01_l", "index_01_l", "pinky_01_l", "middle_01_r", "index_01_r", "pinky_01_r"]:
			h[n] = k.find_bone(n)
			q[n] = k.get_bone_pose_rotation(h[n])
		brazo = (k.get_bone_global_rest(h.upperarm_l).origin.distance_to(k.get_bone_global_rest(h.lowerarm_l).origin) + k.get_bone_global_rest(h.lowerarm_l).origin.distance_to(k.get_bone_global_rest(h.hand_l).origin))
		pierna = (k.get_bone_global_rest(h.thigh_l).origin.distance_to(k.get_bone_global_rest(h.calf_l).origin) + k.get_bone_global_rest(h.calf_l).origin.distance_to(k.get_bone_global_rest(h.foot_l).origin))
		for l in ["l", "r"]:
			pies[l] = Quaternion(Vector3.RIGHT, -0.72) * k.get_bone_global_rest(h["foot_" + l]).basis.get_rotation_quaternion()
			_cierra(l)
		if piv:
			medir()
		return true

	## Un punto del bote (medido desde el asiento) en medidas del esqueleto
	func sk(v: Vector3) -> Vector3:
		return (v + lp) / e

	func _g(n: String) -> Vector3:
		return k.get_bone_global_pose(h[n]).origin

	func _gira(n: String, global_: Quaternion) -> void:
		var pa := k.get_bone_parent(h[n])
		k.set_bone_pose_rotation(h[n], (k.get_bone_global_pose(pa).basis.get_rotation_quaternion().inverse() * global_).normalized())

	func _apunta(n: String, de: Vector3, a: Vector3) -> void:
		_gira(n, Quaternion(de.normalized(), a.normalized()) * k.get_bone_global_pose(h[n]).basis.get_rotation_quaternion())

	## Dos huesos que llegan a un punto; polo = hacia donde se dobla
	func alcanza(a: String, b: String, c: String, meta: Vector3, polo: Vector3) -> void:
		k.set_bone_pose_rotation(h[a], q[a])
		k.set_bone_pose_rotation(h[b], q[b])
		var A := _g(a)
		var B := _g(b)
		var C := _g(c)
		var la := A.distance_to(B)
		var lb := B.distance_to(C)
		var dir := (meta - A).normalized()
		var di := clampf(A.distance_to(meta), 0.06, (la + lb) * 0.997)
		var co := clampf((la * la + di * di - lb * lb) / (2.0 * la * di), -1.0, 1.0)
		var pq := (polo - dir * polo.dot(dir)).normalized()
		_apunta(a, B - A, dir * co + pq * sqrt(1.0 - co * co))
		B = _g(b)
		C = _g(c)
		_apunta(b, C - B, A + dir * di - B)

	## La mano toma el mango: hacia donde van los dedos y hacia donde mira la palma
	func _mano(l: String, dedos: Vector3, palma: Vector3) -> void:
		var o := _g("hand_" + l)
		var f := (_g("middle_01_" + l) - o).normalized()
		var n := f.cross(_g("index_01_" + l) - _g("pinky_01_" + l)).normalized() * (1.0 if l == "l" else -1.0)
		var de := Basis(f, n, f.cross(n))
		var f2 := dedos.normalized()
		var n2 := (palma - f2 * palma.dot(f2)).normalized()
		_gira("hand_" + l, Quaternion((Basis(f2, n2, f2.cross(n2)) * de.inverse()).orthonormalized()) * k.get_bone_global_pose(h["hand_" + l]).basis.get_rotation_quaternion())

	## Los dedos se cierran una vez y se quedan asi
	func _cierra(l: String) -> void:
		var o := _g("hand_" + l)
		var f := (_g("middle_01_" + l) - o).normalized()
		var n := f.cross(_g("index_01_" + l) - _g("pinky_01_" + l)).normalized() * (1.0 if l == "l" else -1.0)
		var eje := f.cross(n).normalized()
		for d in [["index", 0.75], ["middle", 0.85], ["ring", 0.90], ["pinky", 0.95], ["thumb", 0.25]]:
			for j in 3:
				var i := k.find_bone("%s_0%d_%s" % [d[0], j + 1, l])
				if i < 0:
					continue
				var pa := k.get_bone_global_pose(k.get_bone_parent(i)).basis.get_rotation_quaternion()
				var g := k.get_bone_global_pose(i).basis.get_rotation_quaternion()
				k.set_bone_pose_rotation(i, (pa.inverse() * (Quaternion(eje, d[1] * [1.0, 1.15, 0.8][j]) * g)).normalized())

	## Busca donde queda la cadera al final y a que distancia va la tablilla para que las piernas alcancen justo
	func medir() -> void:
		_espalda(1.0)
		var medio := (_g("upperarm_l") + _g("upperarm_r")) * 0.5 * e - lp
		fin_z = PERNO.z + 0.91 * sin(BoteOcho.SALE) - 0.285 * e - (medio.z - _g("pelvis").z * e + lp.z)
		var menor := 9.0
		for i in 40:
			menor = minf(menor, _cadera(i / 40.0))
		pie = menor + sqrt(maxf(pow(pierna * e * 0.985, 2.0) - 0.0256, 0.01))

	## Inclinacion del cuerpo: 0 = adelante (entran las palas), 1 = atras
	func _espalda(es: float) -> void:
		k.set_bone_pose_rotation(h.pelvis, q.pelvis)
		_gira("pelvis", Quaternion(Vector3.RIGHT, lerpf(0.15, -0.32, es)) * k.get_bone_global_pose(h.pelvis).basis.get_rotation_quaternion())
		var gira := 0.13 * lado * (1.0 - es * 1.25)
		for n in ["spine_01", "spine_02", "spine_03"]:
			k.set_bone_pose_rotation(h[n], q[n] * Quaternion(Vector3.RIGHT, lerpf(0.07, -0.10, es)) * Quaternion(Vector3.UP, gira))
		for n in ["neck_01", "head"]:
			k.set_bone_pose_rotation(h[n], q[n] * Quaternion(Vector3.RIGHT, lerpf(-0.14, 0.19, es)) * Quaternion(Vector3.UP, -gira * 1.2))

	func _pelvis(z_: float) -> void:
		k.set_bone_pose_position(h.pelvis, k.get_bone_global_pose(h.Root).affine_inverse() * sk(Vector3(0.0, 0.10, z_)))

	static func avance(f: float) -> float:
		return f / BoteOcho.JALON if f < BoteOcho.JALON else 1.0 - (f - BoteOcho.JALON) / (1.0 - BoteOcho.JALON)

	## Todos llevan el remo en el mismo angulo; el cuerpo de cada quien se acomoda para alcanzarlo
	func _cadera(f: float) -> float:
		var x := avance(f)
		var br := smoothstep(0.52, 1.0, x)
		angulo = lerpf(BoteOcho.ENTRA, BoteOcho.SALE, lerpf(x, smoothstep(0.0, 1.0, x), 0.7))
		# altura de la pala: entra rapido, corre tapada y sale
		var entra := 0.0
		if f > 0.5:
			entra = smoothstep(0.955, 1.0, f)
		else:
			entra = 1.0 - smoothstep(BoteOcho.JALON - 0.035, BoteOcho.JALON + 0.035, f)
		u = Vector3(-lado * cos(angulo), (PERNO.y - (BoteOcho.AGUA + lerpf(0.17, -0.045, entra))) / PALA, sin(angulo)).normalized()
		_pelvis(0.0)
		_espalda(smoothstep(0.22, 0.86, x))
		# con los brazos estirados la cadera queda donde el mango la deja; al final los brazos lo traen al cuerpo
		var dz := []
		for l in ["l", "r"]:
			var S := _g("upperarm_" + l) * e - lp
			var W := _muneca(1.04 if (l == "l") != (lado > 0.0) else 0.76)
			dz.append(W.z - S.z - sqrt(maxf(pow(brazo * e * 0.985, 2.0) - pow(W.x - S.x, 2.0) - pow(W.y - S.y, 2.0), 0.01)))
		var h2 := clampf(0.5 + 0.5 * (dz[1] - dz[0]) / 0.05, 0.0, 1.0)
		var tope := lerpf(dz[0], dz[1], h2) + 0.05 * h2 * (1.0 - h2)
		return lerpf(tope, maxf(fin_z, tope), br)

	var u := Vector3.BACK
	## Donde va la muneca de la mano que toma el mango a "m" metros del perno
	func _muneca(m: float) -> Vector3:
		return Vector3(PERNO.x * lado, PERNO.y, PERNO.z) + u * m - Vector3(lado * sin(angulo), 0.0, cos(angulo)) * 0.085 + Vector3(0.0, 0.030, 0.0)

	func rema(fase: float) -> void:
		if not preparar():
			return
		var f := fposmod(fase - tarde, 1.0)
		var za := _cadera(f)
		_pelvis(za)
		for l in ["l", "r"]:
			var s := 1.0 if l == "l" else -1.0
			alcanza("thigh_" + l, "calf_" + l, "foot_" + l, sk(Vector3(0.095 * s, -0.06, pie)), Vector3(0.38 * s, 1.0, 0.0))
			_gira("foot_" + l, pies[l])
		asiento.position.z = z + za + 0.05
		# el perno mira hacia afuera por -Z; el remo gira sobre si mismo al salir (pala acostada)
		var acuesta := smoothstep(BoteOcho.JALON + 0.01, BoteOcho.JALON + 0.10, f) * (1.0 - smoothstep(0.84, 0.95, f))
		piv.basis = Basis.looking_at(-u, Vector3.UP)
		remo.rotation.z = acuesta * PI * 0.5 * lado
		var ade := Vector3(lado * sin(angulo), 0.0, cos(angulo))
		for l in ["l", "r"]:
			var s := 1.0 if l == "l" else -1.0
			alcanza("upperarm_" + l, "lowerarm_" + l, "hand_" + l, sk(_muneca(1.04 if s != lado else 0.76)), Vector3(0.55 * s, -0.75, -0.55))
			_mano(l, ade + Vector3(0.0, -0.12, 0.0), Vector3(0.0, -1.0, 0.0))

# ------------------------------------------------------------------ armar

static func crear(padre: Node3D, tripulacion: Array, tim: Persona) -> BoteOcho:
	var b := BoteOcho.new()
	padre.add_child(b)
	b._casco()
	b._herrajes()
	for k in 8:
		b._remero(tripulacion[k], k)
	if tim:
		b._timonel(tim)
	return b

static func z_de(k: int) -> float:
	return ASIENTO0 + k * PASO

static func lado_de(k: int) -> float:
	return 1.0 if k % 2 == 0 else -1.0

static func _mat(c: String, rug := 0.45, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rug
	m.metallic = metal
	return m

static func _ancho(z: float) -> float:
	return 0.292 * pow(maxf(1.0 - pow(absf(z / LARGO), 2.7), 0.0), 0.72)

static func _borda(z: float) -> float:
	return 0.035 + 0.055 * pow(absf(z / LARGO), 3.0)

## El casco: secciones redondas que se afilan hacia las puntas. La franja sale de una textura chica
func _casco() -> void:
	var zs := []
	for i in 61:
		var u := -1.0 + i / 30.0
		zs.append(LARGO * signf(u) * (1.0 - pow(1.0 - absf(u), 1.35)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	var pt := func(z: float, j: int) -> Vector3:
		var a := PI * j / N
		var y0 := _borda(z)
		var y1 := AGUA - 0.13 * pow(maxf(1.0 - pow(absf(z / LARGO), 2.4), 0.0), 0.8) - 0.01
		return Vector3(cos(a) * _ancho(z), lerpf(y0, y1, pow(sin(a), 0.62)), z)
	for i in zs.size():
		for j in N + 1:
			var a := PI * j / N
			st.set_uv(Vector2(zs[i] * 0.2, pow(sin(a), 0.62)))
			st.add_vertex(pt.call(zs[i], j))
	for i in zs.size() - 1:
		for j in N:
			var a := i * (N + 1) + j
			var b := a + N + 1
			for q in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(q)
	st.generate_normals()
	var im := Image.create(4, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		var v := y / 255.0
		var c := Color("efe8da")
		if v < 0.045:
			c = Color("d9c9a8")
		elif v < 0.36:
			c = Color("8f1b2c")
		elif v < 0.40:
			c = Color("d8b25a")
		for x in 4:
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	var m := _mat("ffffff", 0.22)
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.08
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(st.commit(), m)

	# cubiertas de proa y popa, un poco abombadas
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tr in [[-LARGO, -6.45], [6.75, LARGO]]:
		var base := []
		for i in 15:
			var z := lerpf(tr[0], tr[1], i / 14.0)
			var fila := []
			for j in 9:
				var x := -1.0 + j / 4.0
				fila.append(Vector3(x * _ancho(z), _borda(z) + 0.045 * (1.0 - x * x) * minf(1.0, _ancho(z) * 5.0) + 0.004, z))
			base.append(fila)
		for i in 14:
			for j in 8:
				for v in [base[i][j], base[i][j + 1], base[i + 1][j], base[i][j + 1], base[i + 1][j + 1], base[i + 1][j]]:
					st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mc := _mat("e9e1d0", 0.35)
	mc.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(st.commit(), mc)

	# por dentro: paredes que bajan al piso, y el filo de la borda
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sec := func(z: float) -> Array:
		var w := _ancho(z)
		var y := _borda(z)
		return [Vector3(w - 0.030, y, z), Vector3(w * 0.90 - 0.02, -0.09, z), Vector3(w * 0.62, -0.19, z), Vector3(-w * 0.62, -0.19, z), Vector3(-w * 0.90 + 0.02, -0.09, z), Vector3(-w + 0.030, y, z)]
	for i in 26:
		var z0 := lerpf(-6.45, 6.75, i / 26.0)
		var z1 := lerpf(-6.45, 6.75, (i + 1) / 26.0)
		var A: Array = sec.call(z0)
		var B: Array = sec.call(z1)
		for j in 5:
			for v in [A[j], B[j], A[j + 1], A[j + 1], B[j], B[j + 1]]:
				st.add_vertex(v)
		for s in [1.0, -1.0]:
			var a0 := Vector3(s * (_ancho(z0) + 0.008), _borda(z0) + 0.012, z0)
			var a1 := Vector3(s * (_ancho(z0) - 0.036), _borda(z0) + 0.012, z0)
			var b0 := Vector3(s * (_ancho(z1) + 0.008), _borda(z1) + 0.012, z1)
			var b1 := Vector3(s * (_ancho(z1) - 0.036), _borda(z1) + 0.012, z1)
			for v in [a0, a1, b0, a1, b1, b0]:
				sf.add_vertex(v)
	st.generate_normals()
	sf.generate_normals()
	var mi := _mat("3a332c", 0.7)
	mi.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(st.commit(), mi)
	var mf := _mat("b98a55", 0.35)
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pon(sf.commit(), mf)

func _pon(malla: Mesh, m: Material) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = malla
	x.material_override = m
	add_child(x)
	return x

## Tubos entre dos puntos
static func _tubo(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, n := 8) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	for i in n:
		var c0 := u * cos(TAU * i / n) + w * sin(TAU * i / n)
		var c1 := u * cos(TAU * (i + 1) / n) + w * sin(TAU * (i + 1) / n)
		for q in [[a, c0, r0], [b, c0, r1], [a, c1, r0], [a, c1, r0], [b, c0, r1], [b, c1, r1]]:
			st.set_normal(q[1])
			st.add_vertex(q[0] + q[1] * q[2])

## Rieles, tablillas y los soportes de aluminio de cada remo: todo lo que no se mueve
func _herrajes() -> void:
	var al := SurfaceTool.new()
	al.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 8:
		var z := z_de(k)
		var l := lado_de(k)
		var pn := Vector3(PERNO.x * l, PERNO.y, z + PERNO.z)
		var bo := _borda(z)
		var w := _ancho(z)
		for q in [[-0.30, 0.0], [0.26, 0.0], [0.72, 0.012]]:
			_tubo(al, Vector3(l * w * 0.98, bo + 0.02 + q[1], pn.z + q[0]), pn + Vector3(-0.012 * l, -0.055, 0.0), 0.013, 0.010)
		_tubo(al, pn + Vector3(0, -0.085, 0), pn + Vector3(0, 0.085, 0), 0.010, 0.010)
		_tubo(al, pn + Vector3(0, -0.060, 0), pn + Vector3(0, -0.035, 0), 0.034, 0.034)
		for s in [-0.12, 0.12]:
			_tubo(al, Vector3(s, -0.035, z - 0.62), Vector3(s, -0.035, z + 0.26), 0.010, 0.010, 6)
		# travesano
		_tubo(al, Vector3(-w * 0.92, -0.02, z + 0.36), Vector3(w * 0.92, -0.02, z + 0.36), 0.014, 0.014, 6)
	_pon(al.commit(), _mat("c9ccd0", 0.28, 0.85))
	var o := MultiMesh.new()
	o.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.32, 0.30, 0.018)
	o.mesh = bm
	o.instance_count = 8
	for k in 8:
		o.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, 0.82), Vector3(0, -0.075, z_de(k) + 0.47)))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = o
	mm.material_override = _mat("24211f", 0.6)
	add_child(mm)

static var _malla_remo: ArrayMesh
## Remo completo a lo largo de Z: +Z es el mango (adentro) y -Z la pala
static func _remo() -> ArrayMesh:
	if _malla_remo:
		return _malla_remo
	var cana := SurfaceTool.new()
	cana.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo(cana, Vector3(0, 0, 0.62), Vector3(0, 0, -0.9), 0.021, 0.021, 12)
	_tubo(cana, Vector3(0, 0, -0.9), Vector3(0, 0, -2.40), 0.021, 0.014, 12)
	var mango := SurfaceTool.new()
	mango.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tubo(mango, Vector3(0, 0, 1.16), Vector3(0, 0, 0.62), 0.0175, 0.0185, 12)
	_tubo(mango, Vector3(0, 0, 0.09), Vector3(0, 0, -0.13), 0.030, 0.030, 12)
	# la pala: cuchara ancha, con el borde de abajo mas caido y una curva suave a lo largo
	var pala := SurfaceTool.new()
	pala.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punta := SurfaceTool.new()
	punta.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per := [[-2.36, 0.016, -0.016], [-2.44, 0.045, -0.040], [-2.50, 0.080, -0.085], [-2.56, 0.100, -0.125], [-2.64, 0.110, -0.142], [-2.74, 0.113, -0.146], [-2.76, 0.113, -0.146], [-2.86, 0.108, -0.142], [-2.925, 0.090, -0.125]]
	for i in per.size() - 1:
		var A: Array = per[i]
		var B: Array = per[i + 1]
		var s: SurfaceTool = punta if i >= 6 else pala
		for j in 4:
			var y := func(q: Array, m: int) -> Vector3:
				var v := lerpf(q[1], q[2], m / 4.0)
				var c: float = (v - (q[1] + q[2]) * 0.5) / maxf((q[1] - q[2]) * 0.5, 0.01)
				return Vector3(0.030 * pow(clampf((-q[0] - 2.36) / 0.56, 0.0, 1.0), 1.4) - 0.016 * (1.0 - c * c), v, q[0])
			for v in [y.call(A, j), y.call(A, j + 1), y.call(B, j), y.call(A, j + 1), y.call(B, j + 1), y.call(B, j)]:
				s.add_vertex(v)
	pala.generate_normals()
	punta.generate_normals()
	var am := ArrayMesh.new()
	for x in [[cana, _mat("17171a", 0.30)], [mango, _mat("c79a63", 0.6)], [pala, _mat("9c1c30", 0.28)], [punta, _mat("f3ecdf", 0.28)]]:
		x[1].cull_mode = BaseMaterial3D.CULL_DISABLED
		x[0].set_material(x[1])
		x[0].commit(am)
	_malla_remo = am
	return am

func _remero(p: Persona, k: int) -> void:
	add_child(p)
	p.position = Vector3(0, -0.2, z_de(k))
	p.rotation.y = PI
	Nado.preparar(p, "Sentado")
	var r := Remero.new(p, z_de(k), lado_de(k))
	r.lp = Vector3(0.0, 0.2, 0.0)
	var piv := Node3D.new()
	piv.position = Vector3(PERNO.x * r.lado, PERNO.y, r.z + PERNO.z)
	add_child(piv)
	var re := MeshInstance3D.new()
	re.mesh = _remo()
	piv.add_child(re)
	r.piv = piv
	r.remo = re
	var asi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.022, 0.20)
	asi.mesh = bm
	asi.material_override = _madera
	asi.position = Vector3(0, -0.005, r.z)
	add_child(asi)
	r.asiento = asi
	gente.append(r)

static var _madera := _mat("a9774a", 0.45)

## Va sentado en la popa viendo hacia adelante, con las manos en las cuerdas del timon
var _tim: Remero
func _timonel(p: Persona) -> void:
	add_child(p)
	timonel = p
	p.position = Vector3(0, -0.23, 6.18)
	Nado.preparar(p, "Sentado")
	_tim = Remero.new(p, 0.0, 1.0)

## late: cuanto se mece con el jalon del bote
func _lleva(late: float) -> void:
	if _tim == null or not _tim.preparar():
		return
	var r := _tim
	var e := r.e
	var k := r.k
	var sk := func(v: Vector3) -> Vector3: return Vector3(v.x, v.y + 0.23, v.z) / e
	k.set_bone_pose_position(r.h.pelvis, k.get_bone_global_pose(r.h.Root).affine_inverse() * sk.call(Vector3(0, -0.03, 0.0)))
	for n in ["spine_01", "spine_02", "spine_03"]:
		k.set_bone_pose_rotation(r.h[n], r.q[n] * Quaternion(Vector3.RIGHT, 0.04 + late * 0.05))
	k.set_bone_pose_rotation(r.h.neck_01, r.q.neck_01 * Quaternion(Vector3.RIGHT, -0.05 - late * 0.10))
	for l in ["l", "r"]:
		var s := 1.0 if l == "l" else -1.0
		r.alcanza("thigh_" + l, "calf_" + l, "foot_" + l, sk.call(Vector3(0.12 * s, -0.10, 0.52 * e)), Vector3(0.40 * s, 1.0, 0.0))
		r._gira("foot_" + l, Quaternion(Vector3.RIGHT, 0.45) * r.pies[l])
		r.alcanza("upperarm_" + l, "lowerarm_" + l, "hand_" + l, sk.call(Vector3(0.27 * s, 0.11, 0.20)), Vector3(0.75 * s, -0.4, -0.5))
		r._mano(l, Vector3(-0.15 * s, -0.25, 1.0), Vector3(-0.25 * s, -1.0, 0.0))

# ------------------------------------------------------------------ mover

func rema(fase: float) -> void:
	for r in gente:
		r.rema(fase)
	_lleva(sin(fposmod(fase, 1.0) * TAU))

## Donde entra al agua la pala de alguien, en el mundo
func entrada(k: int) -> Vector3:
	return to_global(Vector3(lado_de(k) * (PERNO.x + PALA * cos(ENTRA)), AGUA, z_de(k) + PERNO.z - PALA * sin(ENTRA)))

func cabeza(k: int) -> Vector3:
	var r: Remero = gente[k]
	return r.k.global_transform * r._g("head")
