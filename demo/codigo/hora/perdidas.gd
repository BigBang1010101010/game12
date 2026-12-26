extends Node3D
class_name Perdidas
## Cosas perdidas: nueve objetos tirados por el campus, casi siempre a un lado de tu ruta. Se recogen al pasar
## y son para la caja de Walter. Una de ellas es de él.

## id: [prop, posición, lo que sale al recogerla]
const COSAS := {
	"llave": ["llave", Vector3(-30, 0, -98), "Una llave. Abre algo. Ese es el problema."],
	"zapato": ["zapato", Vector3(-41, 0, 48), "Un zapato. Alguien llegó a clase a la mitad."],
	"tigre": ["tigre", Vector3(34, 0, -8), "Un tigre de peluche. Se ve preocupado."],
	"dona": ["pan", Vector3(14, 0, -136), "Media dona. Alguien se rindió."],
	"libro": ["libro", Vector3(60, 0, 44), "Un libro de la biblioteca. Vencía en 1994."],
	"barco": ["barco", Vector3(52, 0, -150), "Un barco de papel. Llegó lejos."],
	"ardilla": ["ardilla", Vector3(92, 0, -30), "Una ardilla de tela. Las de verdad la respetan."],
	"piedras": ["piedras", Vector3(-88, 0, 20), "Cinco piedras en fila. No son de nadie. Son de todos."],
	"sobre": ["papel", Vector3(-108, 0, -14), "Un sobre. Dice «Nora». Adentro no hay nada."]}
var u: UnDia
var lista := []
var _t := 0.0

static func crear(x: UnDia) -> Perdidas:
	var p := Perdidas.new()
	p.u = x
	p.name = "Perdidas"
	x.d.add_child(p)
	return p

func pon() -> void:
	for c in get_children():
		c.queue_free()
	lista.clear()
	for id in COSAS:
		if u.g.get("halladas", []).has(id):
			continue
		var x: Array = COSAS[id]
		var n := Node3D.new()
		add_child(n)
		n.global_position = u.libre_en(x[1])
		var o: Node3D = Secretos._prop(x[0])
		for q in o.find_children("*", "ReflectionProbe", true, false) + o.find_children("*", "StaticBody3D", true, false):
			q.queue_free()
		n.add_child(o)
		o.scale = Vector3.ONE * 1.9
		# un brillo chiquito que se ve de lejos
		var l := Sprite3D.new()
		l.texture = _brillo()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.shaded = false
		l.pixel_size = 0.010
		l.modulate = Color(1.0, 0.9, 0.55, 0.95)
		l.position.y = 0.95
		n.add_child(l)
		lista.append({"id": id, "n": n, "o": o, "l": l})

static var _tx: ImageTexture
static func _brillo() -> Texture2D:
	if _tx == null:
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := Vector2(x - 31.5, y - 31.5) / 31.5
				var a := maxf(0.0, 1.0 - absf(p.x) * 9.0 * (0.25 + absf(p.y)) - absf(p.y)) + maxf(0.0, 1.0 - absf(p.y) * 9.0 * (0.25 + absf(p.x)) - absf(p.x))
				im.set_pixel(x, y, Color(1, 1, 1, clampf(a + 0.6 * exp(-p.length_squared() * 22.0), 0, 1)))
		_tx = ImageTexture.create_from_image(im)
	return _tx

func _process(dt: float) -> void:
	if not visible or u.j == null or u.j.dentro or lista.is_empty():
		return
	_t += dt
	var p := u.j.global_position
	for x in lista:
		var dd := Vector2(x.n.global_position.x - p.x, x.n.global_position.z - p.z).length()
		x.l.visible = dd < 48.0
		if dd < 48.0:
			x.l.position.y = 0.95 + 0.10 * sin(_t * 2.6)
			x.l.scale = Vector3.ONE * (0.85 + 0.25 * sin(_t * 4.0))
			x.o.rotation.y = _t * 0.8
		if dd < 1.9 and u.mando.manda():
			_recoge(x)
			return

func _recoge(x: Dictionary) -> void:
	lista.erase(x)
	var h: Array = u.g.get("halladas", [])
	h.append(x.id)
	u.g.halladas = h
	u.g.traes = int(u.g.get("traes", 0)) + 1
	Jugo.toca("destello", -8)
	Jugo.toca("bien", -10, 1.0 + 0.05 * h.size())
	Jugo.vibra(25)
	Jugo.estalla(self, x.n.global_position + Vector3(0, 0.8, 0), "chispa", 22, 3.0)
	u.ui.aviso("%s  (%d de %d)" % [COSAS[x.id][2], h.size(), COSAS.size()])
	u.bita.ev("lugar", {"id": "cosa_" + x.id})
	x.n.queue_free()
