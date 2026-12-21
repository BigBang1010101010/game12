extends RefCounted
class_name Vida
## Energía, salud, habilidades y el semestre. Todo se guarda en Partida.v para que
## el guardado funcione igual; los números del balance están en datos/vida.json.
##   hab.<x>        nivel 0 a 10
##   energia, salud 0 a 100 (la energía puede subir más con resistencia)
##   dom.<curso>    lo que dominas de cada curso, 0 a 100
##   semana         1 a 12

static var cfg := {}

static func datos() -> Dictionary:
	if cfg.is_empty():
		cfg = Mundo.leer_json("res://demo/datos/vida.json")
	return cfg

static func hab(h: String) -> float:
	return Partida.num("hab." + h)

static func energia_max() -> float:
	return float(datos().energia_base) + float(datos().energia_por_resistencia) * hab("resistencia")

static func cursos() -> Array:
	return datos().cursos.get(Partida.v.get("historia", "cohetes"), datos().cursos.cohetes)

## Lo que algo te cuesta segun que tan bueno eres: un experto gasta la mitad
static func factor(h: String) -> float:
	return clampf(1.35 - 0.07 * hab(h), 0.55, 1.35)

## Cuanto rinde lo que haces segun la energia que te queda
static func rinde() -> float:
	return clampf(Partida.num("energia") / 60.0, 0.3, 1.0)

static func iniciado() -> bool:
	return Partida.v.has("energia")

## Reparte los puntos de privilegio. "realista": los reparte la suerte.
static func repartir_al_azar(puntos: int) -> Dictionary:
	var r := {}
	var hs: Array = datos().habilidades.keys()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var quedan := puntos
	while quedan > 0:
		var h: String = hs[rng.randi() % hs.size()]
		if int(r.get(h, 0)) < int(datos().nivel_max_inicial):
			r[h] = int(r.get(h, 0)) + 1
			quedan -= 1
	return r

static func iniciar(reparto: Dictionary) -> void:
	for h in datos().habilidades:
		Partida.v["hab." + h] = float(reparto.get(h, 0))
	Partida.v.salud = float(datos().salud_inicial)
	Partida.v.energia = energia_max()
	Partida.v.semana = 1
	for c in cursos():
		Partida.v["dom." + c[0]] = 0.0
	Partida.v.notas = {}
	Partida.v.dinero = 0.0
	Partida.v.deuda = 0.0
	Partida.v.aportado = 0.0

static func _sube(h: String, cuanto: float) -> void:
	# cada nivel cuesta mas que el anterior
	var n := hab(h)
	Partida.v["hab." + h] = minf(10.0, n + cuanto * (1.0 - n / 12.0))

static func _energia(d: float) -> void:
	Partida.v.energia = clampf(Partida.num("energia") + d, 0.0, energia_max())

static func _salud(d: float) -> void:
	Partida.v.salud = clampf(Partida.num("salud") + d, 0.0, 100.0)

## Una actividad de la tarde o de la noche. Devuelve una nota si pasó algo.
static func hacer(id: String) -> String:
	var a: Dictionary = datos().actividades[id]
	var h: String = a.get("habilidad", "")
	var costo: float = float(a.costo) * (factor(h) if h != "" and a.costo > 0 else 1.0)
	var r := rinde()
	var nota := ""
	if costo > 0 and Partida.num("energia") < costo:
		nota = "agotado"
		r *= 0.45
		_salud(-3)
	_energia(-costo)
	if h != "":
		_sube(h, float(a.get("sube", 0.12)) * r)
	if a.has("dominio"):
		for c in cursos():
			if c[1] == h:
				Partida.v["dom." + c[0]] = minf(100.0, Partida.num("dom." + c[0]) + float(a.dominio) * r * (0.7 + hab(h) * 0.06))
	_salud(float(a.get("salud", 0)))
	Partida.suma("amistad", float(a.get("amistad", 0)) * r)
	if a.has("pago"):
		cobrar(id)
	if a.has("comp") and Clubes._comp_activo():
		Partida.suma("comp." + str(Partida.v.comp_activo), 0.5)
	return nota

## Las clases de la mañana: van todos los cursos un poco
static func clases() -> void:
	var r := rinde()
	var prom := 0.0
	for c in cursos():
		prom += factor(c[1])
		Partida.v["dom." + c[0]] = minf(100.0, Partida.num("dom." + c[0]) + float(datos().clase_dominio) * r)
	_energia(-float(datos().clase_costo) * prom / cursos().size())

## Dormir: la energía vuelve según las horas y la calidad; la salud se cobra los desvelos
static func dormir(horas: float, cafes: int, bebidas: int) -> void:
	var calidad := clampf(1.0 + cafes * float(datos().cafe.sueno) + bebidas * float(datos().bebida.sueno), 0.3, 1.0)
	_energia(horas * float(datos().sueno_por_hora) * calidad)
	_salud((horas - 6.5) * 1.4)

static func estimulantes(cafes: int, bebidas: int) -> void:
	_energia(cafes * float(datos().cafe.energia) + bebidas * float(datos().bebida.energia))
	_salud(cafes * float(datos().cafe.salud) + bebidas * float(datos().bebida.salud))

## Calificación de un examen: lo que dominas contra lo que ya se vio del curso, más algo de suerte
static func examen(curso: String) -> float:
	var visto := 100.0 * Partida.num("semana") / float(datos().semanas)
	var razon := Partida.num("dom." + curso) / maxf(visto, 1.0)
	return clampf(40.0 + 60.0 * razon + randfn(0.0, 4.0), 0.0, 100.0)

static func letra(n: float) -> String:
	return "A" if n >= 90 else ("A-" if n >= 85 else ("B+" if n >= 80 else ("B" if n >= 74 else ("B-" if n >= 68 else ("C" if n >= 58 else ("D" if n >= 48 else "F"))))))

static func puntos_gpa(n: float) -> float:
	return 4.0 if n >= 90 else (3.7 if n >= 85 else (3.3 if n >= 80 else (3.0 if n >= 74 else (2.7 if n >= 68 else (2.0 if n >= 58 else (1.0 if n >= 48 else 0.0))))))

# ------------------------------------------------------------------ dinero (Fase C)
##   dinero, deuda, aportado (lo que llevas de tu cuota), beca.<id>

static func eco() -> Dictionary:
	return datos().economia

static func clase() -> String:
	return Partida.v.get("economia", "media")

static func cuota() -> float:
	return float(eco().cuota[clase()]) + float(eco().familia[clase()])

static func puede(id: String) -> bool:
	var a: Dictionary = datos().actividades[id]
	if a.has("equipo") and not Partida.v.has("equipo." + a.equipo):
		return false
	if a.has("comp") and not Clubes._comp_activo():
		return false
	for h in a.get("requiere", {}):
		if hab(h) < float(a.requiere[h]):
			return false
	return true

static func cobrar(id: String) -> float:
	var a: Dictionary = datos().actividades[id]
	var p := float(a.get("pago", 0))
	if p > 0:
		Partida.suma("dinero", p)
		Partida.suma("aportado", p)
	return p

## Una beca externa: si cumples el requisito te la dan y reduce lo que debes trabajar
static func cumple_beca(b: Dictionary) -> bool:
	if b.has("gpa") and Partida.num("gpa") < float(b.gpa):
		return false
	for h in b.get("hab", {}):
		if hab(h) < float(b.hab[h]):
			return false
	return true

## Préstamo para no tener que trabajar lo que falta de la cuota
static func prestamo(monto: float) -> void:
	Partida.suma("deuda", monto)
	Partida.suma("aportado", monto)
