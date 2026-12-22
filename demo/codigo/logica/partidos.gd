extends RefCounted
class_name Partidos
## Los partidos de Harvard durante el ano. Cada uno se juega solo, minuto a minuto: el marcador a
## cualquier hora es una funcion de la semilla, asi que si llegas tarde ya va empezado y si no vas,
## igual hubo resultado. Los rivales son de la Ivy League; fechas y marcadores son del juego.

const IVY := ["Yale", "Princeton", "Penn", "Columbia", "Cornell", "Brown", "Dartmouth"]
## dep: [semanas, dia (0 lun), hora, duracion h, lugar, sala 3D, cuanta gente jala, periodos]
const TEMPORADA := {
	"fútbol americano": {"sem": [3, 5, 6, 8, 9, 11], "dow": 5, "h": 13, "dura": 3.0, "lugar": "Harvard Stadium", "sala": "estadio", "jala": 0.42, "per": 4, "per_n": "cuarto"},
	"futbol": {"sem": [2, 4, 7, 10], "dow": 5, "h": 18, "dura": 2.0, "lugar": "Jordan Field", "sala": "estadio", "jala": 0.16, "per": 2, "per_n": "tiempo"},
	"básquetbol": {"sem": [11, 12, 20, 21, 23, 24, 25], "dow": 4, "h": 19, "dura": 2.0, "lugar": "Lavietes Pavilion", "sala": "cancha", "jala": 0.3, "per": 2, "per_n": "tiempo"},
	"hockey": {"sem": [10, 12, 20, 22, 24], "dow": 5, "h": 19, "dura": 2.0, "lugar": "Bright-Landry Hockey Center", "sala": "", "jala": 0.3, "per": 3, "per_n": "periodo"},
	"lacrosse": {"sem": [25, 28, 30], "dow": 5, "h": 13, "dura": 2.0, "lugar": "Cumnock Field", "sala": "estadio", "jala": 0.14, "per": 4, "per_n": "cuarto"},
	"béisbol": {"sem": [28, 29, 31, 32], "dow": 6, "h": 13, "dura": 3.0, "lugar": "O'Donnell Field", "sala": "", "jala": 0.12, "per": 9, "per_n": "entrada"}}
## Entre dormitorios: cascarita en el Yard, jueves en la tarde
const CASCARITAS := ["frisbee", "futbol en el pasto", "captura la bandera", "voleibol"]

static func del_dia(v: Dictionary, d: int) -> Array:
	var r := []
	var sem := Calendario.semana(d)
	var dow := Calendario.dow(d)
	var s := Vida.semilla(v)
	var n := 0
	for dep in TEMPORADA:
		n += 1
		var t: Dictionary = TEMPORADA[dep]
		var k: int = t.sem.find(sem)
		if k < 0 or int(t.dow) != dow:
			continue
		var rival: String = IVY[int(Vida.azar(s, n, 5) * 7.0 + k * 3) % 7]
		if dep == "fútbol americano" and sem == 11:
			rival = "Yale"
		elif rival == "Yale" and dep == "fútbol americano":
			rival = "Princeton"
		r.append({"id": "%d_%d" % [d, n], "dep": dep, "rival": rival, "h": t.h, "dura": t.dura, "lugar": t.lugar, "sala": t.sala, "jala": t.jala * (1.9 if rival == "Yale" else 1.0), "per": t.per, "per_n": t.per_n, "d": d, "titulo": "The Game: Harvard contra Yale" if rival == "Yale" and dep == "fútbol americano" else "Harvard contra %s, %s" % [rival, dep]})
	if dow == 3 and Calendario.tipo(d) == "clases" and not Calendario.frio(d):
		var a := int(Vida.azar(s, d, 71) * Vida.DORMS.size()) % Vida.DORMS.size()
		var b := (a + 1 + int(Vida.azar(s, d, 72) * (Vida.DORMS.size() - 1))) % Vida.DORMS.size()
		var q: String = CASCARITAS[int(Vida.azar(s, d, 73) * 4.0) % 4]
		r.append({"id": "%d_c" % d, "dep": q, "rival": Vida.DORMS[b], "local": Vida.DORMS[a], "h": 17, "dura": 1.0, "lugar": "el Yard", "sala": "", "jala": 0.05, "per": 1, "per_n": "tiempo", "d": d, "titulo": "%s contra %s, %s en el Yard" % [Vida.DORMS[a], Vida.DORMS[b], q]})
	return r

## Las anotaciones de todo el partido: [minuto 0..60 de juego, 0 local | 1 visita, puntos, como]
static func jugadas(v: Dictionary, p: Dictionary) -> Array:
	var s := Vida.semilla(v) + int(p.d) * 97 + str(p.dep).length() * 13
	var r := []
	var fuerza := 0.44 + 0.16 * Vida.azar(s, 1)
	var m := 0.0
	var k := 0
	var paso: float = {"fútbol americano": 7.0, "futbol": 21.0, "básquetbol": 0.82, "hockey": 11.0, "lacrosse": 3.2, "béisbol": 8.0}.get(p.dep, 6.0)
	while true:
		k += 1
		m += paso * (0.35 + 1.3 * Vida.azar(s, k, 2))
		if m >= 59.8:
			break
		var eq := 0 if Vida.azar(s, k, 3) < fuerza else 1
		var x := Vida.azar(s, k, 4)
		var pts := 1
		var como := "gol"
		match p.dep:
			"fútbol americano":
				pts = 7 if x < 0.58 else (3 if x < 0.9 else 6)
				como = {7: "touchdown y punto extra", 3: "gol de campo", 6: "touchdown, falló el punto extra"}[pts]
			"básquetbol":
				pts = 2 if x < 0.55 else (3 if x < 0.83 else 1)
				como = {2: "canasta", 3: "triple", 1: "tiro libre"}[pts]
			"béisbol":
				pts = 1 if x < 0.75 else 2
				como = "carrera" if pts == 1 else "cuadrangular de dos carreras"
			"frisbee", "voleibol", "captura la bandera":
				como = "punto"
		r.append([m, eq, pts, como])
	return r

## Marcador en el minuto de juego t (0..60)
static func marcador(v: Dictionary, p: Dictionary, t := 60.0) -> Array:
	var a := [0, 0]
	for j in jugadas(v, p):
		if j[0] <= t:
			a[j[1]] += j[2]
	if t >= 60.0 and a[0] == a[1] and not p.dep in ["futbol", "hockey", "futbol en el pasto"]:
		a[0 if Vida.azar(Vida.semilla(v), int(p.d), 77) < 0.55 else 1] += 3 if p.dep in ["fútbol americano", "básquetbol"] else 1
	return a

static func minuto(p: Dictionary, hora: float) -> float:
	return clampf((hora - float(p.h)) / float(p.dura) * 60.0, 0.0, 60.0)

static func estado(p: Dictionary, hora: float) -> String:
	var t := minuto(p, hora)
	if hora < float(p.h):
		return "a las %d:00" % p.h
	if t >= 60.0:
		return "final"
	return "%s %d" % [p.per_n, int(t / 60.0 * p.per) + 1]

static func local(p: Dictionary) -> String:
	return p.get("local", "Harvard")

static func linea(v: Dictionary, p: Dictionary, hora: float) -> String:
	var e := estado(p, hora)
	if hora < float(p.h):
		return "%s, %s en %s" % [p.titulo, e, p.lugar]
	var m := marcador(v, p, minuto(p, hora))
	return "%s %d, %s %d (%s, %s)" % [local(p), m[0], p.rival, m[1], p.dep, e]

## Al cerrar el dia, los resultados quedan en las noticias y en la temporada
static func fin_dia(v: Dictionary, d: int) -> Array:
	var l := []
	for p in del_dia(v, d):
		var m := marcador(v, p)
		var gano: bool = m[0] > m[1]
		Vida.noticia(v, d, "%s: %s %d, %s %d." % [str(p.dep).capitalize(), local(p), m[0], p.rival, m[1]])
		if not p.has("local"):
			var t := Datos.get_dict(v, "vida.temporada." + str(p.dep).replace(".", ""))
			t[("g" if gano else ("e" if m[0] == m[1] else "p"))] = int(t.get("g" if gano else ("e" if m[0] == m[1] else "p"), 0)) + 1
			if p.rival == "Yale" and p.dep == "fútbol americano":
				l.append(["evento", "The Game terminó %d a %d. %s" % [m[0], m[1], "El Yard no durmió." if gano else "Yale se lo va a recordar a todos hasta el próximo noviembre."]])
	return l
