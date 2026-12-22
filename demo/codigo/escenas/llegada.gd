extends RefCounted
## Escena "llegada" del primer dia. La llama Director.comenzar().

static func correr(d: Director) -> void:
	var p := d.m.punto("afuera", 0.1) + Vector3(-5, 0, 0)
	await d.afuera(p, -PI / 2, 8.4)
	d.son.ambientes({"aves_viento": -13.0})
	d.son.musica("musica_llegada", -12, false)
	Partida.v.tunel = 0.10
	d.poner("walter", d.m.punto("walter", 0.06), PI / 2 + 0.5)
	d.actores.walter.mano(d.cosa("escoba"), Vector3(0, 0.09, 0.03), Vector3(PI, 0, 0))
	await d.ui.fundido(0.0, 1.6)
	await d.ui.titular(Partida.UNIVERSIDAD, "Massachusetts. Un viernes de septiembre.", 2.4)
	await d.platica("reja")
	d.ui.objetivo("Cruza la reja", d.m.punto("reja_objetivo", 2.4), "8:24")
	d.ui.nota("W A S D para caminar. El ratón para mirar. Shift para correr.")
	d.son.toca("campana", -18, 1.0, true)
	await d.hablar("walter", "walter_1", "Habla con el señor de las hojas", "8:26")
	var u := d.uso(d.actores.walter, 2.0, "Hablar con Walter")
	_atiende(d, u, "walter_otra", "walter")
	# las dos voces, mientras camina a la oficina
	_dos_voces(d)
	await d.puerta(d.m.punto("puerta_oficina"), "Entrar a Admisiones", "Ve al edificio de piedra clara", "8:40", 4.5)
	Partida.v.voces_fin = 1


## Deja a alguien disponible para platicar mientras dura la escena
static func _atiende(d: Director, u: Dictionary, guion: String, con: String) -> void:
	while u in d.usos:
		var x = await d._usado
		if x == u and u in d.usos:
			await d.platica(guion, con)


static func _dos_voces(d: Director) -> void:
	var v := [["Te eligieron.", 0], ["Hoy te sacan.", 1], ["Leyeron todo y dijeron que sí.", 0], ["Leyeron mal.", 1], ["Tu nombre está en la lista.", 0], ["En otra hoja.", 1], ["Es tuyo.", 0], ["Todavía no firmas nada.", 1], ["Ya estás aquí.", 0], ["Por eso duele más si te regresan.", 1]]
	Partida.v.erase("voces_fin")
	await d.espera(3.0)
	for x in v:
		while d.ui.ocupado and not Partida.v.has("voces_fin"):
			await d.espera(0.5)
		if Partida.v.has("voces_fin"):
			return
		d.ui.flota(x[0], 0.25 if x[1] == 0 else 0.75, 0.32 + randf() * 0.12, Color("f6e3b4") if x[1] == 0 else Color("aebccd"), 2.6, 34)
		Partida.suma("tunel", 0.012 if x[1] else -0.004)
		await d.espera(3.6)
