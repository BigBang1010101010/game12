extends RefCounted
class_name Telefono
## El teléfono (lógica): la red social inventada "Patio", publicaciones y tiempo de pantalla.
## Los mensajes viven en v.mensajes (Registro.mensaje). Seguidores en v.social.seguidores.

static func publicable(v: Dictionary, texto: String) -> void:
	var l: Array = v.get("publicables", [])
	l.push_front(texto)
	v.publicables = l.slice(0, 20)

static func publicar(v: Dictionary, d: int, rng: RandomNumberGenerator) -> int:
	var l: Array = v.get("publicables", [])
	if l.is_empty():
		return 0
	var gana := 5 + int(Datos.n(v, "hab.social") * 4.0 + Datos.n(v, "social.rep") * 2.0 + rng.randf() * 10.0)
	Datos.suma(v, "social.seguidores", gana)
	Datos.suma(v, "social.rep", 0.4)
	Registro.nota(v, d, "patio", "Publicaste: %s (+%d seguidores)" % [l[0], gana])
	l.pop_front()
	v.publicables = l
	return gana

## Una hora viendo el feed: distrae, da un poco de alivio y casi nada más
static func hora_feed(v: Dictionary, d: int, rng: RandomNumberGenerator) -> void:
	if rng.randf() < 0.05:
		Datos.suma(v, "social.seguidores", 1.0)
	if Datos.n(v, "social.pantalla") > 40 and rng.randf() < 0.03:
		Cuerpo.cambia(v, "estres", 4.0)
		Registro.nota(v, d, "patio", "Llevas muchas horas en el teléfono esta semana. Comparas tu vida con la de todos.")
