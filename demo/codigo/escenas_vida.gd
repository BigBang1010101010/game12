extends RefCounted
class_name EscenasVida
## Los lugares del campus por dentro, ya ocupados por quien debe estar ahi a esa hora:
## clases que empiezan aunque no llegues, Widener, Annenberg y los partidos.

const PROFES := [["p_michael", "Prof. Hale"], ["p_denise", "Prof. Whitlock"], ["p_vikram", "Prof. Iyer"], ["p_sarah", "Prof. Lindgren"], ["p_emeka", "Prof. Obi"], ["p_jiyeon", "Prof. Han"], ["p_tomas", "Prof. Moretti"], ["p_layla", "Prof. Nasser"]]

static func profe(curso: String) -> Array:
	var l := PROFES.filter(func(x): return not x[0] in ["p_" + str(Partida.v.get("madre", "")), "p_" + str(Partida.v.get("padre", ""))])
	return l[Datos.de("cursos").cursos.keys().find(curso) % l.size()]

static func _tema(curso: String, d: int) -> Dictionary:
	var l := Practica.banco(curso)
	return l[(Calendario.semana(d) * 2 + Calendario.dow(d) / 2) % l.size()]

## Entra a una clase en curso (o por empezar). `mia`: es un curso tuyo y cuenta la asistencia.
static func clase(s: Semestre, curso: String, mia: bool) -> void:
	var c := s.campus
	var d := s.d
	var v := s.v
	var di := c.dia()
	var k: Dictionary = Academico.cat().cursos[curso]
	var tarde := int((c.hora() - float(k.ini)) * 60.0) if c.hora() < float(k.fin) else 0
	c.haciendo = "clase_" + curso if mia else "explorar"
	c.entrar()
	await d.entrar("aula", c.hora(), "entra", ["d9d0c0", 0.95])
	var pr := profe(curso)
	Interfaz.APODOS["profe"] = pr[1]
	var x := d.poner("profe", d.marca("profe"), d.sala.marcas.profe[1], "Hablar", pr[0])
	x.mirar_a = null
	var h := maxi(int(c.hora()), int(k.ini))
	var asientos: Array = d.sala.asientos
	var mio: Array = asientos[9 * 2 + 4]
	var reserv := [mio]
	var quienes: Array = Vida.en(v, "aula:" + curso, di, h)
	# tus conocidos que toman el curso se sientan cerca de ti
	var j := 0
	for a in quienes:
		if a.id != "" and j < 3:
			var t: Array = asientos[9 * 2 + [3, 5, 6][j]]
			reserv.append(t)
			d.poner(a.id, d.sala.nodo.position + t[0], t[1], "Sentado", str(a.cuerpo))
			j += 1
	c.llenar(quienes, asientos, 0.04, reserv)
	var q := _tema(curso, di)
	var pz: Array = d.sala.pizarra
	pz[0].text = str(k.nombre)
	pz[1].text = str(q.get("tema", ""))
	pz[2].text = "Semana %d\n%d inscritos" % [Calendario.semana(di), Vida.inscritos(v, curso, Calendario.semestre(di)).size() + int(mia)]
	d.son.ambientes({"platica": -30.0})
	await d.ui.fundido(0.0, 0.7)
	d.libre(true)
	if tarde > 5:
		d.ui.nota("La clase ya empezó hace %d minutos. %d personas toman apuntes." % [tarde, quienes.size()])
	else:
		d.ui.nota("%d personas en el salón. %s acomoda sus notas." % [quienes.size(), pr[1]])
	var u_s := d.uso(d.sala.nodo.position + Vector3(6.4, 0.3, -1.0), 2.6, "Sentarte en la tercera fila")
	var u_x := d.uso(d.marca("sale"), 1.4, "Salir sin hacer ruido")
	d.ui.objetivo("Siéntate", d.sala.nodo.position + Vector3(6.4, 1.6, -1.0), CampusVivo.reloj_txt(c.hora()))
	if s.auto:
		d._usado.emit.call_deferred(u_s)
	var u = null
	while not u in [u_s, u_x]:
		u = await d._usado
	d.ui.objetivo("")
	if u == u_s:
		await _leccion(s, curso, mia, mio, q, quienes, tarde)
		s.historia.hecho("clase")
	d.usos.clear()
	c.haciendo = "explorar"
	var p := c.punto_edificio(CampusVivo.edificio(curso))
	await c.salir(c._libre(p + (d.m.punto("patio") - p).normalized() * 3.0), d.m.punto("patio"))

static func _leccion(s: Semestre, curso: String, mia: bool, asiento: Array, q: Dictionary, quienes: Array, tarde: int) -> void:
	var c := s.campus
	var d := s.d
	var v := s.v
	var k: Dictionary = Academico.cat().cursos[curso]
	d.libre(false)
	d.ui.ocupado = true
	await d.ui.fundido(1.0, 0.3)
	d.j.fijo = true
	d.j.global_position = d.sala.nodo.position + asiento[0]
	d.j.cuerpo.rotation.y = asiento[1]
	d.j.persona.tocar("Sentado", 0.0)
	await d.ui.fundido(0.0, 0.4)
	var di := c.dia()
	var horas := maxi(1, int(k.fin) - maxi(int(c.hora()), int(k.ini)))
	var banco := Practica.banco(curso)
	for hh in horas:
		var p: Dictionary = banco[(banco.find(q) + hh) % banco.size()] if hh > 0 else q
		d.sala.pizarra[1].text = str(p.tema)
		await _di(s, "profe", ["Hoy: %s. Si algo no se entiende, levanten la mano antes, no después del examen." % str(p.tema).to_lower(), "Sigamos con %s. Esto sí viene." % str(p.tema).to_lower()][mini(hh, 1)])
		await _di(s, "profe", "A ver. " + str(p.p))
		var i := 1
		var orden := [0, 1, 2]
		orden.sort_custom(func(a, b): return Vida.azar(a, di, hh) < Vida.azar(b, di, hh))
		var ops: Array = orden.map(func(z): return "Levantar la mano: " + str(p.ops[z]))
		ops.append("Tomar apuntes y callar")
		ops.append("Mirar el teléfono")
		i = await _elige(s, ops, s.rng.randi() % 3 if s.auto else -1)
		var otro: Dictionary = quienes[int(Vida.azar(di, hh, 3) * quienes.size()) % quienes.size()] if not quienes.is_empty() else {"nombre": "Alguien", "id": ""}
		if i < 3 and orden[i] == 0:
			await _di(s, "profe", ["Exacto. %s", "Eso es. %s", "Bien visto. %s"][int(Vida.azar(di, hh) * 3.0) % 3] % str(p.por))
			if mia:
				v.cursos[curso].oficina += 1.0
				v.cursos[curso].dominio = minf(100.0, v.cursos[curso].dominio + 0.8)
			Datos.suma(v, "social.rep", 0.5)
			d.ui.nota("%s voltea a verte y apunta algo." % otro.nombre)
		elif i < 3:
			await _di(s, "profe", "No, pero es el error que vale la pena cometer aquí. ¿Alguien más?")
			await _di(s, "voz", "%s contesta: \"%s\". %s" % [otro.nombre, p.ops[0], p.por])
			Cuerpo.cambia(v, "estres", 2.0)
			if mia:
				v.cursos[curso].dominio = minf(100.0, v.cursos[curso].dominio + 0.5)
		elif i == 3:
			await _di(s, "voz", "%s contesta: \"%s\". Lo apuntas. %s" % [otro.nombre, p.ops[0], p.por])
			if mia:
				v.cursos[curso].dominio = minf(100.0, v.cursos[curso].dominio + 0.4)
		else:
			await _di(s, "voz", "Cuando levantas la vista ya borraron el pizarrón.")
			Cuerpo.cambia(v, "estres", -1.0)
			Datos.suma(v, "social.pantalla", 1.0)
		if not mia:
			Datos.suma(v, "hab." + str(k.area), 0.02, 0.0, 10.0)
		await c.pasar(1, "clase_" + curso if mia else "explorar", false)
	d.ui.cerrar_dialogo()
	if not mia:
		Brujula.gusto(v, "oyente_" + curso)
	# al final, alguien del grupo te habla
	var cand := quienes.filter(func(a): return a.id == "")
	if mia and not cand.is_empty():
		var a: Dictionary = cand[int(Vida.azar(di, 8, int(k.ini)) * cand.size()) % cand.size()]
		var con: Dictionary = Partida.v.get("conocidos", {})
		var veces := int(con.get(a.nombre, 0))
		con[a.nombre] = veces + 1
		Partida.v.conocidos = con
		var i := await s.pregunta("Al salir", ("%s, de %s, te alcanza en el pasillo. \"¿Le entendiste a lo último?\"" if veces == 0 else "%s, de %s, te guarda el paso en la puerta. \"Otra vez nosotros.\"") % [a.nombre, a.carrera], ["Explicarle lo que entendiste", "Proponerle estudiar juntos el jueves", "Decir que llevas prisa"])
		if i == 0:
			v.cursos[curso].dominio = minf(100.0, v.cursos[curso].dominio + 1.2)
			Datos.suma(v, "social.red", 0.6)
			Brujula.gusto(v, "ensena")
			d.ui.nota("Al explicarlo te diste cuenta de lo que te faltaba.")
		elif i == 1:
			Datos.suma(v, "social.red", 1.0)
			Registro.mensaje(v, di, a.nombre, "Soy %s, de %s. ¿Jueves en Widener? Llevo snacks y muy pocas respuestas." % [str(a.nombre).split(" ")[0], str(k.nombre).split(":")[0]])

static func _di(s: Semestre, q: String, t: String) -> void:
	if s.auto:
		return
	await s.d.ui.decir(q, t)

static func _elige(s: Semestre, ops: Array, auto: int) -> int:
	if s.auto:
		return maxi(auto, 0)
	return await s.d.ui.elegir(ops)

# ------------------------------------------------------------------ Widener

static func biblioteca(s: Semestre) -> void:
	var c := s.campus
	var d := s.d
	var v := s.v
	c.haciendo = "explorar"
	c.entrar()
	await d.entrar("biblioteca", c.hora(), "entra", ["cbb99a", 0.75])
	d.son.ambientes({"platica": -40.0})
	var u := {}
	var arma := func():
		d.quitar()
		d.usos.clear()
		u.clear()
		var asientos: Array = d.sala.asientos
		var mio: Array = asientos[5]
		var aqui: Array = Vida.en(v, "biblioteca", c.dia(), int(c.hora()))
		var n := 0
		var reserv := [mio]
		for a in aqui:
			if a.id != "" and n < 3:
				var t: Array = asientos[[1, 2, 14][n]]
				reserv.append(t)
				d.poner(a.id, d.sala.nodo.position + t[0], t[1], "Sentado", str(a.cuerpo))
				u["p_" + a.id] = d.uso(d.sala.nodo.position + t[0], 1.7, "Hablar bajito con " + a.nombre)
				n += 1
		c.llenar(aqui, asientos, 0.03, reserv)
		s.misiones.en_sala("biblioteca", aqui, u)
		u.mesa = d.uso(d.sala.nodo.position + mio[0], 1.6, "Sentarte a estudiar")
		u.most = d.uso(d.marca("mostrador"), 2.4, "Preguntar en el mostrador")
		u.sale = d.uso(d.marca("sale"), 1.5, "Salir")
		return aqui.size()
	var cuantos: int = arma.call()
	await d.ui.fundido(0.0, 0.7)
	d.libre(true)
	d.ui.nota("Sala de lectura de Widener. %d de tu generación estudian aquí a esta hora." % cuantos)
	while true:
		if s.auto:
			d._usado.emit.call_deferred(u.mesa if not s.auto_ya else u.sale)
			s.auto_ya = true
		var x = await d._usado
		if x == u.sale:
			break
		elif x == u.mesa:
			d.libre(false)
			d.j.fijo = true
			d.j.global_position = d.sala.nodo.position + d.sala.asientos[5][0]
			d.j.cuerpo.rotation.y = d.sala.asientos[5][1]
			d.j.persona.tocar("Sentado", 0.2)
			await s.estudiar_aqui()
			if not c.activo or v.hoy.fin:
				return
			d.j.fijo = false
			await d.ui.fundido(1.0, 0.3)
			d.j.llevar(d.sala.nodo.position + d.sala.asientos[5][0] + Vector3(-1.6, 0, 1.2), 0.0)
			arma.call()
			await d.ui.fundido(0.0, 0.4)
			d.libre(true)
		elif x == u.most:
			await s._aviso("En el mostrador", ["\"Hay más de tres millones de libros en este edificio\", dice. \"El que buscas está en el piso D.\"", "\"Si oyes pasos en el piso D y no ves a nadie, es la calefacción\", dice. Lo dice muy rápido.", "\"La señora Widener pidió que su hijo tuviera flores frescas en su sala\", te cuenta. \"Ahí siguen.\""][s.rng.randi() % 3])
			d.libre(true)
		else:
			for q in u.keys():
				if u[q] == x and str(q).begins_with("p_"):
					await s.charla(str(q).substr(2))
			s.misiones.uso_sala(x)
	d.usos.clear()
	var p := d.m.punto("escalinata_abajo", 0.1)
	await c.salir(p, d.m.punto("patio"))

# ------------------------------------------------------------------ Annenberg

static func comedor(s: Semestre) -> void:
	var c := s.campus
	var d := s.d
	var v := s.v
	c.entrar()
	await d.entrar("comedor", c.hora(), "entra", ["d8c1a0", 0.86])
	d.son.ambientes({"murmullo": -15.0})
	var aqui: Array = Vida.en(v, "comedor", c.dia(), int(c.hora()))
	var asientos: Array = d.sala.asientos
	var u := {}
	var n := 0
	var reserv := []
	for a in aqui:
		if a.id != "" and n < 5:
			var base := 35 * (n % 2) + 5 * (n / 2) * 2 + 1
			var t: Array = asientos[base]
			var frente: Array = asientos[base + 5]
			reserv.append(t)
			reserv.append(frente)
			d.poner(a.id, d.sala.nodo.position + t[0], t[1], "SentadoHablar", str(a.cuerpo))
			u[a.id] = [d.uso(d.sala.nodo.position + frente[0], 1.8, "Comer con " + a.nombre), frente]
			n += 1
	var solo: Array = asientos[30]
	reserv.append(solo)
	c.llenar(aqui, asientos, 0.55, reserv)
	s.misiones.en_sala("comedor", aqui, u)
	u.solo = [d.uso(d.sala.nodo.position + solo[0], 1.8, "Comer sin compañía"), solo]
	u.sale = [d.uso(d.marca("sale"), 1.6, "Salir"), null]
	await d.ui.fundido(0.0, 0.7)
	d.libre(true)
	d.ui.nota("Annenberg, %s. %s" % [CampusVivo.reloj_txt(c.hora()), "%d de tu generación comen a esta hora." % aqui.size() if aqui.size() > 8 else "Casi vacío. Están limpiando las mesas."])
	if s.auto:
		d._usado.emit.call_deferred(u.solo[0])
	while true:
		var x = await d._usado
		var con := ""
		for q in u:
			if u[q] is Array and u[q][0] == x:
				con = q
		if con == "sale":
			break
		if con == "":
			s.misiones.uso_sala(x)
			continue
		d.libre(false)
		var t: Array = u[con][1]
		d.j.fijo = true
		d.j.global_position = d.sala.nodo.position + t[0]
		d.j.cuerpo.rotation.y = t[1]
		d.j.persona.tocar("Sentado", 0.2)
		if con != "solo":
			await s.charla(con)
			Social.hora_con(v, c.dia(), con, "comer", Cuerpo.rinde(v))
		else:
			var a: Dictionary = aqui.filter(func(z): return z.id == "").pick_random() if aqui.size() > 3 else {}
			if not a.is_empty():
				await s._aviso("Comes solo un rato", "Luego %s, de %s, pregunta si está ocupada la silla. No lo estaba." % [a.nombre, a.carrera])
				Datos.suma(v, "social.red", 0.4)
		await c.pasar(1, "comer", true)
		s.historia.hecho("comer")
		break
	d.usos.clear()
	if not c.activo or v.hoy.fin:
		return
	var p := d.m.punto("puerta_comedor", 0.1)
	await c.salir(c._libre(p + Vector3(-4, 0, 1)), d.m.punto("patio"))

# ------------------------------------------------------------------ partidos

static func partido(s: Semestre, p: Dictionary) -> void:
	var c := s.campus
	var d := s.d
	var v := s.v
	c.entrar()
	c.haciendo = "partido"
	await d.entrar(str(p.sala), c.hora(), "entra", ["e6ddd0", 0.85])
	var g: Node3D = load("res://demo/codigo/cancha_viva.gd").new()
	g.preparar(s, p)
	d.sala.nodo.add_child(g)
	d.son.ambientes({"multitud": -13.0})
	d.j.visible = false
	d.cine.current = true
	await d.ui.fundido(0.0, 0.8)
	await g.ver()
	d.j.visible = true
	await d.ui.fundido(1.0, 0.5)
	g.recoger()
	c.haciendo = "explorar"
	if v.hoy.fin:
		return
	var a := d.m.punto("entrada", 0.1)
	await c.salir(c._libre(a + Vector3(8, 0, 2)), d.m.punto("patio"))

# ------------------------------------------------------------------ citas

const FONDOS := {"cita_jiwoo_1": ["rio", 6.6], "cita_theo_3": ["cuarto", 22.0], "cita_camila_3": ["cuarto", 19.0], "cita_kai_1": ["cuarto", 21.0], "hito_kai": ["cuarto", 21.0], "cita_amina_2": ["comedor", 18.0], "cita_kai_3": ["comedor", 13.0], "cita_ravi_2": ["pista", 17.0], "cita_daniel_2": ["cuarto", 21.0], "hito_jiwoo": ["rio", 7.0]}

## La escena de una cita, en el lugar que le toca y con la persona enfrente
static func cita(s: Semestre, id: String, escena: String) -> void:
	var d := s.d
	var c := s.campus
	c.entrar()
	var f: Array = FONDOS.get(escena, ["", 19.4])
	var yo: Vector3
	var ella: Vector3
	if f[0] != "":
		await d.entrar(f[0], f[1], "entra", ["b9a894", 0.7])
		yo = d.marca("entra")
		ella = yo + Basis(Vector3.UP, d.sala.marcas.entra[1]) * Vector3(0.15, 0, -1.35)
	else:
		var b: Vector3 = [d.m.punto("escalinata_abajo") + Vector3(-7, 0, -9), CampusVivo.LUGAR.capilla + Vector3(-6, 0, 4), CampusVivo.LUGAR.patio + Vector3(8, 0, 6)][hash(escena) % 3]
		yo = c._libre(b)
		await d.afuera(yo, 0.0, f[1])
		ella = yo + Vector3(0.2, 0, -1.35)
		ella.y = maxf(d.m.altura(ella.x, ella.z), 0.06)
	d.poner(id, ella, d.mirar_hacia(ella, yo), "Quieto", CampusVivo._cuerpo(id))
	d.j.llevar(yo, d.mirar_hacia(yo, ella))
	d.con_quien = id
	await d.ui.fundido(0.0, 0.9)
	if s.auto:
		await s._foto(escena)
		await s._auto_escena(escena)
	else:
		await d.platica(escena, id)
	d.quitar(id)
