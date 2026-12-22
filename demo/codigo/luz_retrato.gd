extends Node3D
class_name LuzRetrato
## La luz de las caras. Va con la camara y solo toca a las personas (capa 2): un relleno suave que
## levanta las sombras de los ojos y, en las platicas, una luz principal de lado y otra por detras
## que separa el pelo del fondo, como en un retrato de estudio.

const CAPA := 2
var cam: Camera3D
var rel: OmniLight3D
var pri: OmniLight3D
var con: OmniLight3D
var fuerza := 1.0
var sujeto = null            # punto de la cara en una platica; null al caminar
var mundo: Mundo

static func poner(padre: Node, c: Camera3D, f := 1.0) -> LuzRetrato:
	var l := LuzRetrato.new()
	l.cam = c
	l.fuerza = f
	padre.add_child(l)
	l._process(1.0)
	return l

func _luz(color: String, r: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = Color(color)
	o.omni_range = r
	o.omni_attenuation = 0.8
	o.light_cull_mask = CAPA
	o.light_specular = 0.5
	o.shadow_enabled = false
	add_child(o)
	return o

func _ready() -> void:
	top_level = true
	rel = _luz("fff0e2", 9.0)
	pri = _luz("ffeedd", 6.0)
	con = _luz("ffe3c4", 5.0)

func _process(dt: float) -> void:
	var c := cam if cam and is_instance_valid(cam) and cam.current else get_viewport().get_camera_3d()
	if c == null or rel == null:
		return
	# de noche y en cuartos oscuros el relleno baja con la escena
	var amb := 1.0
	if mundo:
		amb = clampf(mundo.amb.environment.ambient_light_energy / 0.6, 0.25, 1.1)
	var b := c.global_transform.basis
	var k := clampf(dt * 8.0, 0.0, 1.0)
	rel.global_position = c.global_position + b.x * -0.35 + b.y * 0.35
	rel.light_energy = lerpf(rel.light_energy, 0.42 * fuerza * amb, k)
	var hay: bool = sujeto != null
	pri.visible = hay or fuerza > 1.5
	con.visible = pri.visible
	if pri.visible:
		var s: Vector3 = sujeto if hay else c.global_position - b.z * 6.0
		pri.global_position = s + b.x * -0.95 + b.y * 0.75 + b.z * 1.25
		con.global_position = s + b.x * 0.75 + b.y * 0.65 - b.z * 1.15
		pri.light_energy = 0.85 * amb
		con.light_energy = 1.1 * amb
