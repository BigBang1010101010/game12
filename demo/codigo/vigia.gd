extends Node
## Mide el juego anterior con la misma regla que la demo: cuánto mandas, cuánto lees, cada cuánto decides.
## MIDE=archivo.json lo prende (solo para pruebas). Ver tools/medidor.py.
var d: Director
var b: Bitacora
var _txt := ""
var _ops := false
var _reto := false
var _esc := ""
var _t0 := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	b = Bitacora.new()
	add_child(b)

func _process(_dt: float) -> void:
	if d.j == null or not d.listo:
		return
	var ui := d.ui
	if d.escena_actual != _esc:
		if _esc != "":
			b.ev("paso", {"que": _esc, "dura": snappedf(b.t - _t0, 0.1)})
		_esc = d.escena_actual
		_t0 = b.t
		b.que = _esc
	var reto := ui.capa_reto.get_child_count() > 0
	if reto != _reto:
		b.ev("empieza" if reto else "termina", {"id": _esc, "nivel": 1, "gano": true, "cerca": false, "dura": 0.0, "p": 0.5})
		_reto = reto
	var ops := not ui.opciones_visibles.is_empty()
	b.modo("juega" if reto or (d.j.libre and not ui.ocupado) else ("decide" if ops else "mira"))
	if ops and not _ops:
		for o in ui.opciones_visibles:
			b.leyo(str(o))
	if _ops and not ops:
		b.ev("elige", {"n": 2})
	_ops = ops
	var t := ui._texto.get_parsed_text() if ui._panel.visible else ""
	if t != "" and t != _txt:
		b.leyo(t)
	_txt = t

	_guarda_t -= _dt
	if _guarda_t < 0.0:
		_guarda_t = 60.0
		b.guarda(OS.get_environment("MIDE"))

var _guarda_t := 60.0

func _exit_tree() -> void:
	b.guarda(OS.get_environment("MIDE"))
