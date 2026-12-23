extends RefCounted
class_name Graficos
## La imagen del juego en un solo lugar.
## vivo() da el aspecto base en cualquier equipo: curva de color de cine (ACES), brillo alrededor
## de lo muy iluminado, contraste, saturacion y una gradacion de color (sombras frescas, luces
## calidas). En PC (Forward+) ajustar_entorno() suma lo que solo existe ahi: luz global,
## oclusion y niebla con volumen. El juego no cambia: solo cuanto se ve.

## Metodo de dibujo: "forward_plus" (PC), "mobile" (iPhone y Android) o "gl_compatibility" (web)
static func metodo() -> String:
	return RenderingServer.get_current_rendering_method()

static func es_pc() -> bool:
	return metodo() == "forward_plus"

## App de telefono: mas detalle que la web, sin los efectos que solo tiene la PC
static func es_app() -> bool:
	return metodo() == "mobile"

## Hay presupuesto para pasto 3D, texturas grandes y mas sombras
static func alto() -> bool:
	return metodo() != "gl_compatibility"

static func perfil() -> String:
	return "pc" if es_pc() else "app" if es_app() else "web"

## Con que calidad arranca: un telefono con 12 GB (iPhone 17 Pro) empieza en alto; si no aguanta, el juego baja solo
static func calidad_inicial() -> int:
	if OS.has_feature("ios") or OS.has_feature("android"):
		return 2 if int(OS.get_memory_info().get("physical", 0)) > 9_000_000_000 else 1
	return 1

static var _lut: ImageTexture3D

## Tabla de color 3D: curva en S suave, sombras hacia azul verdoso, luces hacia ambar,
## y mas saturacion en los tonos medios sin quemar la piel.
static func lut() -> ImageTexture3D:
	if _lut:
		return _lut
	const N := 17
	var capas: Array[Image] = []
	# curva en S alrededor de 0.45
	var s := func(x: float) -> float: return clampf(x + 0.22 * x * (1.0 - x) * (x - 0.45) * 2.2, 0.0, 1.0)
	for b in N:
		var im := Image.create(N, N, false, Image.FORMAT_RGB8)
		for g in N:
			for r in N:
				var c := Vector3(r, g, b) / float(N - 1)
				var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3(s.call(c.x), s.call(c.y), s.call(c.z))
				# saturacion extra en medios tonos, menos en extremos
				var l2 := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				# los tonos de piel (rojo > verde > azul, poco separados) casi no se tocan
				var piel := 1.0 if (c.x > c.y and c.y > c.z and c.x - c.z < 0.45) else 0.0
				var sat := 1.0 + (0.16 - 0.14 * piel) * (1.0 - absf(l2 - 0.5) * 2.0)
				c = Vector3(l2, l2, l2).lerp(c, sat)
				# division de tono: sombras frescas, luces calidas
				var sombra := clampf(1.0 - l * 2.2, 0.0, 1.0)
				var luz := clampf((l - 0.55) * 2.2, 0.0, 1.0)
				c += Vector3(-0.018, 0.004, 0.03) * sombra + Vector3(0.03, 0.012, -0.025) * luz
				im.set_pixel(r, g, Color(clampf(c.x, 0, 1), clampf(c.y, 0, 1), clampf(c.z, 0, 1)))
		capas.append(im)
	_lut = ImageTexture3D.new()
	_lut.create(Image.FORMAT_RGB8, N, N, N, false, capas)
	return _lut

## Aspecto base de todas las escenas. tipo: "exterior", "interior" o "cine"
static func vivo(e: Environment, tipo := "exterior") -> void:
	if tipo == "cine":
		# el vientre y la sala ya traen su luz y su curva; solo se aviva el color
		e.adjustment_enabled = true
		e.adjustment_saturation = 1.1
		e.adjustment_contrast = 1.03
		e.adjustment_color_correction = lut()
		return
	# AgX conserva el color de la piel en la luz fuerte y en la sombra; la curva anterior la volvia
	# naranja arriba y negra abajo
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_agx_contrast = 1.42
	e.tonemap_exposure = {"exterior": 1.45, "interior": 1.35, "cine": 1.0}[tipo]
	e.glow_enabled = true
	e.glow_normalized = true
	e.glow_intensity = 0.55 if tipo != "cine" else 0.9
	e.glow_strength = 1.0
	e.glow_bloom = 0.03
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.glow_hdr_threshold = 1.15
	e.glow_hdr_scale = 2.0
	for i in 7:
		e.set_glow_level(i, [0.0, 0.0, 1.0, 1.0, 1.0, 0.6, 0.0][i])
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.05
	e.adjustment_saturation = 1.15
	e.adjustment_color_correction = null

## tipo: "exterior" (campus), "interior" (cuartos) o "cine" (vientre y sala, ya iluminados)
static func ajustar_entorno(e: Environment, tipo := "exterior") -> void:
	vivo(e, tipo)
	if not es_pc():
		return
	e.ssao_enabled = true
	e.ssao_radius = 1.2 if tipo != "cine" else 0.4
	e.ssao_intensity = 1.6
	e.ssil_enabled = tipo != "cine"
	if tipo == "exterior":
		e.sdfgi_enabled = true
		e.sdfgi_use_occlusion = true
		e.sdfgi_cascades = 4
		e.volumetric_fog_enabled = true
		e.volumetric_fog_density = 0.006
		e.volumetric_fog_anisotropy = 0.6
		e.volumetric_fog_length = 90.0
	if tipo == "cine":
		e.volumetric_fog_enabled = e.fog_enabled
		e.volumetric_fog_density = e.fog_density * 0.5
		e.volumetric_fog_albedo = e.fog_light_color

static func ajustar_sol(l: DirectionalLight3D) -> void:
	if not alto():
		return
	l.light_angular_distance = 0.6
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	l.light_volumetric_fog_energy = 1.0

## Lo que tapan la isla y las esquinas del telefono, en unidades de la interfaz: x izquierda, y derecha
static func orillas(v: Viewport) -> Vector2:
	if OS.has_environment("ORILLAS"):
		var f := float(OS.get_environment("ORILLAS")); return Vector2(f, f)
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var pan := Vector2(DisplayServer.window_get_size())
	var seg := Rect2(DisplayServer.get_display_safe_area())
	if pan.x < 1.0 or seg.size.x < 1.0:
		return Vector2.ZERO
	var k := v.get_visible_rect().size.x / pan.x
	return Vector2(maxf(seg.position.x, 0.0), maxf(pan.x - seg.end.x, 0.0)) * k

## iPhone: se dibuja por debajo de la resolucion de la pantalla y MetalFX la reconstruye
static func escala(v: Viewport, calidad: int, extra := 1.0) -> void:
	if OS.has_feature("ios"):
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
		v.scaling_3d_scale = [0.55, 0.70, 0.85][calidad] * extra
	else:
		v.scaling_3d_scale = [0.67, 1.0, 1.0][calidad] * extra

static func ajustar_vista(v: Viewport) -> void:
	if not alto():
		return
	v.msaa_3d = Viewport.MSAA_4X
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	v.use_taa = false
	v.mesh_lod_threshold = 0.5

## Orillas un poco mas oscuras, como en una lente: centra la mirada. Va debajo de la interfaz.
static func vineta(padre: Node, fuerza := 0.32) -> CanvasLayer:
	var capa := CanvasLayer.new()
	capa.layer = -10
	capa.name = "Vineta"
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.02, 0.01, 0.03, fuerza))
	g.add_point(0.55, Color(0, 0, 0, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.08, 1.08)
	t.width = 256
	t.height = 256
	var r := TextureRect.new()
	r.texture = t
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(r)
	padre.add_child(capa)
	return capa


## Sombras y reflejos dentro de los cuartos: solo se apagan en la calidad mas baja
static func sombras_adentro() -> bool:
	return int(Partida.cfg.get("calidad", 1)) > 0 and RenderingServer.get_current_rendering_method() != "gl_compatibility"
