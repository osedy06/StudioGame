extends Node
## El remate en salto, lo que le añade cada jefe, y el patio de práctica (muñeco, lecciones y tandas). Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/patio.tscn -- [remate|patio]

var _fallos := 0
var _e: Node
var _h: Heroe
var _hz := Engine.physics_ticks_per_second


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_patio_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	Juego.azar.seed = 3
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(3)
	_e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	await _pasos(20)
	var solo := OS.get_cmdline_user_args()
	if solo.is_empty() or "remate" in solo:
		await _remate()
		_aprender()
	if solo.is_empty() or "patio" in solo:
		await _lecciones()
		await _tandas()
	print("PATIO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	_fallos += 0 if bien else 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _patio() -> Patio:
	return Juego.zona.find_children("*", "Patio", true, false)[0]


func _manda(c := {}) -> void:
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": false}.merged(c, true)


## Junto al muñeco, a "lejos" metros por el este y mirándolo.
func _junto(lejos := 1.7) -> Muneco:
	var m := _patio().muneco
	_e._colocar(Transform3D(Basis(), m.global_position + Vector3(lejos, 0.1, 0)))
	_h.reponer.call()
	_h.colocar(Transform3D(Basis(), m.global_position + Vector3(lejos, 0.1, 0)))
	_h.rumbo = -PI / 2
	_manda()
	await _pasos(_hz)
	return m


## Tres golpes, salto y ataque. Devuelve los daños que recibe el muñeco.
func _combo(m: Muneco) -> Array:
	var d := []
	var apunta := func(x: float) -> void: d.append(x)
	m.tocado.connect(apunta)
	for i in 3:
		_manda({"golpe": true})
		await _pasos(int(_hz * 0.27))
	_manda({"salta": true, "sube": true})
	await _pasos(int(_hz * 0.16))
	_manda({"golpe": true})
	await _pasos(_hz * 2)
	m.tocado.disconnect(apunta)
	return d


func _remate() -> void:
	var m := await _junto()
	var sin_el := await _combo(m)
	_ver("sin aprenderlo no hay remate: %s" % [sin_el], sin_el.max() < 1.7)
	Partida.habilidades.append("remate")
	m = await _junto()
	var con := await _combo(m)
	_ver("tres golpes, salto y ataque: %s" % [con], con.size() == 4 and is_equal_approx(con[3], _h.ajustes.remate_dano))
	Partida.banderas.bestia_claro = true
	m = await _junto()
	con = await _combo(m)
	_ver("con el del claro, además tiembla: %s" % [con], con.size() == 5)
	Partida.banderas.caballero_mina = true
	m = await _junto()
	con = await _combo(m)
	_ver("con el de la mina, el reflejo repite: %s" % [con], con.size() == 6)
	# de lejos: solo se llega con lo de la Reina
	for reina: bool in [false, true]:
		Partida.banderas.reina_cripta = reina
		m = await _junto(5.0)
		var toques := [0]
		var cuenta := func(_x: float) -> void: toques[0] += 1
		_h._rematable = 0.6
		m.tocado.connect(cuenta)
		_manda({"salta": true, "sube": true})
		await _pasos(int(_hz * 0.16))
		_manda({"golpe": true})
		await _pasos(int(_hz * 0.1))
		var quita := _h.recibir_golpe(_h.global_position + Vector3.RIGHT, 1.0, 1)
		_ver("en el giro, un golpe %s" % ("no lo toca" if reina else "lo tira"), (quita != &"golpe") == reina)
		await _pasos(_hz * 2)
		_ver("a cinco metros %s" % ("llega" if reina else "no llega"), (toques[0] > 0) == reina)
		m.tocado.disconnect(cuenta)
	_ver("al acabar vuelve a la normalidad", _h._rematando < 0.0 and _h._golpe.is_empty() and _h.is_on_floor())
	for b: String in Remate.MEJORAS:
		Partida.banderas.erase(b)


func _aprender() -> void:
	Partida.habilidades = []
	Partida.marcar("ladron_vencido")
	Partida.cargar()
	_ver("quien ya venció al Ladrón lo recibe al cargar", Partida.sabe(&"remate"))
	_ver("sale en el inventario con su icono", Inventario._aprendido().any(func(c: Dictionary) -> bool: return c.id == "remate" and ResourceLoader.exists(c.dibujo)))
	Partida.habilidades = []
	Partida.banderas.erase("ladron_vencido")


func _lecciones() -> void:
	var p := _patio()
	Partida.habilidades = []
	Partida.espada = "vieja"
	var pocas := p._lecciones().size()
	Partida.habilidades = ["dash", "doble", "remate"]
	Partida.espada = "templada"
	_ver("solo se ofrece lo que se sabe: %d y %d lecciones" % [pocas, p._lecciones().size()], pocas == 2 and p._lecciones().size() == 6)
	Partida.espada = "vieja"
	_e._colocar(Transform3D(Basis(), p.global_position + Vector3(0.8, 0.1, 0.8)))
	await _pasos(20)
	_ver("se llega al cartel", p.disponible(_h))
	p._empezar_leccion(p._lecciones()[4])
	for i in 3:
		await _combo(await _junto())
	_ver("lección del remate: tres veces y acaba", not Patio.ocupado)
	await _junto(4.0)
	p._empezar_leccion(p._lecciones()[1])
	var antes := _h.corazones
	var t := 0.0
	while Patio.ocupado and t < 60.0:
		var c := p._rival
		var v := (c.global_position - _h.global_position) * Vector3(1, 0, 1)
		var hacia := v.normalized().rotated(Vector3.UP, -Juego.giro) if v.length() > 1.6 else Vector3.ZERO
		var cubre: bool = c.estado == &"aviso" and not c._amago and c.t > 0.5 or c.estado == &"empuja" and c.t > 0.26
		_manda({"mueve": Vector2(hacia.x, hacia.z), "bloquea": cubre, "golpe": _h.contra > 0.0 and int(t * _hz) % 20 == 0})
		await _pasos(1)
		t += 1.0 / _hz
	_manda()
	_ver("lección del contragolpe contra un esqueleto que no hace daño (%.0f s)" % t, not Patio.ocupado and _h.corazones == antes)
	await _pasos(5)
	_ver("y el esqueleto se va", not get_tree().get_nodes_in_group(&"criaturas").any(func(c: Criatura) -> bool: return c is Esqueleto))


func _tandas() -> void:
	var p := _patio()
	Partida.materiales.moneda = 0
	for vez in 2:
		var tenia := int(Partida.materiales.moneda)
		await _junto(4.0)
		p._empezar_tandas()
		var t := 0.0
		var vistos := 0
		var fuera := 0
		while Patio.ocupado and t < 60.0:
			await _pasos(10)
			t += 10.0 / _hz
			_h.curar(99)
			_h.invulnerable = 1.0
			for c: Variant in p._vivos:
				if is_instance_valid(c) and c.viva():
					vistos += 1
					fuera += int(not p.arena.has_point(Vector2(c.global_position.x, c.global_position.z)) or absf(c.global_position.y - p.global_position.y) > 0.5)
					c.herir(4.0, _h.global_position)
		await _pasos(_hz * 3)
		var gana := int(Partida.materiales.moneda) - tenia
		_ver("tandas, vez %d: %.0f s y %d monedas; ninguno aparece fuera" % [vez + 1, t, gana], not Patio.ocupado and vistos > 12 and fuera == 0 and gana == (43 if vez == 0 else 5))
	# caer aquí no es caer
	await _junto(4.0)
	var antes := _h.corazones
	p._empezar_tandas()
	await _pasos(_hz * 3)
	_h.invulnerable = 0.0
	_h.recibir_golpe(_h.global_position + Vector3.RIGHT, 1.0, 99)
	await _pasos(3)
	_ver("el golpe mortal acaba la práctica y devuelve los corazones", _h.vivo and not Patio.ocupado and _h.corazones == antes)
	_ver("no gasta la vela", not Partida.bandera("vela_gastada"))
	p._empezar_tandas()
	await _pasos(_hz * 3)
	_e._colocar(Transform3D(Basis(), Juego.zona.punto(0, 20) + Vector3.UP * 0.1))
	await _pasos(5)
	_ver("salir de las ruinas la deja", not Patio.ocupado and p._vivos.is_empty())
	_h.invulnerable = 0.0
	p._empezar_tandas()
	_e._poner_zona(&"cementerio")
	await _pasos(3)
	_ver("cambiar de zona también", not Patio.ocupado)
