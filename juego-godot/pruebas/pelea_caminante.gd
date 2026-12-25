extends Node
## Jugadores automáticos contra El Que Camina, en su agua. Aviso: aquí se ve cómo se lo vence. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pelea_caminante.tscn -- <aprende|machaca|quieto> <peleas> <semilla> [dash] [doble] [ligero]
## "aprende" lee los avisos con reflejos humanos y falla a veces. "machaca" va a por él sin mirar. "quieto" no se mueve.
## Con FOTOS=<carpeta> (y pantalla) guarda una imagen de cada momento.

var _azar := RandomNumberGenerator.new()
var _tipo := "aprende"
var _p: Node
var _e: Caminante
var _t := 0.0
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _dest: Hoja
var _ult := []                           ## últimos despegues, para DETALLE
var _hechas := {}
var _fotos := OS.get_environment("FOTOS")


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_caminante_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.marcar("susurro_pantano")
	Partida.hora = 0.3
	Sonido.silencio = true
	Calidad.automatico = false
	_p = load("res://escenas/principal.tscn").instantiate()
	add_child(_p)
	await _tick(5)
	for sabe in a.slice(3):
		Partida.habilidades.append(StringName(sabe))
	var antes_sabe := Partida.habilidades.duplicate()
	get_viewport().disable_3d = true
	var ganadas := 0
	for n in int(a[1]):
		var s := int(a[2]) + n
		Partida.banderas.erase("caminante_pantano")
		Partida.habilidades = antes_sabe.duplicate()
		_p._poner_zona(&"pantano")
		await _tick(3)
		_e = Juego.zona._caminante
		for c in get_tree().get_nodes_in_group(&"criaturas"):
			if c != _e:
				c.queue_free()
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		Juego.modo = Juego.Modo.JUGANDO
		Juego.heroe.reponer()
		_p._colocar(Transform3D(Basis(), Vector3(102.8, -0.1, 78.8)))
		_dest = null
		_t = 0.0
		var danos := {}
		var usos := {}
		var errores := 0
		var antes: int = Juego.heroe.corazones
		var previo := -1
		while _t < 260.0 and Juego.heroe.vivo and _e.viva():
			_jugar()
			if Juego.heroe.control.get("salta", false):
				_ult = [Juego.heroe.global_position, Juego.heroe.velocity]
			await get_tree().physics_frame
			_t += 1.0 / Engine.physics_ticks_per_second
			if _fotos:
				Juego.heroe.corazones = maxi(Juego.heroe.corazones, 3)
				await _foto()
			var nombre: String = Caminante.Estado.keys()[_e.estado]
			if _e.estado != previo:
				previo = _e.estado
				usos[nombre] = usos.get(nombre, 0) + 1
			if Juego.heroe.corazones < antes:
				var agua: String = "AGUA " if _p._cambiando else ""
				danos[agua + nombre] = danos.get(agua + nombre, 0) + 1
				if OS.has_environment("DETALLE"):
					print("  %.1f %s héroe %s centro %s destino %s" % [_t, agua + nombre, Juego.heroe.global_position, _e.centro, _dest.position if _dest else null], " ", _ult)
			antes = Juego.heroe.corazones
			if not _e.centro.is_finite() or not Caminante.ZONA.grow(4.5).has_point(Vector2(_e.centro.x, _e.centro.z)):
				errores += 1
		Juego.heroe.control = {}
		ganadas += int(not _e.viva())
		print("%s %d: %s en %d s, corazones %d, arpones %d, errores %d, daños %s, usos %s" % [_tipo, s, "GANA" if not _e.viva() else "pierde" if not Juego.heroe.vivo else "sin final",
			_t, Juego.heroe.corazones, _e.sacados, errores, JSON.stringify(danos), JSON.stringify(usos)])
		for i in 900:
			await get_tree().physics_frame
			if _fotos:
				await _foto()
			if Juego.modo == Juego.Modo.LEYENDO or not Juego.heroe.vivo:
				break
		_p.hud.paneles._cerrar()
		if not _e.viva():
			await _tick(10)
			if not Partida.sabe(&"agua"):
				print("  FALLA no enseña a andar por el agua")
			_p.hud.paneles._cerrar()
	print("TOTAL %s %s: %d de %s" % [_tipo, " ".join(a.slice(3)), ganadas, a[1]])
	get_tree().quit()


func _tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto() -> void:
	var e: String = Caminante.Estado.keys()[_e.estado]
	var k: float = {"LENGUA": 0.12, "SALE": 0.35, "OLA": 0.45, "DORMIDO": 0.1, "OLA_AVISO": 0.9, "TUMBADO": 2.4, "SALE_AVISO": 0.8, "CALMADO": 2.0}.get(e, 0.7)
	if _hechas.has(e) or _e.t < k:
		return
	_hechas[e] = true
	get_tree().paused = true
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_fotos, e])
	get_viewport().disable_3d = true
	get_tree().paused = false


func _bajo(p: Vector3) -> Hoja:
	for j: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		if j.debajo(p, 0.1):
			return j
	return null


## La hoja firme, a un salto de aquí, que mejor nota saca (menos es mejor).
func _otra(nota: Callable) -> Hoja:
	var h := Juego.heroe.global_position
	var mejor: Hoja
	var m := 1e9
	var aqui := _bajo(h)
	for j: Hoja in get_tree().get_nodes_in_group(&"hojas"):
		var d := j.global_position.distance_to(h)
		if j == aqui or not j.firme() or d > 5.8:
			continue
		var q: float = nota.call(j) + d * 0.3
		if q < m:
			m = q
			mejor = j
	return mejor


func _jugar() -> void:
	var h := Juego.heroe
	var E := Caminante.Estado
	var c := {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": true, "bloquea": false, "salta": false, "sube": true}
	h.control = c
	if Juego.modo != Juego.Modo.JUGANDO:
		return
	var plano := Vector3(1, 0, 1)
	var p := h.global_position
	var ir := func(v: Vector3) -> void:
		var l := Basis(Vector3.UP, -Juego.giro) * v
		c.mueve = Vector2(l.x, l.z).limit_length(1.0)
	if _e.estado != _estado:
		_estado = _e.estado
		_reacciona = 0.18 + _azar.randf() * 0.16
		_plan = _azar.randf() < 0.86
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	var lomo := (p - _e.centro) * plano
	var encima := h.is_on_floor() and _bajo(p) == null and lomo.length() < 3.3
	if _dest and h.is_on_floor() and _dest.global_position.distance_to(p) > 6.2: # cayó y volvió en otra
		_dest = null
	if _dest and not h.is_on_floor():
		_brincar(c, ir)
		return
	if _e.estado == E.DORMIDO or (_e.estado == E.TUMBADO and _tipo != "quieto"):
		for q in _e._arpones:
			if q.visible and q.disponible(h) and _azar.randf() < 0.02:
				q.usar()
				return
		var hacia: Vector3 = _e.centro
		if encima:
			for q in _e._arpones:
				if q.visible:
					hacia = q.global_position
		var mia := _bajo(p)
		if encima or (mia and ((mia.global_position - _e.centro) * plano).length() < 6.6) or (not h.is_on_floor() and _dest == null):
			_dest = null
			var v := (hacia - p) * plano
			ir.call(v.normalized() * minf(1.0, v.length()))
			if h.is_on_floor() and not encima:
				var j := _bajo(p)
				c.salta = j != null and ((p - j.global_position) * plano).length() > 1.0
			return
		if _dest == null or (h.is_on_floor() and _dest == _bajo(p)):
			_dest = _otra(func(j: Hoja) -> float: return ((j.global_position - _e.centro) * plano).length())
		_brincar(c, ir)
		return
	if _tipo == "quieto":
		return
	var aqui := _bajo(p)
	if _dest and (_dest == aqui and h.is_on_floor() and ((p - _dest.global_position) * plano).length() < 0.8 or not _dest.firme()):
		_dest = null
	if _dest == null:
		var lista := _reacciona < 0.0 and (_plan or _tipo == "machaca")
		if encima:
			_dest = _otra(func(j: Hoja) -> float: return ((j.global_position - p) * plano).length())
		elif aqui and not aqui.firme() and lista:
			_dest = _otra(func(_j: Hoja) -> float: return 0.0)
		elif _tipo == "aprende" and lista and _e.estado == E.LENGUA_AVISO and _e._marca and ((p - _e._blanco) * plano).length() < 1.5:
			_dest = _otra(func(j: Hoja) -> float: return absf(j.global_position.z - 82.0) * 0.3)
		elif _tipo == "aprende" and lista and _e.estado == E.SALE_AVISO and lomo.length() < 3.2:
			_dest = _otra(func(j: Hoja) -> float: return -((j.global_position - _e.centro) * plano).length())
		elif _e.estado == E.CLAVADO and lista and _e.t < 1.2 and ((p - _e._blanco) * plano).length() > 2.3:
			_dest = _bajo(_e._blanco)
			if _dest and _dest.global_position.distance_to(p) > 5.8:
				_dest = null
	if _dest:
		_brincar(c, ir)
		return
	for o in get_tree().get_nodes_in_group(&"temporales"):
		if o is OndaSuelo and (_plan or o._t > 0.2) and _tipo == "aprende" and h.is_on_floor():
			var falta: float = ((o.global_position - p) * plano).length() - (0.5 + o._t * o.velocidad)
			if falta > 0.3 and falta < 1.7:
				c.salta = true
	if _e.estado == E.CLAVADO:
		var d := (_e._blanco - p) * plano
		if d.length() > 1.6:
			if aqui and ((p + d.normalized() * 0.4 - aqui.global_position) * plano).length() < 1.2:
				ir.call(d.normalized())
		else:
			ir.call(d.normalized() * 0.15)
			c.golpe = _azar.randf() < 0.14
	elif aqui: # al centro de su hoja
		var d := (aqui.global_position - p) * plano
		if d.length() > 0.5:
			ir.call(d.normalized() * 0.6)


## Corre hacia la hoja elegida y salta desde el borde.
func _brincar(c: Dictionary, ir: Callable) -> void:
	if _dest == null:
		return
	var h := Juego.heroe
	var p := h.global_position
	var d := (_dest.global_position - p) * Vector3(1, 0, 1)
	ir.call(d.normalized() * (1.0 if d.length() > 1.0 or h.is_on_floor() else 0.3))
	if h.is_on_floor() and not _dest.debajo(p):
		var j := _bajo(p)
		var r := ((p - j.global_position) * Vector3(1, 0, 1)) if j else Vector3.ZERO
		c.salta = (j != null and r.length() > 0.95 and r.dot(d) > 0.0) or (j == null and d.length() < 4.2)
