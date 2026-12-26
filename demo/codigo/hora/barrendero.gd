extends Node3D
class_name Barrendero
## Walter trabajando. Las manos van agarradas del palo de verdad (los mismos dos huesos por brazo del patín)
## y el cuerpo acompaña. Oficios: "barre", "trapea", "foco" (mira y alcanza un foco), "bolsas", "quieto".

var p: Persona
var que := "barre"
var _palo: Node3D
var _manos: Patin.Manos
var _t := 0.0
var _giro := 0.0
var para := 0.0                # segundos que deja de barrer (para saludar)

static func pon(u: UnDia, pos: Vector3, giro: float, oficio := "barre") -> Persona:
	var x: Persona = u.pon("walter", pos, giro)
	for c in x.get_children():
		if c is Barrendero:
			c.quita()
	x.mirar_a = null
	x.porte.pose = ""
	var b := Barrendero.new()
	b.p = x
	b.que = oficio
	b._giro = giro
	x.add_child(b)
	b._arma()
	return x

static func de(x: Persona) -> Barrendero:
	for c in x.get_children():
		if c is Barrendero:
			return c
	return null

func quita() -> void:
	if is_instance_valid(_manos):
		_manos.queue_free()
	queue_free()

func _arma() -> void:
	_t = randf() * 6.0
	if que == "quieto":
		return
	_palo = Node3D.new()
	add_child(_palo)
	var o := Obra.new("Palo", 3)
	o.en(Vector3.ZERO)
	match que:
		"barre", "trapea":
			# el origen queda en el piso, en la punta de abajo
			o.cil("roble_claro", Vector3(0, 0.26, 0), 0.0125, 0.0125, 1.22, Color("b08a5e"), 8)
			if que == "barre":
				o.caja("liso", Vector3(0, 0.22, 0), Vector3(0.26, 0.05, 0.05), Color("7a2a22"))
				for k in 9:
					o.caja("liso", Vector3(-0.13 + k * 0.0325, 0.0, 0), Vector3(0.030, 0.23, 0.045), Color("d2a955").darkened(0.05 * (k % 3)), false, 1, Basis(Vector3.BACK, 0.07 * (4 - k)))
			else:
				for k in 10:
					o.cil("tela", Vector3(-0.13 + k * 0.029, 0.0, 0.02 * (k % 2)), 0.022, 0.014, 0.27, Color("d9dcd8").darkened(0.05 * (k % 3)), 6, Basis(Vector3.BACK, 0.06 * (4.5 - k)))
		"foco":
			o.cil("vidrio", Vector3(0, 0.0, 0), 0.028, 0.030, 0.07, Color(1, 0.96, 0.82, 0.8), 12)
			o.cil("metal", Vector3(0, -0.035, 0), 0.014, 0.016, 0.035, Color("9a9da0"), 10)
		"bolsas":
			for s in [-1, 1]:
				o.cil("liso", Vector3(s * 0.40, 0.14, 0.02), 0.15, 0.05, 0.42, Color("23262b"), 12)
				o.cil("liso", Vector3(s * 0.40, 0.03, 0.02), 0.13, 0.155, 0.12, Color("23262b"), 12)
	var n := o.fin()
	for c in n.find_children("*", "StaticBody3D", true, false):
		c.queue_free()
	for c in n.find_children("*", "ReflectionProbe", true, false):
		c.queue_free()
	_palo.add_child(n)
	_manos = Patin.Manos.new()
	p.esqueleto.add_child(_manos)
	var puntos := {"barre": [Vector3(0, 0.86, 0), Vector3(0, 1.26, 0)], "trapea": [Vector3(0, 0.86, 0), Vector3(0, 1.26, 0)], "foco": [Vector3(-0.30, -0.86, 0.10), Vector3(0, -0.03, 0)], "bolsas": [Vector3(-0.40, 0.58, 0.02), Vector3(0.40, 0.58, 0.02)]}[que] as Array
	for q in puntos:
		var m := Node3D.new()
		_palo.add_child(m)
		m.position = q
		_manos.obj.append(m)
	_manos.fuerza = 1.0
	_process(0.0)

func _process(dt: float) -> void:
	if _palo == null or not is_instance_valid(p):
		return
	if para > 0.0:
		para -= dt
		_manos.fuerza = move_toward(_manos.fuerza, 0.0, dt * 4.0)
		if para <= 0.0:
			p.tocar("Quieto", 0.3)
			p.mirar_a = null
		return
	_manos.fuerza = move_toward(_manos.fuerza, 1.0, dt * 3.0)
	_t += dt
	match que:
		"barre", "trapea":
			var f := sin(_t * 2.3) + 0.28 * sin(_t * 4.6 + 0.6)
			_palo.position = Vector3(-0.10 + f * 0.27, 0.02 + maxf(0.0, -cos(_t * 2.3)) * 0.05, -0.62 + 0.05 * cos(_t * 2.3))
			# el palo se recarga hacia el pecho
			var arriba := Vector3(0.10 + f * 0.03, 1.30, -0.20) - _palo.position
			_palo.quaternion = Quaternion(Vector3.UP, arriba.normalized())
			p.rotation.y = _giro + f * 0.10
		"foco":
			_palo.position = Vector3(0.20, 1.98 + 0.01 * sin(_t * 3.0), -0.26)
			_palo.rotation = Vector3(0, _t * 1.4, 0)
		"bolsas":
			_palo.position = Vector3(0, 0.22 + 0.006 * sin(_t * 1.7), 0)

## Deja lo que hace y te saluda
func saluda(a: Node3D, seg := 3.0) -> void:
	para = seg
	p.mirar_a = a
	p.tocar("Saludar", 0.25)
