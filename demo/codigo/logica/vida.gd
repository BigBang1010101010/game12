extends RefCounted
class_name Vida
## La vida de fondo del campus. No es decorado: son 260 estudiantes con cursos, equipo, club y
## costumbres. Donde esta cada uno es una funcion pura de (partida, dia, hora), asi que el mundo
## "corre siempre" sin costo: se calcula solo lo que alguien pregunta, y siempre da lo mismo.
## Lo que si cambia con el tiempo (parejas, animos, noticias) vive en v.vida.

const N := 260
const DIAS_SEM := 7
static var _al: Array = []
static var _clave := ""
static var _ocup := {}
static var _ocup_clave := ""

const M := ["Eli", "Marcus", "Kenji", "Arjun", "Mateo", "Noah", "Tunde", "Luis", "Ben", "Omar", "Henry", "Diego", "Sam", "Ivan", "Caleb", "Jin", "Rohan", "Lucas", "Emeka", "Felix", "Owen", "Tariq", "Hugo", "Andre", "Min-jun", "Leo", "Gabriel", "Nikhil", "Aaron", "Paulo", "Kofi", "Julian", "Santiago", "Wei", "Ethan", "Yusuf", "Miles", "Rafael", "Dmitri", "Cole"]
const F := ["Maya", "Aisha", "Hana", "Sofía", "Chloe", "Priya", "Nia", "Elena", "Grace", "Leila", "Yuna", "Isabel", "Tess", "Fatima", "Olivia", "Mei", "Ananya", "Julia", "Adaora", "Clara", "Ruth", "Samira", "Valeria", "Naomi", "Soo-ah", "Ivy", "Marta", "Divya", "Erin", "Bianca", "Abena", "Lena", "Renata", "Xin", "Hannah", "Zeynep", "Margot", "Paloma", "Daria", "Joy"]
const AP := ["Okafor", "Chen", "Patel", "García", "Kim", "Rossi", "Nguyen", "Cohen", "Silva", "Khan", "Murphy", "Park", "Ibrahim", "Weber", "Morales", "Singh", "Adeyemi", "Larsen", "Tanaka", "Reyes", "Novak", "Haddad", "Brooks", "Costa", "Ortiz", "Levy", "Mensah", "Dubois", "Rao", "Walsh"]
## carrera -> [area fuerte, cursos preferidos otono, primavera]
const CARRERAS := {
	"Computación": ["ciencias", ["cs50", "math21a", "physics15a"], ["stat110", "cs32", "math21b"]],
	"Física": ["ciencias", ["physics15a", "math21a", "cs50"], ["physics15b", "math21b"]],
	"Matemáticas": ["ciencias", ["math21a", "cs50"], ["math21b", "stat110"]],
	"Biología": ["ciencias", ["ls1a", "math21a"], ["ls1b", "stat110"]],
	"Economía": ["ciencias", ["ec10a", "math21a", "gov20"], ["ec10b", "stat110"]],
	"Gobierno": ["humanidades", ["gov20", "ec10a", "etica"], ["ec10b", "filosofia", "historia"]],
	"Historia": ["humanidades", ["gov20", "etica", "aleman"], ["historia", "filosofia", "aleman"]],
	"Filosofía": ["humanidades", ["etica", "gov20"], ["filosofia", "etica"]],
	"Inglés": ["lenguaje", ["etica", "aleman"], ["historia", "aleman", "filosofia"]],
	"Ingeniería": ["ciencias", ["physics15a", "math21a", "cs50"], ["physics15b", "math21b", "cs32"]]}
const DORMS := ["Weld", "Grays", "Matthews", "Holworthy", "Hollis", "Stoughton", "Thayer", "Canaday", "Straus", "Wigglesworth", "Greenough", "Hurlbut", "Pennypacker", "Apley Court"]
const DEPORTES := ["fútbol americano", "básquetbol", "hockey", "futbol", "remo", "natación", "atletismo", "lacrosse", "béisbol", "escuadra de esgrima"]
const CLUBES := ["The Crimson", "debate", "coro a cappella", "teatro", "robótica", "voluntariado", "orquesta", "comedia", "consultoría", "ajedrez", "fotografía", "danza"]
const FAMOSOS := {"theo": ["Ingeniería", "remo", "robótica"], "jiwoo": ["Biología", "natación", "orquesta"], "kai": ["Computación", "", "fotografía"], "camila": ["Gobierno", "", "The Crimson"], "lucia": ["Historia", "", "orquesta"], "zara": ["Inglés", "", "teatro"], "ravi": ["Gobierno", "atletismo", "debate"], "amina": ["Biología", "", "voluntariado"], "daniel": ["Economía", "", "coro a cappella"]}

## Azar que no depende del orden: el mismo (a, b, c) da siempre el mismo numero 0..1
static func azar(a: int, b := 0, c := 0) -> float:
	var x: int = (a * 374761393 + b * 668265263 + c * 2147483647 + 1274126177) & 0x7fffffff
	x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff
	x = ((x ^ (x >> 16)) * 668265263) & 0x7fffffff
	return float((x ^ (x >> 15)) & 0xffffff) / 16777215.0

static func semilla(v: Dictionary) -> int:
	return int(v.get("semilla", 2026))

static func estado(v: Dictionary) -> Dictionary:
	if not v.has("vida"):
		v.vida = {"parejas": {}, "animo": {}, "noticias": [], "hechos": {}, "conocidos": {}}
	return v.vida

static func _normal(s: int, i: int, k: int) -> float:
	return (azar(s, i, k) + azar(s, i, k + 101) + azar(s, i, k + 202) + azar(s, i, k + 303)) / 4.0

static func alumnos(v: Dictionary) -> Array:
	var s := semilla(v)
	var clave := "%d%s" % [s, str(v.get("social", {}).get("grupo", ""))]
	if _clave == clave:
		return _al
	_clave = clave
	_al = []
	_ocup_clave = ""
	var ids := FAMOSOS.keys()
	for i in N:
		var a := {"i": i, "id": "", "hist": {}}
		if i < ids.size():
			var p := Social.p(ids[i])
			a.id = ids[i]
			a.nombre = p.nombre
			a.g = p.genero
			a.carrera = FAMOSOS[ids[i]][0]
			a.deporte = FAMOSOS[ids[i]][1]
			a.club = FAMOSOS[ids[i]][2]
			a.empeno = clampf(0.25 + 0.6 * float(p.ambicion), 0.0, 1.0)
			a.sale = float(p.extroversion)
			a.talento = 0.5 + 0.35 * _normal(s, i, 5)
			a.cuerpo = p.cuerpo
		else:
			a.g = "m" if azar(s, i, 1) < 0.5 else "f"
			var l: Array = M if a.g == "m" else F
			a.nombre = "%s %s" % [l[int(azar(s, i, 2) * l.size()) % l.size()], AP[int(azar(s, i, 3) * AP.size()) % AP.size()]]
			var cs := CARRERAS.keys()
			a.carrera = cs[int(azar(s, i, 4) * cs.size()) % cs.size()]
			a.talento = clampf(0.5 + (_normal(s, i, 5) - 0.5) * 1.9, 0.0, 1.0)
			a.empeno = clampf(0.55 + (_normal(s, i, 6) - 0.5) * 2.0, 0.0, 1.0)
			a.sale = azar(s, i, 7)
			a.deporte = DEPORTES[int(azar(s, i, 8) * DEPORTES.size()) % DEPORTES.size()] if azar(s, i, 9) < 0.28 else ""
			a.club = CLUBES[int(azar(s, i, 10) * CLUBES.size()) % CLUBES.size()] if azar(s, i, 11) < 0.62 else ""
			var gs := range(1, 17).filter(func(k): return (k in [1, 2, 3, 4, 5, 11, 13, 15]) == (a.g == "m"))
			a.cuerpo = "g%d" % gs[int(azar(s, i, 12) * gs.size()) % gs.size()]
		a.dorm = DORMS[int(azar(s, i, 13) * DORMS.size()) % DORMS.size()]
		a.despierta = 7 + int(azar(s, i, 14) * 3.0)
		a.duerme = 23 + int(azar(s, i, 15) * 4.0)
		a.cursos = {"otono": _cursos(s, i, a.carrera, "otono"), "primavera": _cursos(s, i, a.carrera, "primavera")}
		_al.append(a)
	return _al

static func _cursos(s: int, i: int, carrera: String, sem: String) -> Array:
	var lista := []
	var cand: Array = CARRERAS[carrera][1 if sem == "otono" else 2].duplicate()
	# la mitad toma Expos en otono y la otra en primavera, como en la realidad
	if (azar(s, i, 20) < 0.5) == (sem == "otono"):
		cand.push_front("expos20")
	var resto := Academico.ofertas(sem).filter(func(x): return x != "expos20" and not x in cand)
	var k := 0
	while not resto.is_empty():
		cand.append(resto.pop_at(int(azar(s, i, 30 + k + (0 if sem == "otono" else 50)) * resto.size()) % resto.size()))
		k += 1
	for x in cand:
		if lista.size() >= 4:
			break
		if x in lista or not x in Academico.ofertas(sem) or lista.any(func(y): return Academico.choca(x, y)):
			continue
		lista.append(x)
	return lista

static func por_id(v: Dictionary, id: String) -> Dictionary:
	for a in alumnos(v):
		if a.id == id:
			return a
	return {}

# ------------------------------------------------------------------ donde esta cada quien

## Lugares: cuarto, comedor, biblioteca, aula:<curso>, ciencias, patio, plaza, gimnasio, entreno:<dep>,
## club:<nombre>, partido:<id>, fiesta, capilla, casa (vacaciones)
static func donde(v: Dictionary, a: Dictionary, d: int, h: int) -> Dictionary:
	var s := semilla(v)
	var i: int = a.i
	var tipo := Calendario.tipo(d)
	if tipo in ["invierno", "receso", "fin"]:
		return {"lugar": "casa", "hace": "está en su casa"} if azar(s, i, 60) < 0.85 or tipo == "fin" else {"lugar": "cuarto", "hace": "se quedó en el campus"}
	var fin := Calendario.fin_de_semana(d)
	var desp: int = a.despierta + (2 if fin else 0)
	var x := azar(s + i, d * 31 + h / 2, 7)
	# entrenar de madrugada (remo) o en la tarde
	if a.deporte != "" and not fin and tipo == "clases":
		var hr := [6, 8] if a.deporte in ["remo", "natación"] else [16, 18]
		if h >= hr[0] and h < hr[1] and azar(s, i, d) < 0.93:
			return {"lugar": "entreno:" + a.deporte, "hace": "entrena con el equipo de " + a.deporte}
	if h < desp or h >= a.duerme or h < a.duerme - 24:
		return {"lugar": "cuarto", "hace": "duerme"}
	if Calendario.hay_clases(d):
		for c in a.cursos.get(Calendario.semestre(d), []):
			var k: Dictionary = Academico.cat().cursos[c]
			if h >= int(k.ini) and h < int(k.fin) and float(Calendario.dow(d)) in (k.dias as Array).map(func(q): return float(q)):
				if azar(s + i, d, int(k.ini)) < 0.72 + 0.27 * a.empeno:
					return {"lugar": "aula:" + c, "hace": "está en clase de " + str(k.nombre).split(":")[0]}
				return {"lugar": "cuarto", "hace": "faltó a clase"}
	for p in Partidos.del_dia(v, d):
		if h >= int(p.h) and h < int(p.h) + int(ceil(p.dura)):
			if a.deporte == p.dep:
				return {"lugar": "partido:" + p.id, "hace": "juega %s contra %s" % [p.dep, p.rival]}
			if azar(s + i, d, 900 + int(p.h)) < p.jala * (0.5 + a.sale):
				return {"lugar": "partido:" + p.id, "hace": "está en el partido contra " + p.rival}
	if h == 8 or h == 9 and x < 0.3:
		return {"lugar": "comedor", "hace": "desayuna en Annenberg"}
	if h in [12, 13] and azar(s + i, d, 13) < 0.55 + 0.35 * float(h == 12):
		return {"lugar": "comedor", "hace": "come en Annenberg"}
	if h in [18, 19] and azar(s + i, d, 19) < 0.62:
		return {"lugar": "comedor", "hace": "cena en Annenberg"}
	if a.club != "" and h >= 19 and h < 21 and int(azar(s, i, 61) * 5.0) == Calendario.dow(d):
		return {"lugar": "club:" + a.club, "hace": "tiene reunión de " + a.club}
	if h >= 21 and Calendario.dow(d) in [4, 5] and azar(s + i, d, 22) < a.sale * 0.75:
		return {"lugar": "fiesta", "hace": "salió con sus amigos"}
	var finales := tipo in ["lectura", "finales"]
	var est: float = 0.22 + 0.42 * a.empeno + (0.3 if finales else 0.0) - (0.14 if fin else 0.0)
	if x < est:
		return {"lugar": "biblioteca", "hace": "estudia en Widener"} if azar(s + i, d, h / 3) < 0.6 else {"lugar": "cuarto", "hace": "estudia en su cuarto"}
	var y := (x - est) / maxf(0.01, 1.0 - est)
	if h < 20:
		if y < 0.30: return {"lugar": "patio", "hace": "anda en el Yard"}
		if y < 0.52: return {"lugar": "plaza", "hace": "está en Harvard Square"}
		if y < 0.64: return {"lugar": "ciencias", "hace": "está en el Science Center"}
		if y < 0.76: return {"lugar": "gimnasio", "hace": "está en el gimnasio"}
	elif y < 0.25:
		return {"lugar": "plaza", "hace": "cena fuera, en Harvard Square"}
	return {"lugar": "cuarto", "hace": ["platica en el pasillo de su dormitorio", "ve una serie", "lava su ropa", "habla con su familia"][int(y * 40.0) % 4]}

## {lugar: [alumnos]} a esa hora (se calcula una vez por hora)
static func mapa(v: Dictionary, d: int, h: int) -> Dictionary:
	var clave := "%s_%d_%d" % [_clave, d, h]
	if _ocup_clave != clave or _al.is_empty():
		var l := alumnos(v)
		_ocup = {}
		for a in l:
			var q: String = donde(v, a, d, h).lugar
			if not _ocup.has(q):
				_ocup[q] = []
			_ocup[q].append(a)
		_ocup_clave = "%s_%d_%d" % [_clave, d, h]
	return _ocup

static func en(v: Dictionary, lugar: String, d: int, h: int) -> Array:
	return mapa(v, d, h).get(lugar, [])

## Quienes toman un curso contigo este semestre
static func inscritos(v: Dictionary, curso: String, sem: String) -> Array:
	return alumnos(v).filter(func(a): return curso in a.cursos[sem])

# ------------------------------------------------------------------ lo que les pasa

static func noticia(v: Dictionary, d: int, texto: String, quien := "") -> void:
	var l: Array = estado(v).noticias
	l.push_front([d, texto, quien])
	estado(v).noticias = l.slice(0, 40)

const ANIMOS := {"bien": "anda de buenas", "triste": "anda decaído", "presion": "está bajo mucha presión", "enamorado": "anda en las nubes", "molesto": "está molesto"}

## Una vez al dia: la vida de los demas sigue, estes tu o no.
static func fin_dia(v: Dictionary, d: int, rng: RandomNumberGenerator) -> Array:
	var dec := []
	var e := estado(v)
	if not Calendario.tipo(d) in ["clases", "lectura", "finales"]:
		return dec
	# los animos se pasan
	for id in e.animo.keys():
		if d >= int(e.animo[id][1]):
			e.animo.erase(id)
	var libres: Array = Social.cfg().personas.keys().filter(func(q): return not e.parejas.has(q) and not Social.g(v, q).get("estado", "") in ["interes", "saliendo", "pareja"])
	# dos conocidos tuyos empiezan a salir (o terminan) sin pedirte permiso
	if d > 20 and rng.randf() < 0.022 and libres.size() >= 2:
		var a: String = libres[rng.randi() % libres.size()]
		var cand: Array = libres.filter(func(q): return q != a and _se_gustan(a, q))
		if not cand.is_empty():
			var b: String = cand[rng.randi() % cand.size()]
			e.parejas[a] = b
			e.parejas[b] = a
			e.animo[a] = ["enamorado", d + 14]
			e.animo[b] = ["enamorado", d + 14]
			noticia(v, d, "%s y %s están saliendo. Los vieron de la mano en la escalinata de Widener." % [Social.p(a).nombre, Social.p(b).nombre], a)
			if float(Social.g(v, a).rel) > 30:
				Registro.mensaje(v, d, Social.p(a).nombre, "Te quería contar yo antes de que te enteres por ahí: estoy saliendo con %s. No te rías." % Social.p(b).nombre)
	for a in e.parejas.keys():
		if e.parejas.has(a) and rng.randf() < 0.004:
			var b: String = e.parejas[a]
			e.parejas.erase(a)
			e.parejas.erase(b)
			e.animo[a] = ["triste", d + 10]
			e.animo[b] = ["triste", d + 10]
			noticia(v, d, "%s y %s terminaron." % [Social.p(a).nombre, Social.p(b).nombre], a)
			dec.append(Eventos.decision("consuelo_%s_%d" % [a, d], "%s no salió de su cuarto" % Social.p(a).nombre, "Terminó con %s. Lleva dos días sin bajar a Annenberg." % Social.p(b).nombre, [
				["Llevarle de cenar y quedarte a platicar", {"rel." + a: 9, "energia": -8, "log": "Acompañaste a %s después de su ruptura." % Social.p(a).nombre}],
				["Mandarle un mensaje", {"rel." + a: 2}],
				["Darle espacio", {}]], 0))
			break
	# a alguien cercano le pasa algo, bueno o malo
	if rng.randf() < 0.085:
		var ps: Array = Social.cfg().personas.keys().filter(func(q): return float(Social.g(v, q).rel) >= 14 and not e.animo.has(q))
		if not ps.is_empty():
			var id: String = ps[rng.randi() % ps.size()]
			var hechos: Array = Datos.de("vida").hechos.filter(func(x): return not e.hechos.has(id + x.id) and (x.get("de", []).is_empty() or id in x.de) and Calendario.semana(d) >= int(x.get("desde", 1)))
			if not hechos.is_empty():
				var x: Dictionary = hechos[rng.randi() % hechos.size()]
				e.hechos[id + x.id] = d
				var nom: String = Social.p(id).nombre
				var f: bool = Social.p(id).genero == "f"
				var t := func(z: String) -> String: return _genero(z.replace("{n}", nom), f)
				e.animo[id] = [x.animo, d + 6]
				noticia(v, d, t.call(x.noticia), id)
				var ops := []
				for o in x.opciones:
					var ef: Dictionary = {}
					for k in o[1]:
						ef["%s%s" % [k, id] if str(k).ends_with(".") else k] = o[1][k]
					ops.append([t.call(o[0]), ef])
				dec.append(Eventos.decision("vida_%s_%d" % [x.id, d], t.call(x.titulo), t.call(x.texto), ops, 0))
	return dec

## "cansad<o|a>" segun el genero
static func _genero(z: String, f: bool) -> String:
	while "<" in z:
		var i := z.find("<")
		var j := z.find(">", i)
		if j < 0:
			break
		var p := z.substr(i + 1, j - i - 1).split("|")
		z = z.substr(0, i) + (p[1] if f and p.size() > 1 else p[0]) + z.substr(j + 1)
	return z

static func _se_gustan(a: String, b: String) -> bool:
	var p := Social.p(a)
	var q := Social.p(b)
	return p.romance in ["ambos", q.genero] and q.romance in ["ambos", p.genero]

static func animo(v: Dictionary, id: String) -> String:
	var x = estado(v).animo.get(id)
	return ANIMOS.get(x[0], "") if x is Array else ""

## Una frase de lo que hace alguien ahora mismo, para el telefono y la pantalla de gente
static func ahora(v: Dictionary, id: String, d: int, h: int) -> String:
	var a := por_id(v, id)
	return "" if a.is_empty() else str(donde(v, a, d, h).hace)
