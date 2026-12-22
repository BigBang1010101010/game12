extends RefCounted
class_name Romance
## El camino con cada persona: charlas, primera cita, tres citas escritas, un pleito y un momento
## importante. Lo que te cuentan se guarda y despues cuenta si lo recordaste.
## v.social.gente[id] suma: {charlas, citas, pelea, hito, sabe: {}, ult_charla}

const LUGARES := {
	"cafe": ["Un café en el Square", 14, ["lectura", "politica", "derecho"]],
	"rio": ["Caminar junto al Charles", 0, ["deporte", "ciencias"]],
	"museo": ["El museo de arte de Harvard", 0, ["arte", "lectura"]],
	"cine": ["Una película vieja en el Brattle", 28, ["arte", "musica", "fiesta"]],
	"concierto": ["Un concierto en Sanders", 20, ["musica", "arte"]],
	"arcade": ["Una sala de juegos en Allston", 24, ["videojuegos", "fiesta", "deporte"]],
	"cena": ["Cenar en un lugar con mantel", 62, ["fiesta", "politica", "derecho"]]}

static func x(v: Dictionary, id: String) -> Dictionary:
	return Social.g(v, id)

static func n(v: Dictionary, id: String, k: String) -> int:
	return int(x(v, id).get(k, 0))

## Que tan cerca estan, en palabras
static func etapa(v: Dictionary, id: String) -> String:
	var g := x(v, id)
	match str(g.get("estado", "")):
		"pareja": return "pareja, se quieren" if n(v, id, "hito") > 0 else "pareja"
		"saliendo": return "están saliendo"
		"interes": return "hay algo entre ustedes"
		"ex": return "terminaron"
	var r := float(g.get("rel", 0.0))
	return "se conocen poco" if r < 15 else ("se llevan bien" if r < 35 else ("son amigos" if r < 60 else "amistad de las de verdad"))

## La siguiente charla escrita, si ya toca (una por dia y con la amistad suficiente)
static func charla(v: Dictionary, d: int, id: String) -> String:
	var k := n(v, id, "charlas")
	if k >= 3 or int(x(v, id).get("ult_charla", -9)) == d or float(x(v, id).rel) < [0.0, 14.0, 26.0][k]:
		return ""
	return "charla_%s_%d" % [id, k + 1]

static func paso_charla(v: Dictionary, d: int, id: String) -> void:
	x(v, id).charlas = n(v, id, "charlas") + 1
	x(v, id).ult_charla = d

## La escena que toca en una cita: las tres escritas y despues el momento importante
static func escena_cita(v: Dictionary, id: String) -> String:
	var g := x(v, id)
	if g.estado == "pareja" and float(g.rom) >= 78 and n(v, id, "hito") == 0:
		return "hito_" + id
	var k := n(v, id, "citas")
	return "cita_%s_%d" % [id, k + 1] if k < 3 else ""

static func paso_cita(v: Dictionary, d: int, id: String, escena: String) -> void:
	var g := x(v, id)
	if escena.begins_with("hito_"):
		g.hito = 1
	else:
		g.citas = n(v, id, "citas") + 1
	g.ultimo = d
	g.ult_cita = d

## El pleito llega solo, despues de la segunda cita
static func pelea(v: Dictionary, d: int) -> String:
	for id in v.social.gente:
		var g := x(v, id)
		if g.estado in ["saliendo", "pareja"] and n(v, id, "citas") >= 2 and n(v, id, "pelea") == 0 and d - int(g.get("ult_cita", d)) >= 3:
			return id
	return ""

## Que tan buena idea es ese lugar para esa persona
static func gusto(id: String, lugar: String) -> int:
	var c := 0
	for i in LUGARES[lugar][2]:
		if i in Social.p(id).intereses:
			c += 1
	return c

## Cita sin escena escrita: cuenta el lugar, tu energia y si ya fueron ahi
static func cita_libre(v: Dictionary, d: int, id: String, lugar: String) -> Dictionary:
	var g := x(v, id)
	var idas: Dictionary = g.get("lugares", {})
	var veces := int(idas.get(lugar, 0))
	var c := gusto(id, lugar)
	var gana := 3.0 + 3.5 * c - 1.5 * veces + (Cuerpo.rinde(v) - 0.7) * 6.0
	idas[lugar] = veces + 1
	g.lugares = idas
	Social.cambia_romance(v, d, id, gana)
	Social.cambia(v, d, id, 2.0)
	g.ult_cita = d
	var nom: String = Social.p(id).nombre
	var t: String
	if gana >= 8.0:
		t = "%s no quiere que se acabe. Regresan caminando por el camino largo." % nom
	elif gana >= 4.0:
		t = "Una buena noche. De las que no se cuentan porque no pasó nada, y estuvo bien."
	elif veces >= 2:
		t = "Es la tercera vez aquí. %s ya se sabe el menú." % nom
	else:
		t = "A %s no le emociona este lugar. Lo intentó. Se le notó que lo intentó." % nom
	return {"gana": gana, "texto": t}
