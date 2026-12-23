extends SceneTree
## Alarga el cuello del cuerpo unos centimetros por dentro de la cabeza: la nuca de la cara empieza mas arriba
## que el corte del cuerpo y de espalda se veia un hueco. Se corre UNA vez sobre cuerpo_m.res y cuerpo_f.res:
## godot --headless --script tools/cuello.gd
const SUBE := [0.014, 0.03, 0.05, 0.075]
func _initialize() -> void:
	var aj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://demo/gente/ajustes.json"))
	var cab: int = aj.huesos.find("head")
	for g in ["m", "f"]:
		var ruta := "res://demo/gente/mallas/cuerpo_%s.res" % g
		var am: ArrayMesh = load(ruta)
		if am.has_meta("cuello"):
			print(g, " ya estaba")
			continue
		var im := ImporterMesh.new()
		im.set_blend_shape_mode(am.blend_shape_mode)
		for f in am.get_blend_shape_count():
			im.add_blend_shape(am.get_blend_shape_name(f))
		var nombres := []
		for s in am.get_surface_count():
			nombres.append(am.surface_get_name(s))
			var a := am.surface_get_arrays(s)
			var bs := am.surface_get_blend_shape_arrays(s)
			_alarga(a, bs, aj.cuerpos[g].cabeza, cab, _caras(g, am.get_aabb().end.y))
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, bs, {}, null, nombres[s])
		im.generate_lods(60, 25, [])
		var o := im.get_mesh()
		for s in nombres.size():
			o.surface_set_name(s, nombres[s])
		for k in am.get_meta_list():
			o.set_meta(k, am.get_meta(k))
		o.set_meta("cuello", true)
		print(g, " guardado ", ResourceSaver.save(o, ruta, ResourceSaver.FLAG_COMPRESS))
	quit()

func _alarga(a: Array, bs: Array, cabeza: Array, cab: int, caras: Array) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var alto := -9.0
	for q in v:
		alto = maxf(alto, q.y)
	# orillas abiertas (soldando por posicion)
	var clave := func(q: Vector3) -> Vector3i: return Vector3i((q * 20000.0).round())
	var cara := {}
	for t in range(0, ix.size(), 3):
		for k in 3:
			var i := ix[t + k]
			var j := ix[t + (k + 1) % 3]
			var e := [clave.call(v[i]), clave.call(v[j])]
			cara[e] = [i, j, ix[t + (k + 2) % 3]]
	var orilla := []
	for e in cara:
		if not cara.has([e[1], e[0]]) and v[cara[e][0]].y > alto - 0.05 and v[cara[e][1]].y > alto - 0.05:
			orilla.append(cara[e])
	print("  orillas ", orilla.size(), " alto ", alto)
	var c := Vector3.ZERO
	for e in orilla:
		c += v[e[0]] / orilla.size()
	var eje := (Vector3(cabeza[0], cabeza[1], cabeza[2]) - c).normalized()
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var por := w.size() / v.size()
	var nuevo := {}
	var choque := {}
	var partes := [a] + bs
	var pone := func(i: int, dentro: int, k: int) -> int:
		if nuevo.has([i, k]):
			return nuevo[[i, k]]
		for p in partes:
			var pv: PackedVector3Array = p[Mesh.ARRAY_VERTEX]
			var d: Vector3 = pv[i] - c
			var alo: float = d.dot(eje)
			var la := d - eje * alo
			# por dentro de TODAS las caras: ninguna deja asomar el cuello junto a la oreja
			var ori: Vector3 = c + eje * (alo * (1.0 - k * 0.2) + SUBE[k])
			var dir := (d - eje * alo).normalized()
			var r: float = (d - eje * alo).length() * (1.0 - 0.012 * (k + 1))
			if not choque.has([i, k]):
				var lim := 9.0
				for t in caras:
					var h = Geometry3D.ray_intersects_triangle(ori, dir, t[0], t[1], t[2])
					if h != null:
						lim = minf(lim, ori.distance_to(h))
				choque[[i, k]] = lim
			pv.append(ori + dir * minf(r, choque[[i, k]] - 0.0025))
			p[Mesh.ARRAY_VERTEX] = pv
			for q in [Mesh.ARRAY_NORMAL]:
				var x: PackedVector3Array = p[q]
				var ra := v[i] - c
				x.append((x[i] * 0.3 + (ra - eje * ra.dot(eje)).normalized()).normalized())
				p[q] = x
			var tg: PackedFloat32Array = p[Mesh.ARRAY_TANGENT]
			for m in 4:
				tg.append(tg[i * 4 + m])
			p[Mesh.ARRAY_TANGENT] = tg
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var largo := maxf(v[i].distance_to(v[dentro]), 0.004)
		uv.append(uv[i] + (uv[dentro] - uv[i]) * minf(SUBE[k] / largo, 2.5))
		a[Mesh.ARRAY_TEX_UV] = uv
		if a[Mesh.ARRAY_TEX_UV2] != null:
			var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			u2.append(u2[i])
			a[Mesh.ARRAY_TEX_UV2] = u2
		if a[Mesh.ARRAY_COLOR] != null:
			var co: PackedColorArray = a[Mesh.ARRAY_COLOR]
			co.append(co[i])
			a[Mesh.ARRAY_COLOR] = co
		# de cuello a cabeza conforme sube
		var ww: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var bb: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var f: float = [0.25, 0.5, 0.75, 1.0][k]
		var puesto := false
		var menor := 0
		for m in por:
			if ww[i * por + m] < ww[i * por + menor]:
				menor = m
		for m in por:
			var h := bb[i * por + m]
			var pe := ww[i * por + m] * (1.0 - f)
			if h == cab and ww[i * por + m] > 0.0:
				pe += f
				puesto = true
			bb.append(h)
			ww.append(pe)
		if not puesto:
			bb[bb.size() - por + menor] = cab
			ww[ww.size() - por + menor] = f
		a[Mesh.ARRAY_WEIGHTS] = ww
		a[Mesh.ARRAY_BONES] = bb
		nuevo[[i, k]] = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() - 1
		return nuevo[[i, k]]
	for e in orilla:
		var i0: int = e[0]
		var j0: int = e[1]
		for k in SUBE.size():
			var i1: int = pone.call(e[0], e[2], k)
			var j1: int = pone.call(e[1], e[2], k)
			ix.append_array(PackedInt32Array([j0, i0, i1, j0, i1, j1]))
			i0 = i1
			j0 = j1
	a[Mesh.ARRAY_INDEX] = ix

## Triangulos de piel de todas las caras de ese genero alrededor del corte (solo donde ya se ven)
func _caras(g: String, alto: float) -> Array:
	var o := []
	var av: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://demo/rostros/rostros.json")).avatares
	for n in av:
		if av[n].g != g:
			continue
		var m: ArrayMesh = load("res://demo/rostros/mallas/rostro_%s.res" % n)
		for s in m.get_surface_count():
			if m.surface_get_name(s) != "rostro":
				continue
			var a := m.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var co: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var y := v[ix[t]].y
				if y > alto - 0.04 and y < alto + 0.1 and co[ix[t]].g < 0.95:
					o.append([v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]])
	print("  triangulos de caras ", g, " ", o.size())
	return o
