extends Node
# mide cuanto cuesta cada cosa del campus (solo pruebas)
func _ready():
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(3.0).timeout
	var u = get_parent().u
	var d = u.d
	await mide("todo")
	d.gente.visible = false
	await mide("sin gente")
	for a in d.actores.values(): a.visible = false
	await mide("sin personajes")
	d.gente.visible = true
	for a in d.actores.values(): a.visible = true
	d.m.sol.shadow_enabled = false
	await mide("sin sombra")
	d.m.sol.shadow_enabled = true
	var arb = d.m.get_children().filter(func(n): return n is MultiMeshInstance3D and n.multimesh.mesh and "arbol" in n.multimesh.mesh.resource_path)
	for a in arb: a.visible = false
	await mide("sin arboles (%d grupos)" % arb.size())
	for a in arb: a.visible = true
	var otros = d.m.get_children().filter(func(n): return n is MultiMeshInstance3D and not arb.has(n))
	for a in otros: a.visible = false
	await mide("sin otros grupos (%d)" % otros.size())
	for a in otros: a.visible = true
	var camp = d.m.get_children().filter(func(n): return n is Node3D and not n is MultiMeshInstance3D and not n is Light3D and n.visible)
	for a in camp:
		a.visible = false
		await mide("sin %s (%d mallas)" % [a.name, a.find_children("*", "MeshInstance3D", true, false).size()])
		a.visible = true
	get_tree().quit()
func mide(n):
	for k in 3: await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	var t0 := Time.get_ticks_msec()
	for k in 2: await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_msec() - t0) / 2
	RenderingServer.render_loop_enabled = false
	var r := func(q): return RenderingServer.get_rendering_info(q)
	print("  PERF %-34s dibujos=%-5d triangulos=%-6dk  %d ms" % [n, r.call(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.call(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, ms])
