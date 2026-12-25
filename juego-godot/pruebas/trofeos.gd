extends Node
## Lo que deja cada jefe, la ropa reforzada y cómo se endurece el mundo con cada jefe vencido. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/trofeos.tscn
## Con "-- peleas", además, un jugador sencillo pelea con cada criatura en el nivel 0 y en el 3.

var _fallos := 0
var _e: Node
var _h: Heroe


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_trofeos_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Juego.azar.seed = 11
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(3)
	_h = Juego.heroe
	if "peleas" in OS.get_cmdline_user_args():
		await _peleas()
	else:
		await _recoger()
		await _esquirla()
		_saco()
		_ropa()
		await _refuerzos()
		await _aprenden()
		await _vela()
	print("TROFEOS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ir(zona: StringName) -> void:
	for s: String in ["bosque", "cripta", "mina", "pantano"]:
		Partida.banderas["susurro_" + s] = true
	_e._poner_zona(zona)
	Juego.modo = Juego.Modo.JUGANDO
	get_tree().paused = false # por si quedó abierto un texto
	await _pasos(5)


func _hallazgo(id: String) -> Cosas.Hallazgo:
	for n in Juego.zona.find_children("*", "", true, false):
		if n is Cosas.Hallazgo and n.id == id:
			return n
	return null


func _recoger() -> void:
	for caso: Array in [["cripta", "reina_cripta", "vela", Reina], ["mina", "caballero_mina", "esquirla", Caballero], ["bosque", "ladron_vencido", "saco", null]]:
		await _ir(StringName(caso[0]))
		_ver("%s: antes de vencer no hay nada" % caso[2], not _hallazgo(caso[2]))
		if caso[3]:
			for c in get_tree().get_nodes_in_group(&"criaturas"):
				if is_instance_of(c, caso[3]):
					c._rendirse()
			await _pasos(3)
			_ver("%s: aparece al caer el jefe" % caso[2], _hallazgo(caso[2]) != null and Partida.bandera(caso[1]))
		else:
			Partida.marcar(caso[1])
		await _ir(StringName(caso[0]))
		var h := _hallazgo(caso[2])
		_ver("%s: espera a quien ya había vencido" % caso[2], h != null and h.visible)
		if h:
			var p := h.global_position
			_h.colocar(Transform3D(Basis(), p + Vector3(0.6, 0.1, 0)))
			await _pasos(15)
			_ver("%s: se llega y se puede coger" % caso[2], h.disponible(_h) and absf(_h.global_position.y - p.y) < 0.4 and Vector2(_h.global_position.x - p.x, _h.global_position.z - p.z).length() < 1.2)
			h.usar()
		await _ir(StringName(caso[0]))
		_ver("%s: una sola vez, y sale en el inventario" % caso[2], not _hallazgo(caso[2]) and Inventario._equipo().any(func(c: Dictionary) -> bool: return c.id == caso[2] and ResourceLoader.exists(c.dibujo)))


func _solo() -> void:
	await _ir(&"cripta")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	_h.colocar(Transform3D(Basis(), Juego.zona.punto(0, 12.4) + Vector3.UP * 0.1))
	_h.reponer()
	_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	await _pasos(10)


func _golpe(n: int) -> void:
	_h.invulnerable = 0.0
	_h.recibir_golpe(_h.global_position + Vector3(1, 0, 0), 1.0, n)


func _vela() -> void:
	Partida.banderas.erase("vela_gastada")
	await _solo()
	_golpe(99)
	_ver("vela: el golpe mortal deja un corazón", _h.vivo and _h.corazones == 1 and Partida.bandera("vela_gastada"))
	Trofeos.descansar()
	_ver("vela: descansar la enciende", not Partida.bandera("vela_gastada"))
	_golpe(99)
	_golpe(99)
	_ver("vela: solo una vez", not _h.vivo)


func _esquirla() -> void:
	for con: bool in [false, true]:
		Partida.banderas["hallazgo_esquirla"] = con
		await _solo()
		var c := Esqueleto.new()
		Juego.zona.add_child(c)
		c.global_position = _h.global_position + Vector3(1.6, 0, 0)
		c.set_physics_process(false)
		_h.rumbo = PI / 2
		_h.control = {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "bloquea": true}
		await _pasos(4)
		var antes := c.vida
		c.tocar_heroe(2.1)
		await _pasos(4)
		_ver("esquirla: parar a tiempo %s" % ("devuelve daño" if con else "sin ella no hace daño"), (c.vida < antes) == con and _h.corazones == _h.maximo())


func _saco() -> void:
	Partida.materiales.madera = 0
	var con := Recursos.hueco("madera")
	Partida.banderas.hallazgo_saco = false
	_ver("saco: cabe el doble", con == Recursos.hueco("madera") * 2)


func _ropa() -> void:
	for id: String in ["montero", "luto", "guarda"]:
		Trajes.dar(id)
		Trajes.poner(id)
		var antes := Trajes.paso() + (1.0 - Trajes.nota()) + (1.0 - Trajes.guardia())
		Partida.banderas["cosido_" + id] = true
		_ver("ropa: %s, reforzado, hace más" % id, Trajes.paso() + (1.0 - Trajes.nota()) + (1.0 - Trajes.guardia()) > antes + 0.05)
	Trajes.poner("viaje")
	_ver("ropa: la de viaje sigue igual", Trajes.paso() == 1.0 and Trajes.nota() == 1.0 and Trajes.guardia() == 1.0)


func _refuerzos() -> void:
	for j: String in Peligro.JEFES:
		Partida.banderas.erase(j)
	for zona: String in Peligro.REFUERZOS:
		var cuantas := []
		for n in 4:
			for i in 3:
				Partida.banderas[Peligro.JEFES[i]] = i < n
			await _ir(StringName(zona))
			cuantas.append(get_tree().get_nodes_in_group(&"criaturas").filter(func(c: Node) -> bool: return c is Bicho).size())
		_ver("%s: cada vez hay más, %s" % [zona, cuantas], cuantas[3] > cuantas[0] and cuantas[1] >= cuantas[0] and cuantas[2] >= cuantas[1])
		for r: Array in Peligro.REFUERZOS[zona]:
			var z: ZonaMapa = Juego.zona
			var p := z.punto(r[2], r[3])
			var bien: bool
			if r[1] == Ahogado:
				bien = z.suelo(p.x, p.z) < Ahogado.Y and z.agua_en(p.x, p.z) > -90.0
			else:
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = CylinderShape3D.new()
				q.shape.radius = 0.45
				q.shape.height = 1.0
				q.transform.origin = p + Vector3.UP * 0.9
				q.collision_mask = Capas.SOLIDO | Capas.ROMPIBLE | Capas.LIMITE
				bien = z.get_world_3d().direct_space_state.intersect_shape(q).is_empty() and p.y > z.y_agua and absf(Juego.suelo_en(p.x, p.z, p.y + 1.5) - p.y) < 0.3
				# y puede moverse: al menos por la mitad de los lados
				var libres := 0
				for i in 8:
					var s := Juego.suelo_en(p.x + sin(i * TAU / 8), p.z + cos(i * TAU / 8), p.y + 1.5)
					libres += 1 if absf(s - p.y) < 0.65 and s > z.y_agua else 0
				bien = bien and libres >= 4
			_ver("%s: sitio de %s en (%s, %s)" % [zona, r[1].get_global_name(), r[2], r[3]], bien)
	for n in [0, 3]:
		for j: String in Peligro.JEFES:
			Partida.banderas[j] = n == 3
		var l := Lobo.new()
		var m := Murcielago.new()
		Juego.zona.add_child(l)
		Juego.zona.add_child(m)
		_ver("nivel %d: lobo %.2f de vida, murciélago %.2f" % [n, l.vida, m.vida], is_equal_approx(l.vida, 9.0 * (1.0 + 0.15 * n)) and is_equal_approx(m.vida, 1.6))


## Los ataques nuevos salen con jefes vencidos, y nunca antes.
func _aprenden() -> void:
	for caso: Array in [[Esqueleto, &"", &""], [Murcielago, &"pica", &"apunta"], [Cangrejo, &"pinza", &"aviso"], [Babosa, &"", &""], [Lobo, &"", &""]]:
		var veces := []
		for n in [0, 3]:
			for j: String in Peligro.JEFES:
				Partida.banderas[j] = n == 3
			await _solo()
			var c: Bicho = Juego.zona.criatura(caso[0], 0, 10.4, {"grande": true} if caso[0] == Babosa else {})
			var visto := 0
			var antes := &""
			var era := false
			for i in 60 * 60:
				await get_tree().physics_frame
				_h.curar(99)
				if caso[0] == Babosa:
					visto += int(c._plomo and not era)
					era = c._plomo
				elif caso[0] == Esqueleto: # el tercer tajo seguido
					visto += int(c.estado == &"tajo" and c._van == 3 and not era)
					era = c.estado == &"tajo" and c._van == 3
				elif caso[0] == Lobo:
					visto += int(c._seguida == 2 and not era)
					era = c._seguida == 2
				elif antes == caso[1] and c.estado == caso[2]:
					visto += 1
				antes = c.estado
			veces.append(visto)
		_ver("%s: ataque nuevo %s veces en un minuto (sin jefes, con tres)" % [caso[0].get_global_name(), veces], veces[0] == 0 and veces[1] > 0)


## Se acerca, pega cuando puede y se aparta cuando ve venir el golpe. No es listo: sirve para comparar niveles.
func _peleas() -> void:
	var solo := OS.get_cmdline_user_args()
	for clase: GDScript in [Esqueleto, Lobo, Murcielago, Babosa, Cangrejo, Sudario, Tocon]:
		if solo.size() > 1 and not String(clase.get_global_name()).to_lower() in solo:
			continue
		var texto := "%-11s" % clase.get_global_name()
		var de_antes := 0
		for n in [0, 3]:
			for j: String in Peligro.JEFES:
				Partida.banderas[j] = n == 3
			Partida.espada = "templada" if n == 3 else "vieja"
			var ganadas := 0
			var perdidos := 0
			var reloj := 0.0
			for i in 6:
				var r: Array = await _pelea(clase)
				ganadas += int(r[0])
				perdidos += r[1]
				reloj += r[2]
			texto += "  nivel %d: vence %d de 6, pierde %.1f corazones, %.0f s" % [n, ganadas, perdidos / 6.0, reloj / 6.0]
			if n == 3:
				_ver(texto, ganadas >= maxi(3, de_antes - 2)) # más difícil, pero se puede
			de_antes = ganadas


func _pelea(clase: GDScript) -> Array:
	await _solo()
	var c: Bicho = Juego.zona.criatura(clase, 0, 9.5, {"grande": true} if clase == Babosa else {})
	var perdidos := 0
	var antes := _h.corazones
	var t := 0.0
	var espera := 0.0
	while t < 90.0 and get_tree().get_nodes_in_group(&"criaturas").any(func(q: Criatura) -> bool: return q.viva()):
		if not is_instance_valid(c) or not c.viva():
			for q in get_tree().get_nodes_in_group(&"criaturas"):
				if q.viva():
					c = q
		var v := (c.global_position - _h.global_position) * Vector3(1, 0, 1)
		var peligro := c.atacando()
		var abierta: bool = c.guardia(_h.global_position) == &"golpe" if clase == Esqueleto or clase == Tocon and c.estado != &"quieto" else c.estado in [&"clavada", &"pelado", &"anda", &"quieto"] if clase == Cangrejo else c.estado in [&"aviso", &"abierto"] and c.t > 0.15 if clase == Sudario else true
		var quiere := 3.6 if (peligro or c.estado in [&"brilla", &"estalla"]) and clase != Sudario else 1.5
		if clase == Esqueleto and not abierta and not peligro:
			quiere = 2.0
		var hacia := v.normalized() * signf(v.length() - quiere) if absf(v.length() - quiere) > 0.2 else Vector3.ZERO
		hacia = hacia.rotated(Vector3.UP, -Juego.giro)
		espera -= 1.0 / 60.0
		_h.rumbo = atan2(v.x, v.z)
		_h.control = {"mueve": Vector2(hacia.x, hacia.z), "golpe": false, "esquiva": false}
		if espera <= 0.0 and abierta and v.length() < 2.0 and (not peligro or clase == Sudario):
			espera = 0.9 if clase == Sudario else 0.42
			c.recibir_espada(1.6 if Partida.espada == "templada" else 1.0, _h.global_position)
		await _pasos(1)
		t += 1.0 / 60.0
		perdidos += maxi(0, antes - _h.corazones)
		_h.curar(99)
		antes = _h.corazones
	return [t < 90.0, perdidos, t]
