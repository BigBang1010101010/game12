extends Node
class_name Sonido
## Efectos, ambientes que se cruzan y musica. La vision de tunel apaga los agudos.

const DIR := "res://demo/audio/"
const PISOS := ["hojas", "piedra", "grava", "piedra", "piedra"]
var _bus := -1
var _lp: AudioEffectLowPassFilter
var _amb := {}
var _mus: AudioStreamPlayer
var _mus_n := ""
var _pozo: Array[AudioStreamPlayer] = []
var _i := 0
var silencio := 0.0          # 0 normal, 1 sin ambiente (sala de espera)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bus = AudioServer.get_bus_index("Mundo")
	if _bus < 0:
		AudioServer.add_bus()
		_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus, "Mundo")
		_lp = AudioEffectLowPassFilter.new()
		_lp.cutoff_hz = 20000
		AudioServer.add_bus_effect(_bus, _lp)
	else:
		_lp = AudioServer.get_bus_effect(_bus, 0)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pozo.append(p)
	_mus = AudioStreamPlayer.new()
	add_child(_mus)
	volumen()

func volumen() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Partida.cfg.volumen, 0.0001)))

func toca(n: String, db := 0.0, tono := 1.0, mundo := false) -> void:
	var p := _pozo[_i]
	_i = (_i + 1) % _pozo.size()
	p.stream = load(DIR + n + ".ogg")
	p.volume_db = db
	p.pitch_scale = tono
	p.bus = "Mundo" if mundo else "Master"
	p.play()

func corta(n: String) -> void:
	for p in _pozo:
		if p.playing and p.stream and p.stream.resource_path.ends_with("/" + n + ".ogg"):
			p.stop()

func paso(piso: int) -> void:
	var t: String = "madera" if piso < 0 else PISOS[piso]
	toca("paso_%s%d" % [t, randi() % 4], -15.0 if t != "hojas" else -17.0, randf_range(0.93, 1.07), true)

## Deja sonando solo estos ambientes: {"aves_viento": -14, "murmullo": -26}
var pidio := {}        # los que suenan ahora, para poder volver a ellos despues de un paréntesis
func ambientes(d: Dictionary, t := 1.5) -> void:
	pidio = d.duplicate()
	for n in d:
		if not _amb.has(n):
			var p := AudioStreamPlayer.new()
			var s: AudioStreamOggVorbis = load(DIR + n + ".ogg")
			s.loop = true
			p.stream = s
			p.volume_db = -60
			p.bus = "Mundo"
			add_child(p)
			_amb[n] = p
		if not _amb[n].playing:
			_amb[n].play(randf() * _amb[n].stream.get_length() * 0.8)
		create_tween().tween_property(_amb[n], "volume_db", float(d[n]), t)
	for n in _amb:
		if not d.has(n) and n != "zumbido":
			var w := create_tween()
			w.tween_property(_amb[n], "volume_db", -60.0, t)
			w.tween_callback(_amb[n].stop)

func musica(n: String, db := -13.0, ciclo := true, t := 1.5) -> void:
	if n == _mus_n and (n == "" or _mus.playing):
		return
	_mus_n = n
	var w := create_tween()
	if _mus.playing:
		w.tween_property(_mus, "volume_db", -50.0, t)
	w.tween_callback(func():
		_mus.stop()
		if n != "":
			var s: AudioStreamOggVorbis = load(DIR + n + ".ogg")
			s.loop = ciclo
			_mus.stream = s
			_mus.volume_db = db
			_mus.play())

func _process(_dt: float) -> void:
	var t: float = Partida.num("tunel") * Partida.cfg.tunel
	_lp.cutoff_hz = lerpf(_lp.cutoff_hz, 20000.0 * pow(0.035, clampf(t * 1.15, 0.0, 1.0)), 0.05)
	AudioServer.set_bus_volume_db(_bus, -9.0 * t - 60.0 * silencio)
	if t > 0.12 and not _amb.has("zumbido"):
		ambientes_mas("zumbido")
	if _amb.has("zumbido"):
		_amb.zumbido.volume_db = lerpf(_amb.zumbido.volume_db, -58.0 + 38.0 * clampf(t * 1.4, 0.0, 1.0), 0.03)

func ambientes_mas(n: String) -> void:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load(DIR + n + ".ogg")
	s.loop = true
	p.stream = s
	p.volume_db = -60
	add_child(p)
	p.play()
	_amb[n] = p
