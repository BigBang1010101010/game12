extends Node3D
## Desarrollo: uniformes y maquinas de remo. VER=uniformes|erg|pista|alberca|rio
func _ready() -> void:
	Partida.nueva()
	var m := Mundo.new(); add_child(m)
	var c := Camera3D.new(); add_child(c); c.current = true; c.near = 0.05; c.far = 650
	for i in 3: await get_tree().process_frame
	for ver in OS.get_environment("VER").split(","):
		var cual: String = {"uniformes": "pista", "pelo": "pista", "erg": "ergometros", "bote": "rio"}.get(ver, ver)
		var s: Dictionary = Callable(Interiores, cual).call(m)
		s.nodo.position = Vector3(3000, 0, 0); add_child(s.nodo)
		m.poner_hora({"alberca": 17.0, "erg": 16.5}.get(ver, 9.5)); m.adentro(true, "d8d4cc", 0.7)
		if cual in ["pista", "rio", "estadio"]: m.al_aire()
		var o: Vector3 = s.nodo.position
		var fotos := []
		var cr: CarreraRemo
		var bo := {}
		if ver == "bote":
			cr = CarreraRemo.new(); cr.sala = s; cr.s = {"botes": [1, 2]}
			for w in 2:
				var b := cr._bote(w, Color("8b1e2d") if w == 0 else Color("1b3a78"), w == 0, RandomNumberGenerator.new())
				b[0].position = Vector3(w * -14.0, 0, 200); var q := {"nodo": b[0], "remos": b[1], "gente": b[2], "fase": 0.05}
				if w == 0: bo = q
				else: cr._reman(q)
		if ver == "erg":
			var fs := []
			for k in 4:
				var p := Persona.nueva(["g2", "jm2", "g5", "g7"][k]) if k == 1 else Gente.uno(["g2", "", "g5", "g7"][k], RandomNumberGenerator.new())
				var f := CarreraErg.maquina(s.nodo, Vector3(s.maquinas[k], 0.02, 0), p, ["2f4a6e", "8b1e2d", "3d4a3c", "5a4470"][k]); f.fase = [0.2, 0.0, 0.5, 0.35][k]; fs.append(f)
			for x in [0.0, 0.25, 0.5, 0.75]: fotos.append([Vector3(s.maquinas[1] - 2.7, 1.55, -2.5), Vector3(s.maquinas[1] + 0.35, 0.72, 0.15), 40.0, func(): fs[1].fase = x; fs.map(func(f): CarreraErg.rema(f, 0.1))])
		elif ver == "pelo":
			for k in 4:
				var p := Persona.nueva("jm2"); s.nodo.add_child(p); p.position = Vector3(40.0 + k * 0.5, 0.03, 0); p.rotation.y = 0.3
				if k > 0: p.peinar(["", "corto", "despeinado", "rizado"][k], ["", "1c1410", "6b4a30", "1c1410"][k])
				prints(p.datos.pelo, p.datos.color_pelo)
			fotos = [[Vector3(40.75, 2.35, 1.6), Vector3(40.75, 1.62, 0), 48.0, func(): pass], [Vector3(40.75, 1.9, -1.7), Vector3(40.75, 1.6, 0), 48.0, func(): pass]]
		elif ver == "uniformes":
			var q := [["g1", "pista"], ["g7", "pista"], ["g5", "remo"], ["g9", "remo"], ["jm2", "nado"], ["g6", "nado"], ["g13", "nado"]]
			for k in q.size():
				var p := Gente.uno(q[k][0], RandomNumberGenerator.new()) if q[k][0] != "jm2" else Persona.nueva("jm2")
				s.nodo.add_child(p); p.position = Vector3(40.0 + k * 0.85, 0.03, 0); p.uniformar(q[k][1], ["8b1e2d", "1b3a78", "8b1e2d", "00693e", "8b1e2d", "1b3a78", "e2781e"][k], "17171c")
			fotos = [[Vector3(42.5, 1.3, -5.0), Vector3(42.5, 0.92, 0), 50.0, func(): pass], [Vector3(44.2, 1.5, -2.0), Vector3(44.2, 1.25, 0), 45.0, func(): pass], [Vector3(42.0, 1.4, 5.0), Vector3(42.0, 0.92, 0), 50.0, func(): pass]]
		else:
			fotos = {"pista": [[Vector3(48, 3.2, 34), Vector3(41, 1, 0), 55.0, func(): pass]], "alberca": [[Vector3(-14, 4.5, 26), Vector3(2, 0, -5), 60.0, func(): pass]], "rio": [[Vector3(14, 5, 200), Vector3(0, 0, 150), 55.0, func(): pass]], "bote": [[Vector3(7.5, 2.6, 191.5), Vector3(0, 0.3, 199.5), 50.0, func(): cr._reman(bo)], [Vector3(4.0, 1.4, 197), Vector3(0, 0.4, 200.5), 45.0, func(): bo.fase = 0.42; cr._reman(bo)]], "estadio": [[Vector3(-12, 6, 50), Vector3(6, 3, -30), 60.0, func(): pass]]}[ver]
		var n := 0
		for f in fotos:
			c.look_at_from_position(o + f[0], o + f[1]); c.fov = f[2]
			for i in 14:
				f[3].call()
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("/tmp/cap_d_%s%d.jpg" % [ver, n], 0.93); n += 1
		s.nodo.queue_free()
		await get_tree().process_frame
	get_tree().quit()
