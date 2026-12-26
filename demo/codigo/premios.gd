extends RefCounted
class_name Premios
## Lo que solo se gana jugando: posters, cosas para el cuarto, ropa y colores de scooter.
## [id, cuando, que se da, lo que se lee]
const LISTA := [
	["crimson", "club:crimson", "p:cuarentayuno", "Petra te mandó un póster. Trae una corrección pegada atrás."],
	["lampoon", "club:lampoon", "p:planta", "Basil dejó un tubo en tu puerta. Es un póster. Es de la planta."],
	["pudding", "club:pudding", "p:trueno", "Odette te guardó el cartel de la función."],
	["robotica", "club:robotica", "p:cincuentaytres", "Una niña de la primaria dibujó un cartel. Tomasz lo mandó imprimir."],
	["orquesta", "club:orquesta", "p:violines", "Hana te dio un póster. Cuenta los violines."],
	["remo", "club:remo", "r:gorra|7d2230", "Pris te dio una gorra. Ya está en tu armario. Huele a río."],
	["pbha", "club:pbha", "s:2f6a5a", "Dede te regaló media lata de la pintura de la camioneta. Hay color nuevo para tu scooter."],
	["consultoria", "si:informe=honesto", "r:tirantes|c9a24a", "La mamá de Marcus te mandó una camiseta de la cafetería. Está en tu armario."],
	["zara", "sec:zara", "sillon_n", "La mamá de Zara te mandó un sillón. Por paquetería. No sabemos cómo."],
	["kai", "sec:kai", "p:llueve", "Kai hizo un póster de su juego. No dice el nombre. Dice que le falta."],
	["camila", "sec:camila", "p:tantito", "La portada del recetario, en grande."],
	["grace", "sec:grace", "brujula_b", "Grace te prestó la brújula del barco. \"Prestado\", subrayó."],
	["theo", "sec:theo", "s:c0703a", "Theo te consiguió pintura color cobre para el scooter. La compró él. Con su dinero."],
	["daniel", "sec:daniel", "r:gorro_navidad|", "Daniel te dio un gorro. No es de temporada. Nunca lo es."],
	["copa", "si:copa=1", "copa", "La copa del sótano es tuya. Es un vaso."],
	["calle", "calle", "camara_v", "Nour te regaló la cámara con la que tomaron las puertas."],
	["cinco", "secretos:5", "s:8fd0e8", "Cinco secretos. Kai encontró un bote de pintura color cielo. \"Estaba ahí\", dice."],
	["diez", "secretos:10", "r:fedora|2f3a4a", "Diez secretos. En tu perilla alguien colgó un sombrero."],
	["veinte", "secretos:20", "s:f2efe6", "Veinte secretos. Hay color nieve para tu scooter."],
	["todos", "secretos:25", "p:todavia", "Veinticinco de veinticinco. Debajo de tu puerta hay un tubo sin remitente."]]

static func cumple(v: Dictionary, c: String) -> bool:
	var a := c.get_slice(":", 0)
	var b := c.get_slice(":", 1)
	match a:
		"club": return ClubesVivos.acabo(v, b)
		"sec": return int(Secundarias.est(v, b).p) >= 4
		"si": return Partida.cumple(b)
		"calle": return bool(CalleClubes.est(v).fin)
		"secretos": return Secretos.cuantos(v) >= int(b)
	return false

## Entrega lo que ya te ganaste y no te han dado
static func revisa(s: Semestre) -> void:
	var v: Dictionary = s.v
	var ya: Array = Datos.get_dict(v, "premios").get("l", [])
	for p in LISTA:
		if p[0] in ya or not cumple(v, p[1]):
			continue
		ya.append(p[0])
		Datos.get_dict(v, "premios").l = ya
		var q: String = p[2]
		if q.begins_with("r:"):
			var k := q.substr(2)
			# si esa prenda no existe para tu cuerpo, te toca una boina del mismo color
			if not Armario.le_queda(k.get_slice("|", 0)):
				k = "boina|" + (k.get_slice("|", 1) if k.get_slice("|", 1) != "" else "7d2230")
			if not k in Armario.ropa().tengo:
				Armario.ropa().tengo.append(k)
		elif q.begins_with("s:"):
			var l: Array = Partida.v.get("pinturas", [])
			l.append(q.substr(2))
			Partida.v.pinturas = l
		else:
			MiCuarto.dar(q)
		Registro.mensaje(v, int(v.dia), "Paquetería", p[3])
		if s.auto:
			print("PREMIO ", p[0], " ", q)
		else:
			s.ui.nota(p[3])
