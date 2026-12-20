extends RefCounted
class_name Guion
## Lee los guiones de demo/datos/*.txt. Es un formato pensado para escribir y
## traducir sin tocar codigo:
##   == nombre_de_escena
##   walter(sonrisa): Lo que dice.          yo: lo que dice el jugador
##   [condicion] walter: Solo si se cumple.
##   * Opcion de respuesta {efectos}        (la rama va con mas sangria)
##       walter: Respuesta a esa opcion.
##   ! efectos      > otra_escena      @orden argumentos      fin

static var escenas := {}

static func cargar(archivos: Array) -> void:
	for a in archivos:
		_leer(FileAccess.get_file_as_string("res://demo/datos/%s.txt" % a), a)

static func _leer(t: String, archivo: String) -> void:
	var nombre := ""
	var pila := []          # [sangria, lista]
	var n := 0
	for cruda in t.split("\n"):
		n += 1
		var l := cruda.strip_edges()
		if l == "" or l.begins_with("#"):
			continue
		if l.begins_with("=="):
			nombre = l.substr(2).strip_edges()
			if escenas.has(nombre):
				push_warning("Escena repetida: " + nombre)
			escenas[nombre] = []
			pila = [[-1, escenas[nombre]]]
			continue
		var sang := cruda.replace("\t", "    ").length() - cruda.replace("\t", "    ").lstrip(" ").length()
		while pila.size() > 1 and sang <= pila[-1][0]:
			pila.pop_back()
		var lista: Array = pila[-1][1]
		var nodo := {"n": "%s:%d" % [archivo, n]}
		if l.begins_with("["):
			var f := l.find("]")
			nodo.c = l.substr(1, f - 1)
			l = l.substr(f + 1).strip_edges()
		if l.begins_with("*"):
			l = l.substr(1).strip_edges()
			if l.begins_with("["):
				var f := l.find("]")
				nodo.c = l.substr(1, f - 1)
				l = l.substr(f + 1).strip_edges()
			if l.ends_with("}"):
				var i := l.rfind("{")
				nodo.ef = l.substr(i + 1, l.length() - i - 2)
				l = l.substr(0, i).strip_edges()
			nodo.t = l
			nodo.sub = []
			if lista.is_empty() or lista[-1].k != "op":
				lista.append({"k": "op", "l": [], "n": nodo.n})
			lista[-1].l.append(nodo)
			pila.append([sang, nodo.sub])
			continue
		if l.begins_with("!"):
			nodo.k = "ef"
			nodo.t = l.substr(1).strip_edges()
		elif l.begins_with(">"):
			nodo.k = "ir"
			nodo.t = l.substr(1).strip_edges()
		elif l.begins_with("@"):
			nodo.k = "orden"
			nodo.t = l.substr(1).strip_edges()
		elif l == "fin":
			nodo.k = "fin"
		else:
			var i := l.find(":")
			var q := l.substr(0, i)
			nodo.k = "decir"
			nodo.t = l.substr(i + 1).strip_edges()
			nodo.g = ""
			if "(" in q:
				nodo.g = q.get_slice("(", 1).trim_suffix(")")
				q = q.get_slice("(", 0)
			nodo.q = q.strip_edges()
		lista.append(nodo)

## Corre una escena. `ui` muestra, `dir` ejecuta las @ordenes. Devuelve al terminar.
static func correr(nombre: String, ui, dir) -> void:
	var sig := nombre
	while sig != "":
		if not escenas.has(sig):
			push_error("No existe la escena " + sig)
			return
		Partida.v["vista." + sig] = 1
		sig = await _lista(escenas[sig], ui, dir)
		if sig == "fin":
			return

static func _lista(l: Array, ui, dir) -> String:
	for x in l:
		if x.has("c") and x.k != "op" and not Partida.cumple(x.c):
			continue
		match x.k:
			"ef": Partida.efectos(Partida.texto(x.t))
			"ir": return Partida.texto(x.t)
			"fin": return "fin"
			"orden": await dir.orden(x.t)
			"decir": await ui.decir(x.q, Partida.texto(x.t), x.g)
			"op":
				var ops := []
				for o in x.l:
					if not o.has("c") or Partida.cumple(o.c):
						ops.append(o)
				if ops.is_empty():
					continue
				var i: int = await ui.elegir(ops.map(func(o): return Partida.texto(o.t)))
				if ops[i].has("ef"):
					Partida.efectos(ops[i].ef)
				var r: String = await _lista(ops[i].sub, ui, dir)
				if r != "":
					return r
	return ""
