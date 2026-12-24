extends Node
## El Paso del Vértigo: se pasa solo con el salto de siempre, caerse cuesta lo justo, nunca mata y se puede dejar.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/reto_saltos.tscn [-- pasar]   (sin nada, las reglas; con "pasar", jugadores automáticos)

var _fallos := 0
var _h: Heroe
var _r: RetoSaltos
var _cuenta := 0
var _salto := ""


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_reto_%d.json" % OS.get_cmdline_user_args().size()
	Partida.nueva("Prueba", 0)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	e._poner_zona(&"mina")
	Juego.en_mundo = true
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	_h = Juego.heroe
	_r = Juego.zona.find_children("*", "RetoSaltos", true, false)[0]
	Juego.modo = Juego.Modo.JUGANDO

	if "foto" in OS.get_cmdline_user_args(): # -- foto <x> <y> <z> <salida.png> <segundos que le faltan a las rocas>
		await _foto(e, OS.get_cmdline_user_args())
		return
	if "pasar" in OS.get_cmdline_user_args():
		await _pasar()
	else:
		await _reglas()
	_acabar()


func _foto(e: Node, a: PackedStringArray) -> void:
	Calidad.automatico = false
	get_viewport().disable_3d = true
	e.hud.portada.visible = false
	_poner(Vector3(float(a[1]), float(a[2]), float(a[3])))
	e.camara.colocar_en_heroe()
	e.camara._distancia = 17.0
	await _cuadros(60)
	for r in _r.rocas:
		r.t = RetoSaltos.CORTE - float(a[5]) - 0.1
	await _cuadros(12)
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[4])
	get_tree().quit()


func _reglas() -> void:
	# la señal lo apunta en el mapa
	_ver("antes de encontrarlo no está en el mapa", not Partida.bandera("reto_visto"))
	_poner(Vector3(55, 4.3, 51))
	await _cuadros(20)
	_ver("al llegar a la señal queda en el mapa", Partida.bandera("reto_visto"))

	# caerse: un corazón y de vuelta al último descanso
	_poner(Vector3(71, 4.25, 58.5))
	await _cuadros(10)
	_h.corazones = 3
	_poner(Vector3(73.6, 3.6, 58.5))
	await _cuadros(120)
	_ver("caerse quita un corazón y se repite desde el último descanso", _h.corazones == 2 and _h.global_position.distance_to(Vector3(71, 4.2, 58.5)) < 0.6)
	_h.corazones = 1
	_poner(Vector3(73.6, 3.6, 58.5))
	await _cuadros(120)
	_ver("con el último corazón no se muere: se vuelve a la entrada", _h.vivo and _h.corazones == 1 and _h.global_position.distance_to(RetoSaltos.ENTRADA) < 0.6)

	# pedradas
	for q: int in [3, 1]:
		_h.invulnerable = 0.0
		_h.corazones = q
		_poner(_r.rocas[0].sobre.global_position + Vector3.UP * 0.05)
		var tocado := false
		for i in 1000:
			await get_tree().physics_frame
			if _h.corazones < q or _h.global_position.distance_to(RetoSaltos.ENTRADA) < 0.6:
				tocado = true
				break
		await _cuadros(60)
		_ver("la roca con %d corazones: quita %d y no mata" % [q, 1 if q > 1 else 0], tocado and _h.vivo and _h.corazones == maxi(1, q - 1))

	# dejarlo
	for d in 3:
		_poner(_r.descansos[d + 1].punto + Vector3.UP * 0.05)
		await _cuadros(10)
		for c in get_tree().get_nodes_in_group(&"interactivos"):
			if c is RetoSaltos.Cuerda and c.disponible(_h):
				c.usar()
		await _cuadros(60)
		_ver("la cuerda del descanso %d devuelve a la entrada" % (d + 1), _h.global_position.distance_to(RetoSaltos.ENTRADA) < 0.6)
	# el cofre del final
	_poner(Vector3(96, 4.85, 58.5))
	await _cuadros(20)
	var extra := Partida.corazones_extra
	for c in get_tree().get_nodes_in_group(&"interactivos"):
		if c is Cosas.Cofre and c.id == "vertigo":
			_ver("el cofre queda a mano", c.disponible(_h))
			c.usar()
	_ver("da un corazón y plata", Partida.corazones_extra == extra + 1 and Partida.materiales.plata >= 4)


func _pasar() -> void:
	# un jugador que mira las sombras y salta, sin habilidades: empieza en momentos distintos
	var pasa := 0
	for intento in 8:
		_h.corazones = _h.maximo()
		_poner(RetoSaltos.ENTRADA)
		await _cuadros(30 + intento * 23)
		var antes := _r.caidas
		var bien := await _cruzar(true)
		pasa += int(bien)
		print("    con cuidado %d: %s, %d corazones, %d caídas" % [intento, "llega" if bien else "no llega", _h.corazones, _r.caidas - antes])
	_ver("mirando se puede pasar solo con el salto (%d de 8)" % pasa, pasa >= 6)
	var golpes := 0
	for intento in 6:
		_h.corazones = _h.maximo()
		_poner(RetoSaltos.ENTRADA)
		await _cuadros(30 + intento * 31)
		await _cruzar(false)
		golpes += _h.maximo() - _h.corazones
	_ver("a lo loco cuesta corazones (%d en 6 intentos)" % golpes, golpes >= 4)


func _acabar() -> void:
	printerr("RETO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _poner(p: Vector3) -> void:
	_manda(Vector2.ZERO)
	_h.colocar(Transform3D(Basis(), p))


func _manda(d: Vector2, salta := false) -> void:
	d = d.rotated(Juego.giro) # la cámara está un poco girada
	_h.control = {"mueve": d, "golpe": false, "esquiva": false, "salta": salta, "sube": true, "corre": true}


func _cuadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _en(p: Node3D) -> bool:
	return _h.is_on_floor() and Vector2(_h.global_position.x - p.global_position.x, _h.global_position.z - p.global_position.z).length() < 1.9 and absf(_h.global_position.y - p.global_position.y) < 0.4


## Va de paso en paso. Con cuidado, espera a que la roca de donde va a caer esté lejos de dar.
func _cruzar(con_cuidado: bool) -> bool:
	var i := 0
	for cuadro in 60 * 45:
		await get_tree().physics_frame
		if Juego.modo != Juego.Modo.JUGANDO:
			_manda(Vector2.ZERO)
			continue
		var p := _h.global_position
		if _r.caidas > _cuenta:
			_cuenta = _r.caidas
			print("      cae yendo al paso ", i, " desde ", _salto)
		if p.x > 95.2 and _h.is_on_floor():
			return true
		if not _h.is_on_floor():
			var va := _meta(i) - p
			_manda(Vector2(va.x, va.z).limit_length(1.0) if Vector2(va.x, va.z).length() > 0.25 else Vector2.ZERO)
			continue
		# ¿dónde está?
		i = 0
		for n in _r.pasos.size():
			if _en(_r.pasos[n]):
				i = n + 1
		var aqui := _r.pasos[i - 1] if i > 0 else null
		var va := _meta(i) - p
		var dir := Vector2(va.x, va.z).normalized()
		var borde: float = 57.0 if i == 0 else _borde(aqui)
		if con_cuidado and not _seguro(i):
			var sitio := Vector3(56.0, 0, 58.5) if i == 0 else aqui.global_position
			if aqui is RetoSaltos.Montacargas: # a la mitad donde no cae
				for r in _r.rocas:
					if r.sobre == aqui:
						sitio.z -= r._lado * 1.0
			var q := Vector2(sitio.x - p.x, sitio.z - p.z)
			_manda(q.limit_length(1.0) * 0.6 if q.length() > 0.15 else Vector2.ZERO)
			continue
		_salto = "%.1f, meta %s" % [p.x, _meta(i)]
		_manda(dir, p.x > borde - 0.28)
	return false


func _borde(n: Node3D) -> float:
	var medio := 0.8 if n is RetoSaltos.Tabla else 0.85 if n is RetoSaltos.Montacargas else (n as Bloque).tamano.x / 2
	return n.global_position.x + medio


func _meta(i: int) -> Vector3:
	return _r.pasos[i].global_position if i < _r.pasos.size() else Vector3(96, 4.8, 58.5)


## ¿Da tiempo a llegar al paso i, y a salir de él, sin que caiga la roca?
func _seguro(i: int) -> bool:
	if i >= _r.pasos.size(): # del montacargas al final: cuando está en su lado
		return _r.pasos[-1].global_position.x > 91.6
	var n := _r.pasos[i]
	if n is RetoSaltos.Montacargas and n.global_position.x > 89.3:
		return false
	for r in _r.rocas:
		if r.sobre == n and not n is RetoSaltos.Montacargas and (r.falta() < 1.7 and r.falta() > 0.45):
			return false
	return not n is RetoSaltos.Tabla or n.firme()


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1
