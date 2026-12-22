extends CharacterBody3D
class_name Jugador
## Camina, corre y anda en bici por el campus. Camara en tercera persona.

signal paso(piso: int)
const CAMINA := 2.5
const CORRE := 5.3
const BICI := 8.6
const PATIN := 7.2
var libre := true
var mirar_libre := true
var bici_puesta := false
var persona: Persona
var bici: Node3D
var en_patin := false          # va en scooter (bici_puesta tambien es verdadero: va montado)
var patin: Node3D
var _manos: Patin.Manos
var cuerpo: Node3D
var brazo: SpringArm3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.12
var dentro := false
var fijo := false             # sentado o en una toma: ni se mueve ni cambia de pose
var _vel := 0.0
var _fase := 0.0
var _inclina := 0.0
var _ruedas := []
var _arrastrando := false

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(64)
	floor_snap_length = 0.35
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.3
	s.height = 1.7
	c.shape = s
	c.position.y = 0.85
	add_child(c)
	cuerpo = Node3D.new()
	add_child(cuerpo)
	brazo = SpringArm3D.new()
	var e := SphereShape3D.new()
	e.radius = 0.18
	brazo.shape = e
	brazo.collision_mask = 1
	brazo.spring_length = 3.1
	brazo.top_level = true
	add_child(brazo)
	brazo.add_excluded_object(get_rid())
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.08
	cam.far = 650
	brazo.add_child(cam)

func vestir(p: Persona) -> void:
	if persona:
		persona.queue_free()
	persona = p
	cuerpo.add_child(p)

func encarar(a: float) -> void:
	cuerpo.rotation.y = a
	yaw = a

func llevar(p: Vector3, giro: float) -> void:
	global_position = p
	velocity = Vector3.ZERO
	_vel = 0.0
	fijo = false
	encarar(giro)
	pitch = -0.12
	_camara(1.0)

func subir_bici(b: Node3D) -> void:
	bici = b
	bici.reparent(cuerpo)
	bici.transform = Transform3D.IDENTITY
	bici_puesta = true
	_ruedas = []
	for n in ["FrontWheel", "BackWheel"]:
		var r: Node3D = bici.find_child(n, true, false)
		if r:
			_ruedas.append([r, r.transform.basis, (r.global_basis.inverse() * cuerpo.global_basis.x).normalized()])
	persona.tocar("Pedalear", 0.2)

## Saca el scooter y se sube, donde sea que este
func subir_patin() -> void:
	if dentro or fijo or bici_puesta:
		return
	patin = Patin.crear()
	cuerpo.add_child(patin)
	patin.position = Vector3(0, 0, 0)
	en_patin = true
	bici_puesta = true
	_ruedas = [patin.get_node("Rueda0"), patin.get_node("Rueda1")]
	persona.position = Vector3(0, 0.165 / maxf(0.9, persona.modelo.scale.y), 0.12)
	persona.rotation.y = -0.42   # de medio lado, un pie adelante
	persona.tocar("Quieto", 0.15)
	_manos = Patin.Manos.new()
	persona.esqueleto.add_child(_manos)
	for s in [-1, 1]:
		var g := Node3D.new()
		patin.add_child(g)
		g.position = Vector3(s * 0.20, 1.015, -0.31)
		_manos.obj.append(g)
	create_tween().tween_property(_manos, "fuerza", 1.0, 0.25)

func bajar_patin() -> void:
	en_patin = false
	bici_puesta = false
	_inclina = 0.0
	cuerpo.rotation.z = 0.0
	if _manos:
		_manos.queue_free()
		_manos = null
	if is_instance_valid(patin):
		patin.queue_free()
	patin = null
	_ruedas = []
	persona.position = Vector3.ZERO
	persona.rotation.y = 0.0
	persona.tocar("Quieto", 0.2)
	_vel = minf(_vel, 2.0)

func bajar_bici() -> void:
	if en_patin:
		bajar_patin()
		return
	bici_puesta = false
	_inclina = 0.0
	cuerpo.rotation.z = 0.0
	var t := bici.global_transform
	bici.reparent(get_parent())
	bici.global_transform = t
	for r in _ruedas:
		r[0].transform.basis = r[1]
	var lado := cuerpo.global_basis.x * 0.9
	if test_move(global_transform, lado):
		lado = -lado
	if not test_move(global_transform, lado):
		global_position += lado
	persona.position = Vector3.ZERO
	persona.tocar("Quieto", 0.25)
	_vel = 0.0

func _unhandled_input(ev: InputEvent) -> void:
	if not mirar_libre or Tactil.activo:
		# en pantalla tactil mira la palanca/arrastre de Tactil; el raton emulado no
		return
	if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_arrastrando = ev.pressed
		if ev.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if ev is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _arrastrando):
		yaw -= ev.relative.x * 0.0026 * Partida.cfg.sens
		pitch = clampf(pitch - ev.relative.y * 0.0022 * Partida.cfg.sens * (-1.0 if Partida.cfg.invertir else 1.0), -1.15, 0.65)

func _physics_process(dt: float) -> void:
	if fijo:
		velocity = Vector3.ZERO
		_vel = 0.0
		return
	var e := Vector2.ZERO
	if libre:
		e = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back")).limit_length(1.0)
	if mirar_libre:
		# con flechas tambien se mira, por si no hay raton
		var gx := float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))
		var gy := float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN))
		yaw += gx * dt * 1.9
		pitch = clampf(pitch + gy * dt * 1.1, -1.15, 0.65)
	if bici_puesta:
		_andar_bici(e, dt)
	else:
		_caminar(e, dt)
	if not is_on_floor():
		velocity.y -= 18.0 * dt
	else:
		velocity.y = minf(velocity.y, 0.0)
	move_and_slide()

func _caminar(e: Vector2, dt: float) -> void:
	var corre := Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint")
	var d := Vector3(e.x, 0, e.y).rotated(Vector3.UP, yaw)
	var meta := (CORRE if corre and not dentro else CAMINA * (1.0 if not (corre and dentro) else 1.35)) * e.length()
	_vel = move_toward(_vel, meta, dt * 14.0)
	if e.length() > 0.05:
		cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(-d.x, -d.z), clampf(dt * 11.0, 0, 1))
	velocity.x = d.x * _vel if e.length() > 0.05 else move_toward(velocity.x, 0, dt * 16)
	velocity.z = d.z * _vel if e.length() > 0.05 else move_toward(velocity.z, 0, dt * 16)
	if persona == null:
		return
	var r := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if r > 3.6:
		persona.tocar("Trotar", 0.2, r / 4.4)
	elif r > 0.25:
		persona.tocar("Caminar", 0.22, r / 1.45)
	elif persona.actual in ["Caminar", "Trotar"]:
		persona.tocar(Partida.v.get("pose", "Quieto"), 0.3)
	var antes := _fase
	_fase += r * dt / (0.78 if r < 3.6 else 1.25)
	if r > 0.3 and floori(antes) != floori(_fase):
		paso.emit(-1 if dentro else Rutas.piso(global_position))

## Scooter: va hacia donde empujas la palanca, segun la camara. Jalar hacia atras frena.
func _andar_patin(e: Vector2, dt: float) -> void:
	var f := -cuerpo.global_basis.z
	f.y = 0
	f = f.normalized()
	var k := e.length()
	var giro := 0.0
	if k > 0.1:
		var d := Vector3(e.x, 0, e.y).rotated(Vector3.UP, yaw).normalized()
		var dif := angle_difference(atan2(-f.x, -f.z), atan2(-d.x, -d.z))
		if absf(dif) > 2.3 and _vel > 1.5:
			_vel = move_toward(_vel, 0.0, dt * 11.0)
		else:
			# despacio gira en corto; rapido abre la curva
			giro = clampf(dif * 5.0, -1.0, 1.0) * lerpf(4.2, 2.2, clampf(_vel / PATIN, 0.0, 1.0))
			var tope := PATIN * k * (1.0 - 0.45 * clampf(absf(dif), 0.0, 1.0))
			_vel = move_toward(_vel, tope, dt * (4.6 if tope > _vel else 6.0))
			cuerpo.rotation.y += giro * dt
	else:
		_vel = move_toward(_vel, 0.0, dt * 3.2)
	f = -cuerpo.global_basis.z
	f.y = 0
	f = f.normalized()
	velocity.x = f.x * _vel
	velocity.z = f.z * _vel
	var r := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if r < _vel * 0.4 and _vel > 2.0:
		_vel *= 0.75
	_inclina = lerpf(_inclina, giro * 0.075 * clampf(_vel / 3.0, 0.0, 1.0), clampf(dt * 7.0, 0, 1))
	cuerpo.rotation.z = _inclina
	_fase += _vel * dt / 0.105
	for x in _ruedas:
		x.rotation.x = -_fase
	if persona and persona.actual != "Quieto":
		persona.tocar("Quieto", 0.2)

func _andar_bici(e: Vector2, dt: float) -> void:
	if en_patin:
		_andar_patin(e, dt)
		return
	_vel = move_toward(_vel, BICI if e.y < -0.1 else (-1.6 if e.y > 0.1 else 0.0), dt * (5.0 if e.y < -0.1 else 7.0 if e.y > 0.1 else 2.6))
	var giro := -e.x * 1.9 * clampf(absf(_vel) / 4.0, 0.0, 1.0) * signf(_vel)
	cuerpo.rotation.y += giro * dt
	yaw += giro * dt
	var f := -cuerpo.global_basis.z
	f.y = 0
	f = f.normalized()
	velocity.x = f.x * _vel
	velocity.z = f.z * _vel
	var r := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if r < absf(_vel) * 0.4 and absf(_vel) > 2.0:
		_vel *= 0.8
	_inclina = lerpf(_inclina, giro * 0.11, clampf(dt * 6, 0, 1))
	cuerpo.rotation.z = _inclina
	_fase += _vel * dt / 0.304
	for x in _ruedas:
		x[0].transform.basis = x[1] * Basis(x[2], -_fase)
	persona.tocar("Pedalear", 0.2, 0.0 if absf(_vel) < 0.2 or e.y >= -0.1 else _vel / 6.0)

func _process(dt: float) -> void:
	_camara(clampf(dt * 14.0, 0.0, 1.0))
	cam.fov = lerpf(cam.fov, 62.0 + (clampf(_vel / PATIN, 0.0, 1.2) * 9.0 if bici_puesta else 0.0), clampf(dt * 3.0, 0, 1))

func _camara(k: float) -> void:
	var lejos := 4.3 if bici_puesta else (2.3 if dentro else 3.1)
	brazo.spring_length = lerpf(brazo.spring_length, lejos, minf(k, 0.2))
	var hombro := Vector3(0.0 if bici_puesta else 0.34, 1.62 if not bici_puesta else 1.75, 0).rotated(Vector3.UP, yaw)
	# el hombro no puede quedar del otro lado de una pared
	var cab := global_position + Vector3(0, hombro.y, 0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cab, cab + Vector3(hombro.x, 0, hombro.z) * 1.7, 1))
	var meta := global_position + hombro
	if not h.is_empty():
		meta = cab + (h.position - cab) * 0.35
	brazo.global_position = brazo.global_position.lerp(meta, k) if k < 1.0 else meta
	brazo.rotation = Vector3(pitch, yaw, 0)
	if persona:
		persona.visible = brazo.get_hit_length() > 0.55 or not cam.current
