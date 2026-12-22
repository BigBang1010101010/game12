extends CanvasLayer
class_name Medidor
## Medidor de fluidez para la app: cuadros por segundo, el cuadro mas lento, memoria de video y
## lo que se dibuja. Se prende en Pausa. Sirve para saber desde el telefono que ajustar.
var _l: Label
var _t := 0.0
var _peor := 0.0
var _n := 0

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_l = Label.new()
	_l.add_theme_font_size_override("font_size", 16)
	_l.add_theme_color_override("font_outline_color", Color.BLACK)
	_l.add_theme_constant_override("outline_size", 5)
	_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_l)

func _process(dt: float) -> void:
	_l.visible = Partida.cfg.get("medidor", false)
	if not _l.visible:
		return
	_t += dt
	_n += 1
	_peor = maxf(_peor, dt)
	if _t < 0.5:
		return
	var v := get_viewport().get_visible_rect().size
	_l.position = Vector2(v.x * 0.5 - 170, 6)
	_l.text = "%d cps · peor %d ms · %d MB video · %.1f M tri · %d dibujos" % [roundi(_n / _t), roundi(_peor * 1000.0), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	_t = 0.0
	_n = 0
	_peor = 0.0
