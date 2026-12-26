extends Node
class_name Dedos
## Dos pulgares a la vez. El motor solo convierte en "ratón" al primer dedo: si con el izquierdo llevas la palanca,
## los botones no sienten al derecho. Aquí se les avisa a mano, igual que si lo hubieran sentido.

var u
var _primero := -1               # el dedo que ya hace de ratón
var _otros := {}                 # dedo -> botón que está apretando

static func crear(x: UnDia) -> Dedos:
	var n := Dedos.new()
	n.u = x
	n.name = "Dedos"
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	x.add_child(n)
	return n

func _input(ev: InputEvent) -> void:
	if not ev is InputEventScreenTouch:
		return
	if ev.pressed:
		if _primero < 0:
			_primero = ev.index
			return
		var b := _boton_en(ev.position)
		if b:
			_otros[ev.index] = b
			b.button_down.emit()
			b.self_modulate = Color(0.86, 0.86, 0.86)
			get_viewport().set_input_as_handled()
	elif ev.index == _primero:
		_primero = -1
	elif _otros.has(ev.index):
		var b = _otros[ev.index]
		_otros.erase(ev.index)
		if is_instance_valid(b):
			b.self_modulate = Color.WHITE
			b.button_up.emit()
			if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().grow(24).has_point(ev.position):
				b.pressed.emit()
		get_viewport().set_input_as_handled()

func _boton_en(p: Vector2) -> BaseButton:
	var r: BaseButton = null
	for raiz: Node in [u.ui.raiz, u.mando]:
		for b in raiz.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.get_global_rect().has_point(p):
				r = b
	return r
