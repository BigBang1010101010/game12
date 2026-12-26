extends Node3D
## Prueba del catalogo: cambia un personaje, un edificio y un mueble SOLO con otro catalogo.json.
##   HACER=1     crea las piezas de prueba en arte/pruebas (glTF)
##   CATALOGO=.. usa ese catalogo
func _ready() -> void:
	if OS.has_environment("HACER"):
		_personaje(); _edificio(); _silla()
		print("PIEZAS LISTAS"); get_tree().quit(); return
	Partida.nueva()
	Partida.cfg.calidad = 1
	var m := Mundo.new(); add_child(m); Graficos.ajustar_vista(get_viewport()); m.poner_calidad()
	var viejo: Node3D = m.find_child("h_biblioteca", true, false)
	var nuevo: Node3D = m.get_node_or_null("widener")
	var e := Persona.nueva("eleanor"); add_child(e)
	var z := Persona.nueva("lucia", {}, "zara"); add_child(z)
	var s := MiCuarto.objeto("silla"); add_child(s)
	print("EDIFICIO viejo visible=", viejo.visible, " nuevo=", Arte.caja(nuevo).size if nuevo else "no")
	print("PERSONAJE final=", e.hecho, " animaciones=", e.anim.get_animation_list().size(), " formas=", e._g.keys(), " faltan=", e.validar(true))
	print("OTRO sin final=", z.hecho, "  MUEBLE ", Arte.hay("muebles", "cuarto_silla"), " ", Arte.caja(s).size)
	for q in ["Caminar", "Sentado", "Hablar"]:
		e.tocar(q, 0.0)
	e.ponerse({"arriba": ["sudadera", "9c2236"]}); e.peinar("x", "")
	for q in [e, z]:
		q.ponerse({})
		print("ROPA ", q.quien, " ", q.atuendo.keys(), " piezas puestas ", q._puesto.size())
	if not OS.has_environment("SOLO_DATOS"):
		var d: Dictionary = Interiores.cuarto(m); var n: Node3D = d.nodo; n.position = Vector3(3000, 0, 0); add_child(n)
		m.poner_hora(15.0); m.adentro(true, "c9b9a4", 0.7)
		remove_child(s); n.add_child(s); s.position = Vector3(0.7, 0, -0.7); s.rotation.y = 0.5
		remove_child(e); n.add_child(e); e.position = Vector3(-0.35, 0, -0.5); e.rotation.y = PI; e.tocar("Quieto", 0.0)
		remove_child(z); n.add_child(z); z.position = Vector3(-1.2, 0, -0.7); z.rotation.y = PI
		var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 55
		cam.look_at_from_position(Vector3(2999.8, 1.35, 2.3), Vector3(2999.8, 0.85, -1.0))
		for q in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("SALIDA"), 0.9)
	print("FIN PRUEBA ARTE")
	OS.kill(OS.get_process_id())

func _mat(c: String) -> StandardMaterial3D:
	var x := StandardMaterial3D.new(); x.albedo_color = Color(c); x.roughness = 0.6; return x

func _guarda(n: Node3D, r: String) -> void:
	var g := GLTFDocument.new(); var st := GLTFState.new()
	print(r, " ", g.append_from_scene(n, st), " ", g.write_to_filesystem(st, ProjectSettings.globalize_path("res://arte/pruebas/" + r)))

func _bloque(p: Node3D, c: Vector3, t: Vector3, col: String) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = t; m.mesh = b; m.material_override = null; b.material = _mat(col); m.position = c; p.add_child(m)

func _silla() -> void:
	var n := Node3D.new(); add_child(n)
	_bloque(n, Vector3(0, 0.45, 0), Vector3(0.46, 0.05, 0.46), "1f8a8a"); _bloque(n, Vector3(0, 0.75, -0.21), Vector3(0.46, 0.5, 0.04), "1f8a8a")
	for i in 4: _bloque(n, Vector3(-0.2 + 0.4 * (i % 2), 0.22, -0.2 + 0.4 * (i / 2)), Vector3(0.04, 0.44, 0.04), "e0b040")
	_guarda(n, "silla.glb")

func _edificio() -> void:
	var n := Node3D.new(); add_child(n)
	_bloque(n, Vector3(0, 10, 0), Vector3(70, 20, 60), "2f6f9f")
	for i in 8: _bloque(n, Vector3(-30 + i * 8.5, 8, 31), Vector3(1.6, 16, 1.6), "f0f0f0")
	_guarda(n, "edificio.glb")

## Esqueleto del juego con ropa y una cabeza de bloque: lo que mandaria un artista
func _personaje() -> void:
	var n: Node3D = load(Arte.ruta("esqueletos", "persona_f")).instantiate(); add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for x in n.find_children("*", "MeshInstance3D", true, false): x.free()
	for x in n.find_children("*", "AnimationPlayer", true, false): x.free()
	var skin := Skin.new()
	for h in Persona.ajustes().huesos: skin.add_named_bind(h, sk.get_bone_global_rest(sk.find_bone(h)).affine_inverse())
	for q in [["ropa_traje_f_f", "7a2f8f"]]:
		var m := MeshInstance3D.new(); m.mesh = Persona._malla_de(q[0]).duplicate(); m.mesh.surface_set_material(0, _mat(q[1])); m.name = q[0]
		sk.add_child(m); m.skin = skin; m.skeleton = NodePath("..")
	var hb := sk.find_bone("head"); var c := sk.get_bone_global_rest(hb).origin + Vector3(0, 0.1, 0.01)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bm := BoxMesh.new(); bm.size = Vector3(0.19, 0.24, 0.2); var a := bm.get_mesh_arrays()
	for i in a[Mesh.ARRAY_INDEX]:
		st.set_normal(a[Mesh.ARRAY_NORMAL][i]); st.set_bones(PackedInt32Array([Persona.ajustes().huesos.find("head"), 0, 0, 0])); st.set_weights(PackedFloat32Array([1, 0, 0, 0])); st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + c)
	var cab := MeshInstance3D.new(); cab.name = "cabeza"; cab.mesh = st.commit(); cab.mesh.surface_set_material(0, _mat("f2c14e")); sk.add_child(cab); cab.skin = skin; cab.skeleton = NodePath("..")
	_guarda(n, "personaje.glb")
