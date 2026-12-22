extends RefCounted
class_name Nado
## Movimiento de natación y remo hecho a mano sobre el esqueleto (no hay animaciones
## de nado): se detiene la animación y se giran hombros, codos, columna y piernas.
## El eje RIGHT del hueso gira el brazo hacia adelante y hacia atrás.

static func preparar(p: Persona, pose := "") -> void:
	if pose != "" and p.anim.has_animation(pose):
		p.anim.play(pose)
		p.anim.seek(0.4, true)
		p.anim.pause()
	else:
		p.anim.stop()
	# la pose de partida de cada hueso, para girar a partir de ella
	var base := {}
	for i in p.esqueleto.get_bone_count():
		base[p.esqueleto.get_bone_name(i)] = p.esqueleto.get_bone_pose_rotation(i)
	p.set_meta("pose_base", base)

static func _rot(p: Persona, hueso: String, eje: Vector3, ang: float) -> void:
	var i := p.esqueleto.find_bone(hueso)
	if i < 0:
		return
	var base: Dictionary = p.get_meta("pose_base", {})
	var q: Quaternion = base.get(hueso, p.esqueleto.get_bone_rest(i).basis.get_rotation_quaternion())
	p.esqueleto.set_bone_pose_rotation(i, q * Quaternion(eje, ang))

## Crol: fase en vueltas (1.0 = una brazada de cada brazo)
static func crol(p: Persona, fase: float, respira := 0.0) -> void:
	var t := fase * TAU
	_rot(p, "upperarm_l", Vector3.RIGHT, t)
	_rot(p, "upperarm_r", Vector3.RIGHT, t + PI)
	_rot(p, "lowerarm_l", Vector3.RIGHT, 0.5 + 0.4 * sin(t))
	_rot(p, "lowerarm_r", Vector3.RIGHT, 0.5 + 0.4 * sin(t + PI))
	_rot(p, "thigh_l", Vector3.RIGHT, 0.22 * sin(t * 3.0))
	_rot(p, "thigh_r", Vector3.RIGHT, -0.22 * sin(t * 3.0))
	_rot(p, "head", Vector3.UP, 1.1 * respira)
	_rot(p, "spine_02", Vector3.UP, 0.18 * sin(t))

## Remo: fase 0 = ataque (adelante), 0.5 = final de la palada (atrás)
static func remar(p: Persona, fase: float) -> void:
	var t := fase * TAU
	var atras := 0.5 - 0.5 * cos(t)
	_rot(p, "spine_01", Vector3.RIGHT, lerpf(0.45, -0.35, atras))
	_rot(p, "upperarm_l", Vector3.RIGHT, lerpf(1.25, 0.35, atras))
	_rot(p, "upperarm_r", Vector3.RIGHT, lerpf(1.25, 0.35, atras))
	_rot(p, "lowerarm_l", Vector3.RIGHT, lerpf(0.1, 1.3, atras))
	_rot(p, "lowerarm_r", Vector3.RIGHT, lerpf(0.1, 1.3, atras))

## Dorso: boca arriba, brazos alternos hacia atrás
static func dorso(p: Persona, fase: float) -> void:
	var t := fase * TAU
	_rot(p, "upperarm_l", Vector3.RIGHT, -t)
	_rot(p, "upperarm_r", Vector3.RIGHT, -t + PI)
	_rot(p, "lowerarm_l", Vector3.RIGHT, 0.2)
	_rot(p, "lowerarm_r", Vector3.RIGHT, 0.2)
	_rot(p, "thigh_l", Vector3.RIGHT, 0.22 * sin(t * 3.0))
	_rot(p, "thigh_r", Vector3.RIGHT, -0.22 * sin(t * 3.0))
	_rot(p, "head", Vector3.UP, 0.0)

## Pecho: brazos juntos hacia afuera y patada de rana
static func pecho(p: Persona, fase: float) -> void:
	var t := fase * TAU
	var abre := 0.5 + 0.5 * sin(t)
	_rot(p, "upperarm_l", Vector3.RIGHT, lerpf(2.9, 2.0, abre))
	_rot(p, "upperarm_r", Vector3.RIGHT, lerpf(2.9, 2.0, abre))
	_rot(p, "upperarm_l", Vector3.FORWARD, 0.0)
	_rot(p, "lowerarm_l", Vector3.RIGHT, 0.9 * abre)
	_rot(p, "lowerarm_r", Vector3.RIGHT, 0.9 * abre)
	_rot(p, "thigh_l", Vector3.RIGHT, -0.6 * (1.0 - abre))
	_rot(p, "thigh_r", Vector3.RIGHT, -0.6 * (1.0 - abre))
	_rot(p, "calf_l", Vector3.RIGHT, 1.2 * (1.0 - abre))
	_rot(p, "calf_r", Vector3.RIGHT, 1.2 * (1.0 - abre))
	_rot(p, "head", Vector3.RIGHT, 0.4 * abre)

## Mariposa: los dos brazos a la vez y ondulación del cuerpo
static func mariposa(p: Persona, fase: float) -> void:
	var t := fase * TAU
	_rot(p, "upperarm_l", Vector3.RIGHT, t)
	_rot(p, "upperarm_r", Vector3.RIGHT, t)
	_rot(p, "lowerarm_l", Vector3.RIGHT, 0.4 + 0.3 * sin(t))
	_rot(p, "lowerarm_r", Vector3.RIGHT, 0.4 + 0.3 * sin(t))
	_rot(p, "spine_01", Vector3.RIGHT, 0.25 * sin(t * 2.0))
	_rot(p, "thigh_l", Vector3.RIGHT, 0.35 * sin(t * 2.0 + 1.0))
	_rot(p, "thigh_r", Vector3.RIGHT, 0.35 * sin(t * 2.0 + 1.0))
	_rot(p, "head", Vector3.RIGHT, 0.3 * maxf(0.0, sin(t)))

# ------------------------------------------------------------------ remo sentado con manos y pies en su lugar

static func _apunta(k: Skeleton3D, i: int, de: Vector3, a: Vector3) -> void:
	var g := k.get_bone_global_pose(i).basis.get_rotation_quaternion()
	var n := Quaternion(de.normalized(), a.normalized()) * g
	var pa := k.get_bone_parent(i)
	k.set_bone_pose_rotation(i, (k.get_bone_global_pose(pa).basis.get_rotation_quaternion().inverse() * n).normalized())

## Lleva la punta de una extremidad (mano o pie) a un punto del mundo; polo = hacia donde se dobla
static func alcanza(p: Persona, a: String, b: String, c: String, meta: Vector3, polo: Vector3) -> void:
	var k := p.esqueleto
	var base: Dictionary = p.get_meta("pose_base", {})
	var ia := k.find_bone(a)
	var ib := k.find_bone(b)
	var ic := k.find_bone(c)
	k.set_bone_pose_rotation(ia, base[a])
	k.set_bone_pose_rotation(ib, base[b])
	var inv := k.global_transform.affine_inverse()
	var t := inv * meta
	var A := k.get_bone_global_pose(ia).origin
	var B := k.get_bone_global_pose(ib).origin
	var C := k.get_bone_global_pose(ic).origin
	var la := A.distance_to(B)
	var lb := B.distance_to(C)
	var dir := (t - A).normalized()
	var dist := clampf(A.distance_to(t), 0.05, la + lb - 0.003)
	var co := clampf((la * la + dist * dist - lb * lb) / (2.0 * la * dist), -1.0, 1.0)
	var q := (inv.basis * polo)
	q = (q - dir * q.dot(dir)).normalized()
	_apunta(k, ia, B - A, dir * co + q * sqrt(1.0 - co * co))
	B = k.get_bone_global_pose(ib).origin
	C = k.get_bone_global_pose(ic).origin
	_apunta(k, ib, C - B, A + dir * dist - B)

## Sienta a la persona con la cadera en un punto del mundo y devuelve cuanto hay que correrla
static func cadera_en(p: Persona, punto: Vector3) -> void:
	var k := p.esqueleto
	var h: Vector3 = k.global_transform * k.get_bone_global_pose(k.find_bone("pelvis")).origin
	p.global_position += punto - h

## Una palada completa. fase 0 = ataque (piernas dobladas), 0.5 = final (piernas estiradas y manos al cuerpo).
## asiento: punto de la cadera en el ataque; pies: tablilla; atras: direccion en la que se jala.
static func palada(p: Persona, fase: float, asiento: Vector3, pies: Vector3, atras: Vector3, corrida := 0.52) -> Vector3:
	var t := fposmod(fase, 1.0)
	# en el jalon van primero las piernas, luego la espalda y al final los brazos; al regreso, al reves
	var x := t * 2.0 if t < 0.5 else (1.0 - t) * 2.0
	var pierna := smoothstep(0.0, 0.62, x)
	var espalda := smoothstep(0.30, 0.85, x)
	var brazo := smoothstep(0.60, 1.0, x)
	for h in ["spine_01", "spine_02", "spine_03"]:
		_rot(p, h, Vector3.RIGHT, lerpf(0.16, -0.12, espalda))
	cadera_en(p, asiento + atras * corrida * pierna)
	var lado := atras.cross(Vector3.UP).normalized()
	var k := p.esqueleto
	for s in ["l", "r"]:
		var sg := 1.0 if (k.global_transform * k.get_bone_global_pose(k.find_bone("thigh_" + s)).origin - p.global_position).dot(lado) > 0.0 else -1.0
		alcanza(p, "thigh_" + s, "calf_" + s, "foot_" + s, pies + lado * 0.10 * sg, Vector3.UP + lado * 0.15 * sg)
	var pecho: Vector3 = k.global_transform * k.get_bone_global_pose(k.find_bone("spine_03")).origin
	var hombro: Vector3 = k.global_transform * k.get_bone_global_pose(k.find_bone("upperarm_l")).origin
	var largo := 0.52 * p.modelo.scale.x
	var lejos := pecho * Vector3(1, 0, 1) + Vector3(0, hombro.y - 0.20, 0) - atras * largo
	var cerca := pecho * Vector3(1, 0, 1) + Vector3(0, hombro.y - 0.30, 0) - atras * 0.17
	var mango := lejos.lerp(cerca, brazo)
	for s in ["l", "r"]:
		var sg := 1.0 if (k.global_transform * k.get_bone_global_pose(k.find_bone("upperarm_" + s)).origin - p.global_position).dot(lado) > 0.0 else -1.0
		alcanza(p, "upperarm_" + s, "lowerarm_" + s, "hand_" + s, mango + lado * 0.15 * sg + atras * 0.07, Vector3.DOWN * 0.8 + atras * 0.6 + lado * 0.5 * sg)
	return mango
