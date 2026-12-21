extends RefCounted
class_name Economia
## Dinero, cuota de trabajo, empleos con turnos, gastos, préstamos, becas y familia.
## Estado v.eco = {clase, dinero, deuda, emergencia:{monto, vence}, aportado:{otono, primavera},
##   empleos:{id:{faltas, horas, activo}}, becas:{id: estado}, pagado_semana}

static func cfg() -> Dictionary:
	return Datos.de("economia")

static func nueva(v: Dictionary, clase: String) -> void:
	var c: Dictionary = cfg().clases[clase]
	v.eco = {"clase": clase, "dinero": float(c.inicial), "deuda": 0.0, "emergencia": {}, "aportado": {"otono": 0.0, "primavera": 0.0}, "empleos": {}, "becas": {}, "por_cobrar": 0.0, "historial": []}

static func clase(v: Dictionary) -> String:
	return str(v.get("eco", {}).get("clase", "media"))

static func dinero(v: Dictionary) -> float:
	return Datos.n(v, "eco.dinero")

static func mover(v: Dictionary, d: int, monto: float, concepto: String) -> void:
	Datos.suma(v, "eco.dinero", monto)
	var h: Array = v.eco.get("historial", [])
	h.append([d, monto, concepto])
	if h.size() > 200:
		h = h.slice(h.size() - 200)
	v.eco.historial = h

static func cuota(v: Dictionary) -> float:
	return float(cfg().clases[clase(v)].cuota)

static func aportado(v: Dictionary, sem: String) -> float:
	return Datos.n(v, "eco.aportado." + sem)

static func puede_empleo(v: Dictionary, id: String) -> String:
	var e: Dictionary = cfg().empleos[id]
	for h in e.get("requiere", {}):
		if Datos.n(v, "hab." + h) < float(e.requiere[h]):
			return "Necesitas %s nivel %d." % [h, e.requiere[h]]
	if v.eco.empleos.has(id) and v.eco.empleos[id].get("despedido", false):
		return "Te despidieron de aquí este semestre."
	return ""

static func tomar_empleo(v: Dictionary, id: String) -> void:
	var e: Dictionary = cfg().empleos[id]
	v.eco.empleos[id] = {"faltas": 0, "horas": 0.0, "activo": true, "despedido": false}
	Agenda.agrega_fijo(v, {"id": "turno_" + id, "tipo": "turno", "ref": id, "nombre": e.nombre, "dias": e.dias, "ini": int(e.ini), "fin": int(e.fin)})
	if e.has("extra"):
		Agenda.agrega_fijo(v, {"id": "turno_" + id + "_2", "tipo": "turno", "ref": id, "nombre": e.nombre, "dias": e.extra.dias, "ini": int(e.extra.ini), "fin": int(e.extra.fin)})

static func dejar_empleo(v: Dictionary, id: String) -> void:
	if v.eco.empleos.has(id):
		v.eco.empleos[id].activo = false
	Agenda.quita_fijo(v, "turno_" + id)
	Agenda.quita_fijo(v, "turno_" + id + "_2")

## Una hora de turno. Si faltas, cuenta una falta (al tercer turno faltado, despido).
static func turno(v: Dictionary, d: int, id: String, presente: bool, rinde: float) -> Dictionary:
	var e: Dictionary = cfg().empleos[id]
	var st: Dictionary = v.eco.empleos[id]
	var r := {}
	if presente:
		st.horas += 1.0
		v.eco.por_cobrar = float(v.eco.por_cobrar) + float(e.pago)
		var sem := Calendario.semestre(d)
		if sem != "":
			Datos.suma(v, "eco.aportado." + sem, float(e.pago))
		Cuerpo.hora(v, float(e.costo), 0.6)
		if e.has("sube"):
			Datos.suma(v, "hab." + str(e.sube), 0.015 * rinde, 0.0, 10.0)
		r.estudio = float(e.get("estudio", 0.0))
		r.social = float(e.get("social", 0.0))
	else:
		var marca := "falta_%s_%d" % [id, d]
		if Datos.n(v, "marcas_falta." + marca) < 1:
			Datos.pon(v, "marcas_falta." + marca, 1)
			st.faltas = int(st.faltas) + 1
			r.falta = true
			if int(st.faltas) >= int(cfg().faltas_despido):
				st.despedido = true
				dejar_empleo(v, id)
				r.despido = true
	return r

static func fin_dia(v: Dictionary, d: int, rng: RandomNumberGenerator, salidas: float, cafes: int, bebidas: int) -> Array:
	var notas := []
	var g: Dictionary = cfg().gastos
	if salidas > 0:
		if dinero(v) > 0:
			mover(v, d, -minf(dinero(v), salidas * float(g.salida_hora)), "salidas")
		else:
			Cuerpo.cambia(v, "estres", 1.5)
	if cafes + bebidas > 0:
		mover(v, d, -(cafes * float(g.cafe) + bebidas * float(g.bebida)), "café")
	# viernes: pago de la semana y mesada
	if Calendario.dow(d) == 4:
		var p := float(v.eco.por_cobrar)
		if p > 0:
			mover(v, d, p, "sueldo")
			notas.append(["dinero", "Te pagaron $%d de tus turnos." % p])
			v.eco.por_cobrar = 0.0
		var mes := float(cfg().clases[clase(v)].mesada)
		if mes > 0:
			mover(v, d, mes, "tu familia")
	# primer día de cada mes: teléfono
	if Calendario.dow(d) == 0 and Calendario.semana(d) % 4 == 1:
		mover(v, d, -float(g.telefono_mes), "plan del teléfono")
	# préstamo de emergencia vencido
	var em: Dictionary = v.eco.get("emergencia", {})
	if not em.is_empty() and d == int(em.vence):
		if dinero(v) >= float(em.monto):
			mover(v, d, -float(em.monto), "pago del préstamo de emergencia")
			v.eco.emergencia = {}
			notas.append(["dinero", "Pagaste el préstamo de emergencia."])
		else:
			Datos.pon(v, "flag.bloqueo", 1)
			notas.append(["dinero", "No pudiste pagar el préstamo de emergencia: tu inscripción del próximo semestre queda bloqueada hasta que pagues."])
	if dinero(v) < 0:
		Cuerpo.cambia(v, "estres", 2.5)
	return notas

static func prestamo(v: Dictionary, d: int, tipo: String, monto: float) -> String:
	var p: Dictionary = cfg().prestamos[tipo]
	if tipo == "emergencia":
		if not v.eco.get("emergencia", {}).is_empty():
			return "Ya tienes un préstamo de emergencia."
		monto = minf(monto, float(p.maximo))
		v.eco.emergencia = {"monto": monto, "vence": d + 7 * int(p.semanas)}
		mover(v, d, monto, "préstamo de emergencia")
	else:
		var sem := Calendario.semestre(d)
		var falta := maxf(0.0, cuota(v) - aportado(v, sem))
		monto = minf(monto, falta)
		Datos.suma(v, "eco.deuda", monto)
		Datos.suma(v, "eco.aportado." + sem, monto)
	return ""

static func pagar_emergencia(v: Dictionary, d: int) -> bool:
	var em: Dictionary = v.eco.get("emergencia", {})
	if em.is_empty() or dinero(v) < float(em.monto):
		return false
	mover(v, d, -float(em.monto), "pago del préstamo de emergencia")
	v.eco.emergencia = {}
	Datos.pon(v, "flag.bloqueo", 0)
	return true

static func cumple_beca(v: Dictionary, b: Dictionary) -> bool:
	if b.has("gpa") and Datos.n(v, "academico.gpa") < float(b.gpa):
		return false
	for h in b.get("hab", {}):
		if Datos.n(v, "hab." + h) < float(b.hab[h]):
			return false
	if b.get("club", false) and Clubes.miembro_de(v).is_empty():
		return false
	return true

static func solicitar_beca(v: Dictionary, id: String) -> void:
	v.eco.becas[id] = "solicitada"

## Al cerrar cada semestre: becas (se ganan o se pierden) y la cuota de trabajo
static func fin_semestre(v: Dictionary, d: int, sem: String) -> Array:
	var notas := []
	for b in cfg().becas:
		var est: String = v.eco.becas.get(b.id, "")
		if est in ["solicitada", "ganada"]:
			if cumple_beca(v, b):
				if est == "solicitada":
					notas.append(["beca", "Ganaste la %s ($%d)." % [b.nombre.to_lower(), b.monto]])
				v.eco.becas[b.id] = "ganada"
				var otro := "primavera" if sem == "otono" else ""
				if otro != "":
					Datos.suma(v, "eco.aportado." + otro, float(b.monto))
			else:
				notas.append(["beca", ("Perdiste la %s: ya no cumples el requisito." if est == "ganada" else "No te dieron la %s.") % b.nombre.to_lower()])
				v.eco.becas[b.id] = "perdida" if est == "ganada" else ""
	var falta := cuota(v) - aportado(v, sem)
	if falta > 0:
		Datos.suma(v, "eco.deuda", falta)
		Datos.suma(v, "eco.aportado." + sem, falta)
		notas.append(["dinero", "No completaste tu cuota de trabajo: faltaron $%d y se cubrieron con préstamo." % falta])
	for id in v.eco.empleos:
		v.eco.empleos[id].faltas = 0
		v.eco.empleos[id].despedido = false
	return notas
