extends Control
## Primera pantalla de la app. Antes de cargar el juego pregunta si hay un parche nuevo y lo baja:
## asi un cambio pesa unos megas y no hay que volver a instalar. No usa ninguna clase del juego, para
## que el parche pueda cambiarlas todas. En la web y en la PC pasa de largo.

const FUENTE := "https://github.com/BigBang1010101010/game12/releases/download/movil/version.json"
const JUEGO := "res://demo/inicio.tscn"
const PCK := "user://parche.pck"
const DATOS := "user://parche.json"
var _t: Label
var _b: ProgressBar

func _ready() -> void:
	var f := ColorRect.new()
	f.color = Color("120d0b")
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	if not (OS.has_feature("ios") or OS.has_feature("android") or OS.has_environment("ACTUALIZA")):
		_entra.call_deferred()
		return
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.custom_minimum_size.x = 460
	add_child(v)
	_t = Label.new()
	_t.text = "Ivy League Road"
	_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_t.add_theme_font_size_override("font_size", 26)
	_t.add_theme_color_override("font_color", Color("e7d3a8"))
	v.add_child(_t)
	_b = ProgressBar.new()
	_b.show_percentage = false
	_b.custom_minimum_size.y = 6
	_b.visible = false
	v.add_child(_b)
	await _actualiza()
	_entra()

func _entra() -> void:
	get_tree().change_scene_to_file(JUEGO)

static func _lee(r: String) -> Dictionary:
	if not FileAccess.file_exists(r):
		return {}
	var x = JSON.parse_string(FileAccess.get_file_as_string(r))
	return x if x is Dictionary else {}

func _actualiza() -> void:
	var base := str(_lee("res://demo/datos/base.json").get("base", ""))
	var tengo := _lee(DATOS)
	# un parche de otra instalacion ya no sirve
	if str(tengo.get("base", "")) != base or not FileAccess.file_exists(PCK):
		tengo = {}
	var fuente := OS.get_environment("ACTUALIZA") if OS.get_environment("ACTUALIZA").begins_with("http") else FUENTE
	var h := HTTPRequest.new()
	h.timeout = 5.0
	add_child(h)
	var nuevo := {}
	if h.request(fuente) == OK:
		var r: Array = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			var x = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
			if x is Dictionary:
				nuevo = x
	h.queue_free()
	if str(nuevo.get("base", "")) == base and base != "" and int(nuevo.get("n", 0)) > int(tengo.get("n", 0)):
		if await _baja(nuevo):
			tengo = nuevo
	if int(tengo.get("n", 0)) > 0:
		ProjectSettings.load_resource_pack(PCK, true)

func _baja(x: Dictionary) -> bool:
	_t.text = "Bajando los cambios nuevos (%.0f MB)\n%s" % [float(x.get("bytes", 0)) / 1e6, str(x.get("texto", ""))]
	_b.visible = true
	_b.max_value = maxf(1.0, float(x.get("bytes", 1)))
	var h := HTTPRequest.new()
	h.download_file = PCK + ".tmp"
	h.use_threads = true
	add_child(h)
	if h.request(str(x.pck)) != OK:
		h.queue_free()
		return false
	var fin := [null]
	h.request_completed.connect(func(a, b, _c, _d): fin[0] = [a, b])
	while fin[0] == null:
		_b.value = h.get_downloaded_bytes()
		await get_tree().process_frame
	h.queue_free()
	if fin[0][0] != HTTPRequest.RESULT_SUCCESS or fin[0][1] != 200 or FileAccess.get_sha256(PCK + ".tmp") != str(x.sha256):
		DirAccess.remove_absolute(PCK + ".tmp")
		_t.text = "No se pudo bajar. Juegas con lo que ya tienes."
		await get_tree().create_timer(1.2).timeout
		return false
	if FileAccess.file_exists(PCK):
		DirAccess.remove_absolute(PCK)
	DirAccess.rename_absolute(PCK + ".tmp", PCK)
	var f := FileAccess.open(DATOS, FileAccess.WRITE)
	f.store_string(JSON.stringify(x))
	f.close()
	return true
