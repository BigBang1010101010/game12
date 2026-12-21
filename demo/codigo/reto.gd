extends Control
class_name Reto
## Base de los retos: fondo, instrucciones cortas y utilidades de dibujo.

signal termino
var d: Director
var ui: Interfaz

func preparar(dir: Director) -> void:
	d = dir
	ui = d.ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = ui.tema
	ui.hud(false)
	# el cuarto donde estas se queda visible detras, desenfocado
	var fondo := ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://demo/codigo/desenfoque.gdshader")
	m.set_shader_parameter("tinte", tinte_fondo)
	fondo.material = m
	get_parent().add_child(fondo)
	get_parent().move_child(fondo, get_index())
	tree_exiting.connect(fondo.queue_free)

## Color y opacidad del velo sobre el cuarto 3D
var tinte_fondo := Color(0.1, 0.08, 0.07, 0.72)

func cerrar() -> void:
	ui.hud(true)

## Instrucciones en tres renglones; se leen en menos de 20 segundos
func instruye(titulo: String, l: Array) -> void:
	if Partida.v.has("instr." + titulo):
		return
	Partida.v["instr." + titulo] = 1
	var f := ColorRect.new()
	f.color = Color("120c0bd0")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(ui.etiqueta(titulo, 38, Interfaz.LATON, true))
	for t in l:
		var x := ui.etiqueta(t, 24)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.custom_minimum_size.x = 640
		v.add_child(x)
	var b := ui.boton("Empezar", func(): pass, 27)
	v.add_child(b)
	await b.pressed
	f.queue_free()

func texto(p: Vector2, t: String, tam := 20, c := Interfaz.CREMA, centro := false) -> void:
	var w := ui.serif.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x if centro else 0.0
	draw_string(ui.serif, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)

func boton_en(p: Vector2, t: String, f: Callable, ancho := 0.0, tam := 22) -> Button:
	var b := ui.boton(t, f, tam)
	b.position = p
	b.custom_minimum_size.x = ancho
	add_child(b)
	return b
