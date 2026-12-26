extends RefCounted
class_name ClubesVivos
## Los clubes jugados: a quien buscas, donde, que se juega y que cambia en la historia.
## Guiones en demo/datos/clubes.txt. Estado en v.clubes.vida[id] = {paso, dia, n:[notas], fallas}
## En el guion: jb = salio bien el juego; cl_<id> = como quedo la persona (si, no, casi...)

const QUIEN := {"crimson": ["petra", "g9", "f"], "lampoon": ["basil", "g5", "m"], "pbha": ["dede", "g16", "f"], "consultoria": ["marcus", "g4", "m"],
	"pudding": ["odette", "g10", "f"], "robotica": ["tomasz", "g1", "m"], "remo": ["pris", "g14", "f"], "orquesta": ["hana", "g12", "f"],
	"key": ["daniel", ""], "whrb": ["zara", ""], "iop": ["ravi", ""], "hcs": ["kai", ""], "finanzas": ["bram", "g13", "m"], "debate": ["amina", ""],
	"stahr": ["theo", ""], "latina": ["camila", ""], "signet": ["nour", ""]}
const NOMBRES := {"petra": "Petra", "basil": "Basil", "dede": "Dede", "marcus": "Marcus", "odette": "Odette", "tomasz": "Tomasz", "pris": "Pris", "hana": "Hana", "bram": "Bram"}
## [sala, luz] de cada visita. "" = donde estes, sin entrar a ningun lado
const DONDE := {"crimson": [["salon", "club_noche"]], "lampoon": [["fiesta", "club_escena"]], "pbha": [["centro", "club_tarde"], ["centro", "club_tarde"], ["centro", "club_noche"]],
	"consultoria": [["biblioteca", "club_tarde"], ["salon", "club_dia"], ["salon", "club_noche"], ["salon", "club_dia"]], "pudding": [["fiesta", "club_escena"]],
	"robotica": [["taller", "club_dia"], ["taller", "club_dia"], ["taller", "club_noche"], ["taller", "club_dia"]], "remo": [["ergometros", "club_dia"]],
	"orquesta": [["aula", "club_tarde"], ["aula", "club_tarde"], ["salon", "club_noche"], ["salon", "club_noche"]],
	"key": [["biblioteca", "club_dia"]], "whrb": [["cuarto", "club_noche"]], "iop": [["aula", "club_tarde"]], "hcs": [["salon", "club_noche"]], "finanzas": [["salon", "club_dia"]],
	"debate": [["aula", "club_tarde"]], "stahr": [["salon", "club_noche"]], "latina": [["centro", "club_tarde"]], "signet": [["biblioteca", "club_noche"]]}
const TITULO := {"crimson": ["Prueba: la línea que no se sostiene", "La última lectura", "Una nota sin firma", "Cuarenta y uno"],
	"lampoon": ["Prueba: dos chistes y una planta", "Material nuevo", "La broma al periódico", "Fila cuatro"],
	"pbha": ["El mapa de Dede", "Diez minutos de sobra", "Semáforo en verde", "Sin ella"],
	"consultoria": ["Prueba: ocho datos", "La cafetería del reloj parado", "Lo que dicen los números", "Dos hojas"],
	"pudding": ["Prueba: luz, telón, trueno", "Ensayo de jueves", "Acto dos", "Noche de estreno"],
	"robotica": ["Prueba: el robot obediente", "Piedras del río", "No es falla, es pausa", "Veinte niños en el piso"],
	"remo": ["Prueba: dos mil metros", "Seis de la mañana", "La mano de Pris", "El segundo bote"],
	"orquesta": ["Audición", "Catorce violines", "El cuarto del sótano", "Una ventana"],
	"key": ["Caminar de espaldas"], "whrb": ["De tres a cinco de la mañana"], "iop": ["Una sola pregunta"], "hcs": ["Una letra"], "finanzas": ["Comprar barato"],
	"debate": ["El otro lado"], "stahr": ["Piso diez"], "latina": ["Tres ollas"], "signet": ["Quitar palabras"]}
const CADA := 5       # dias entre una visita y la siguiente

static func alista() -> void:
	for k in NOMBRES:
		Interfaz.APODOS[k] = NOMBRES[k]
	if not Guion.escenas.has("crimson_0"):
		Guion.cargar(["clubes"])

static func juego(s: Semestre, id: String, n: int, ay: bool) -> float:
	match id:
		"crimson": return await JuegosClub.verifica(s, n, ay)
		"lampoon": return await JuegosClub.remate(s, n, ay)
		"pbha": return await JuegosClub.ruta(s, n, ay)
		"consultoria": return await JuegosClub.criba(s, n, ay)
		"pudding": return await JuegosClub.tramoya(s, n, ay)
		"robotica": return await JuegosClub.rover(s, n, ay)
		"remo": return await JuegosClub.ergo(s, n, ay)
		"orquesta": return await JuegosClub.batuta(s, n, ay)
		"key": return await JuegosClub.orden(s, n, ay)
		"whrb": return await JuegosClub.cabina(s, n, ay)
		"iop": return await JuegosClub.pregunta(s, n, ay)
		"hcs": return await JuegosClub.depurar(s, n, ay)
		"finanzas": return await JuegosClub.mercado(s, n, ay)
		"debate": return await JuegosClub.refutar(s, n, ay)
		"stahr": return await JuegosClub.telescopio(s, n, ay)
		"latina": return await JuegosClub.cocina(s, n, ay)
		"signet": return await JuegosClub.podar(s, n, ay)
	return 0.0

static func est(v: Dictionary, id: String) -> Dictionary:
	if not v.clubes.has("vida"):
		v.clubes.vida = {}
	return v.clubes.vida.get(id, {"paso": 0, "dia": -99, "n": []})

static func largo(id: String) -> int:
	return TITULO[id].size()

static func acabo(v: Dictionary, id: String) -> bool:
	return int(est(v, id).paso) >= largo(id)

## Los clubes que ya empezaste y siguen
static func empezados(v: Dictionary) -> Array:
	return TITULO.keys().filter(func(x): return largo(x) > 1 and int(est(v, x).paso) > 0 and not acabo(v, x))

## "" si se puede ir ahora; si no, por que no
static func no_puede(s: Semestre, id: String) -> String:
	var v: Dictionary = s.v
	var e := est(v, id)
	if acabo(v, id):
		return "Terminado"
	if int(v.dia) < 14:
		return "Abren después de la feria"
	if not s.campus.activo or s.d.j.dentro:
		return "Sal al campus para ir"
	if int(v.dia) - int(e.dia) < CADA:
		return "Te esperan en %d días" % (CADA - int(v.dia) + int(e.dia))
	if int(e.paso) == 0 and largo(id) > 1 and empezados(v).size() >= 3:
		return "Ya vas en tres. No te caben más"
	if s.campus.hora() > 20.5:
		return "Hoy ya es tarde"
	if Cuerpo.get_(v, "energia") < 12.0:
		return "Estás sin energía"
	if ocupa_historia(s):
		return "Primero termina lo dorado de hoy"
	return ""

static func con_quien(id: String) -> String:
	return str(Interfaz.APODOS.get(QUIEN[id][0], Interfaz.NOMBRES.get(QUIEN[id][0], QUIEN[id][0].capitalize()))).split(" ")[0]

static func no_puede_calle(s: Semestre) -> String:
	if int(s.v.dia) < 14 or not s.campus.activo or s.d.j.dentro or ocupa_historia(s) or s.campus.hora() > 21.0:
		return "no"
	return ""

## En los dias de la historia, lo obligatorio va antes
static func ocupa_historia(s: Semestre) -> bool:
	return s.historia != null and s.historia.pendiente() and not s.auto

static func vive(s: Semestre, id: String) -> void:
	alista()
	var v: Dictionary = s.v
	var h: Historia = s.historia
	var e := est(v, id).duplicate(true)
	var n := int(e.paso)
	var q: Array = QUIEN[id]
	s.campus._pausa += 1
	h._corriendo = true
	var l: Array = DONDE[id]
	var en: Array = l[mini(n, l.size() - 1)]
	var antes: Vector3 = s.d.j.global_position
	await h._dentro(en[0], en[1], [])
	s.ui.objetivo("")
	_planta(s, q)
	Noches.gentio(s, en[0], false, 6 if en[0] == "fiesta" else 9)
	await s.ui.fundido(0.0, 0.7)
	if not s.auto:
		s.ui.titular(Clubes.club(id).nombre, TITULO[id][n], 2.2)
	await h._guion("%s_%d" % [id, n])
	h._fin_platica()
	await s._foto("club_%s_%d" % [id, n])
	var r: float = await JuegosAno.intenta(s, func(ay): return await juego(s, id, n, ay))
	Partida.v.jb = int(r >= 0.6)
	await h._guion("%s_%df" % [id, n])
	h._fin_platica()
	e.paso = n + 1
	e.dia = int(v.dia)
	e.n.append(snappedf(r, 0.01))
	v.clubes.vida[id] = e
	Datos.suma(v, "hab." + str(Clubes.club(id).get("habilidad", "social")), 0.15 + 0.2 * r, 0.0, 10.0)
	Social.cambia(v, int(v.dia), q[0], 4.0 + 4.0 * r)
	Cuerpo.cambia(v, "energia", -10.0)
	# se entra con la prueba (o despues de dos visitas, si es por comp); lo ultimo es el ascenso
	var c := Clubes.club(id)
	var entra := 0 if c.get("entrada", "abierta") != "comp" or largo(id) == 1 else 2
	if n == entra and id != "signet" and not Clubes.es_miembro(v, id):
		Clubes.hacer_miembro(v, int(v.dia), id)
		if not s.auto:
			await s._aviso(c.nombre, ("Pasaste el comp. " if c.entrada == "comp" else "Ya eres de aquí. ") + str(c.dato))
	if n == largo(id) - 1 and largo(id) > 1:
		await s.ui.fundido(1.0, 0.7)
		await s.get_tree().create_timer(0.1 if s.auto else 0.8).timeout
		await s.ui.fundido(0.0, 0.7)
		await h._guion("%s_4" % id)
		h._fin_platica()
		v.clubes.puestos[id] = "ascenso"
		Datos.suma(v, "social.red", 4.0)
		Datos.suma(v, "social.rep", 2.0)
	Registro.nota(v, int(v.dia), "club", "%s: %s." % [c.nombre, TITULO[id][n]])
	await h._fuera("patio", clampi(int(22.9 - s.campus.hora()), 0, 2))
	s.d.j.llevar(antes, s.d.j.cuerpo.rotation.y)
	h._corriendo = false
	s.campus._pausa -= 1
	h.poner()
	s.d.libre(true)
	Partida.guardar()

## La persona se pone enfrente de ti, a dos pasos, mires a donde mires al entrar
static func _planta(s: Semestre, q: Array) -> Persona:
	var j = s.d.j
	var f: Vector3 = -j.cuerpo.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var p: Vector3 = j.global_position + f * 1.9
	var x: Persona = s.d.poner(q[0], p, s.d.mirar_hacia(p, j.global_position), "Quieto", q[1] if q[1] != "" else s.historia._cuerpo(q[0]))
	x.mirar_a = j
	return x

## Quienes de los clubes ayudan la noche de la revision (capitulo 7)
static func ayudan(v: Dictionary) -> Array:
	var r := []
	for id in ["pbha", "robotica", "pudding", "consultoria", "remo", "crimson", "lampoon", "orquesta"]:
		if acabo(v, id) and str(Partida.v.get("cl_" + id, "")) not in ["no", ""]:
			r.append(QUIEN[id][0])
	return r.slice(0, 3)

## Prueba automatica: todos los clubes completos. CLUB=id para uno solo
static func piloto(s: Semestre) -> void:
	var l := TITULO.keys()
	if OS.get_environment("CLUB") != "todos":
		l = Array(OS.get_environment("CLUB").split(","))
	for id in l:
		while not acabo(s.v, id):
			print("CLUB ", id, " ", est(s.v, id).paso)
			s.v.erase("hoy")      # cada visita, a las nueve de la manana de un dia limpio
			s.campus.amanecer()
			await vive(s, id)
			if OS.has_environment("PASOS"):
				break
		print("CLUB ", id, " listo ", est(s.v, id).n, " cl ", Partida.v.get("cl_" + id, ""), " miembro ", Clubes.es_miembro(s.v, id))
	if OS.get_environment("CLUB") == "todos" or OS.has_environment("CALLE"):
		await CalleClubes.vive(s)
	print("CLUBES FIN ayudan ", ayudan(s.v))
