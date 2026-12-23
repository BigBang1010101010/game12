extends SceneTree
## Mide el tono real del cuello de cada cara (junto a la orilla) y el del cuello de cada piel de cuerpo, y lo apunta en
## rostros.json para que se junten sin escalon. Se corre despues de gente_godot.gd -- cara:
## godot --headless --script tools/tono_cuello.gd | grep real > /tmp/tono.txt  y luego python tools/tono_cuello.py
func _initialize() -> void:
	var R := "res://demo/rostros/rostros.json"
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(R))
	for n in d.avatares:
		var am: ArrayMesh = load("res://demo/rostros/mallas/rostro_%s.res" % n)
		var im: Image = (load(Rostro.DIR + "tex/%s_c.jpg" % n) as Texture2D).get_image()
		var t := Vector3.ZERO
		var k := 0.0
		var at := Vector3.ZERO
		var ka := 0.0
		for s in am.get_surface_count():
			if am.surface_get_name(s) != "rostro":
				continue
			var a := am.surface_get_arrays(s)
			for i in a[Mesh.ARRAY_VERTEX].size():
				var g: float = a[Mesh.ARRAY_COLOR][i].g
				if g <= 0.02 or g >= 0.36:
					continue
				if a[Mesh.ARRAY_NORMAL][i].z > 0.35:
					t += _px(im, a[Mesh.ARRAY_TEX_UV][i])
					k += 1.0
				elif a[Mesh.ARRAY_NORMAL][i].z < -0.35:
					at += _px(im, a[Mesh.ARRAY_TEX_UV][i])
					ka += 1.0
		if k < 4.0:
			print(n, " sin orilla")
			continue
		t /= k
		var c := Rostro.v3(d.avatares[n].cuello)
		at = at / ka if ka >= 3.0 else t
		print("%s  n=%d  real %s  apuntado %s  razon %s  nuca %s  n=%d  nuca/frente %s" % [n, k, t.snappedf(0.001), c.snappedf(0.001), (t / c).snappedf(0.01), at.snappedf(0.001), ka, (at / t).snappedf(0.01)])
	quit()

func _px(im: Image, uv: Vector2) -> Vector3:
	if im.is_compressed():
		im.decompress()
	var w := im.get_width()
	var h := im.get_height()
	var c := Vector3.ZERO
	for dx in [-6, 0, 6]:
		for dy in [-6, 0, 6]:
			var p := im.get_pixel(clampi(int(uv.x * w) + dx, 0, w - 1), clampi(int(uv.y * h) + dy, 0, h - 1)).srgb_to_linear()
			c += Vector3(p.r, p.g, p.b)
	return c / 9.0
