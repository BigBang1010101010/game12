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
