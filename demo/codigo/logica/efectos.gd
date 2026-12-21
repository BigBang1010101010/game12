extends RefCounted
class_name Efectos
## Aplica los efectos de una decisión o evento escritos como datos:
##   energia, salud, estres, hambre       cuerpo
##   dinero, deuda                        economía
##   rel.<id>, rom.<id>                    relación y romance con una persona
##   hab.<x>                               habilidad
##   dom.<curso>                           dominio de un curso
##   rep, red, seguidores                  reputación, red de contactos, redes
##   flag.<x>                              marca (1 o el valor dado)
##   msg: [de, texto]  log: texto          mensajes y bitácora

static func aplicar(v: Dictionary, d: int, ef: Dictionary) -> void:
	for k in ef:
		var x = ef[k]
		if k in ["energia", "salud", "estres", "hambre"]:
			Cuerpo.cambia(v, k, float(x))
		elif k == "dinero":
			Economia.mover(v, d, float(x), "decisión")
		elif k == "deuda":
			Datos.suma(v, "eco.deuda", float(x), 0.0)
		elif k.begins_with("rel."):
			Social.cambia(v, d, k.substr(4), float(x))
		elif k.begins_with("rom."):
			Social.cambia_romance(v, d, k.substr(4), float(x))
		elif k.begins_with("hab."):
			Datos.suma(v, k, float(x), 0.0, 10.0)
		elif k.begins_with("dom."):
			Datos.suma(v, "cursos." + k.substr(4) + ".dominio", float(x), 0.0, 100.0)
		elif k in ["rep", "red", "seguidores"]:
			Datos.suma(v, "social." + k, float(x), 0.0)
		elif k.begins_with("flag."):
			Datos.pon(v, k, x)
		elif k == "msg":
			Registro.mensaje(v, d, str(x[0]), str(x[1]))
		elif k == "log":
			Registro.nota(v, d, "evento", str(x))
