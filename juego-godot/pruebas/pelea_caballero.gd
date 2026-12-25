extends Node
## Jugadores automáticos contra el Caballero del Espejo, en su sala. Aviso: aquí se ve cómo se lo vence. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pelea_caballero.tscn -- <machaca|aprende|pasea|quieto> <peleas> <semilla> [dash] [bloquear]
## "machaca" solo pega. "aprende" ve las grietas con el farol y lleva al reflejo hasta ellas, con reflejos humanos.
## "pasea" esquiva igual, pero no sabe lo de las grietas y anda sin rumbo, con el farol encendido. "quieto" no se mueve.
## Con la variable FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada momento de la pelea.

const CENTRO := Vector3(78, 0, -4)

var _azar := RandomNumberGenerator.new()
var _tipo := "aprende"
var _e: Caballero
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _t := 0.0
var _lado := 1.0
var _va: Grieta
var _paseo := Vector3.ZERO
var _cambia := 0.0
var _fotos := OS.get_environment("FOTOS")
var _hechas := {}
var _solo := OS.get_environment("SOLO")   ## nombre del único momento que se quiere guardar


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_caballero_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.corazones_extra = int(OS.get_environment("EXTRA")) # EXTRA=3: con más corazones, sus golpes fuertes quitan dos
	Partida.marcar("farol")
	Partida.marcar("farol_encendido")
	Sonido.silencio = true
	Calidad.automatico = false
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	await _tick(5)
	for sabe in a.slice(3):
		Partida.habilidades.append(StringName(sabe))
	get_viewport().disable_3d = true
	p._poner_zona(&"mina")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	for n: Node3D in Juego.zona.find_children("*", "Node3D", true, false): # sin el haz azul, que lo destiñe
		if Vector2(n.global_position.x - 78, n.global_position.z + 4).length() < 1.6:
			n.visible = false
	_e = Juego.zona.criatura(Caballero, 78, -4)
	p.process_mode = PROCESS_MODE_ALWAYS
	await _tick(5)
	var suelo: float = Juego.zona.punto(78, -4).y
	var ganadas := 0
	for n in int(a[1]):
		var s := int(a[2]) + n
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		Juego.modo = Juego.Modo.JUGANDO
		_e.reponer()
		_e.collision_layer = Capas.CRIATURA
		_va = null
		Juego.heroe.reponer()
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(78, 3.0) + Vector3.UP * 0.1))
		await _tick(3)
		_t = 0.0
		var danos := {}
		var errores := 0
		var antes: int = Juego.heroe.corazones
		var previo := -1
		var usos := {}
		while _t < 240.0 and Juego.heroe.vivo and _e.viva():
			_jugar()
			await get_tree().physics_frame
			_t += 1.0 / Engine.physics_ticks_per_second
			if _fotos: # para las imágenes hay que llegar al final
				Juego.heroe.corazones = maxi(Juego.heroe.corazones, 3)
				await _foto()
			var nombre: String = Caballero.Estado.keys()[_e.estado]
			if _e.estado != previo:
				previo = _e.estado
				usos[nombre] = usos.get(nombre, 0) + 1
			if Juego.heroe.corazones < antes:
				danos[nombre] = danos.get(nombre, 0) + 1
			antes = Juego.heroe.corazones
			var u: Vector3 = _e.global_position - CENTRO
			if not _e.global_position.is_finite() or absf(u.x) > 11.0 or absf(u.z) > 7.0 or absf(u.y - suelo) > 0.6:
				errores += 1
		Juego.heroe.control = {}
		ganadas += int(not _e.viva())
		print("%s %d: %s en %d s, corazones %d, caidas %d, heridas %d, errores %d, daños %s, usos %s" % [_tipo, s, "GANA" if not _e.viva() else "pierde" if not Juego.heroe.vivo else "sin final",
			_t, Juego.heroe.corazones, _e.caidas, _e.heridas, errores, JSON.stringify(danos), JSON.stringify(usos)])
		for i in 420 if _fotos else 30:
			await get_tree().physics_frame
			if _fotos:
				if Juego.modo == Juego.Modo.LEYENDO:
					Juego.modo = Juego.Modo.JUGANDO
				await _foto()
	print("TOTAL %s %s: %d de %s" % [_tipo, " ".join(a.slice(3)), ganadas, a[1]])
	get_tree().quit()


## Una imagen por estado, en su momento más claro.
func _foto() -> void:
	var e: String = Caballero.Estado.keys()[_e.estado]
	var k: float = {"DORMIDO": 0.0, "REPLICA": 0.14, "TAJO": 0.14, "ESTOCADA": 0.24, "TAJO_AVISO": 0.55, "ESTOCADA_AVISO": 0.9, "DUDA": 0.3, "CAE": 1.0, "LEVANTA": 0.6, "COPIA": 1.2, "DERROTADO": 1.0}.get(e, 0.4)
	if e == "DERROTADO" and _hechas.has(e):
		e = "DERROTADO_pedazos"
		k = 3.6
	if e == "COPIA":
		e += str(_e.caidas)
	if _hechas.has(e) or _e.t < k or (_solo and not e.begins_with(_solo)):
		return
	_hechas[e] = true
	get_tree().paused = true
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_fotos, e], 0.92)
	get_viewport().disable_3d = true
	get_tree().paused = false


func _tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Dónde hay que ponerse para que el reflejo caiga justo en ese punto.
func _enfrente(p: Vector3) -> Vector3:
	return Vector3(2.0 * CENTRO.x - p.x if _e.caidas == 1 else p.x, p.y, 2.0 * CENTRO.z - p.z)


## El duelo del final: cubrirse justo antes de cada golpe, con algún error de pulso, y devolverlo.
var _pulso := 0.1
var _de := -1


func _duelo(c: Dictionary, ir: Callable, n: Vector3, lejos: float) -> void:
	var h := Juego.heroe
	var E := Caballero.Estado
	if _e.estado != _de:
		_de = _e.estado
		if _e.estado in [E.TAJO_AVISO, E.ESTOCADA_AVISO]:
			_pulso = 0.1 + _azar.randfn(0.0, 0.07)
	c.corre = false
	if h.contra > 0.0 or _e.estado == E.ABIERTO:
		c.golpe = h.contra > 0.0 and _azar.randf() < 0.3
		return
	var falta := INF
	if _e.estado == E.TAJO_AVISO:
		falta = _e._aviso / _e._prisa() - _e.t + CuerpoCaballero.PEGA.tajo
	elif _e.estado == E.TAJO:
		falta = CuerpoCaballero.PEGA.tajo - _e.t
	elif _e.estado == E.ESTOCADA_AVISO and _e._marca:
		falta = _e._aviso / _e._prisa() - _e.t + maxf(0.0, lejos - 1.9) * _e.ajustes.estocada_dura / _e._largo
	elif _e.estado == E.ESTOCADA and _e.t < 0.3 and not _e._hecho:
		falta = 0.0
	if falta < _pulso and falta > -0.15:
		c.bloquea = true
	elif lejos > 3.2:
		ir.call(n)


func _jugar() -> void:
	var h := Juego.heroe
	var E := Caballero.Estado
	var c := {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": true, "bloquea": false}
	var ir := func(v: Vector3) -> void:
		var l := Basis(Vector3.UP, -Juego.giro) * v
		c.mueve = Vector2(l.x, l.z).limit_length(1.0)
	var plano := Vector3(1, 0, 1)
	var d := (_e.global_position - h.global_position) * plano
	var lejos := maxf(0.01, d.length())
	var n := d / lejos
	if _e.estado != _estado:
		_estado = _e.estado
		if not _estado in [E.TAJO, E.ESTOCADA]:
			_reacciona = 0.17 + _azar.randf() * 0.16
			_plan = _azar.randf() < 0.85
			_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	if _tipo == "aprende": # mira el suelo un momento y luego lo apaga
		Partida.marcar("farol_encendido", _t < 2.5)
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	h.control = c
	if _tipo == "quieto":
		if _e.estado == E.DORMIDO:
			ir.call(n)
		return
	if _tipo == "machaca":
		if lejos > 2.0:
			ir.call(n)
		elif _azar.randf() < 0.09:
			c.golpe = true
		return
	var fuera := func(v: Vector3) -> bool:
		var p := h.global_position + v * 2.0 - CENTRO
		return absf(p.x) > 10.8 or absf(p.z) > 6.8
	if _plan and _reacciona < 0.0 and not (_e.ultima and _tipo == "aprende"):
		var lado := Vector3(n.z, 0, -n.x) * _lado
		if fuera.call(lado):
			lado = -lado
		if (_e.estado == E.ESTOCADA_AVISO and _e._marca) or (_e.estado == E.ESTOCADA and _e.t < 0.4):
			var f := _e._adelante()
			var s: float = -d.dot(Vector3(f.z, 0, -f.x))
			if Partida.sabe(&"dash") and _e.estado == E.ESTOCADA_AVISO and _e.t > _e._aviso * 0.92 and h._espera_esquiva <= 0.0:
				c.esquiva = true
			var v := Vector3(f.z, 0, -f.x) * (signf(s) if absf(s) > 0.2 else _lado)
			ir.call(-v if absf(s) < 0.6 and fuera.call(v) else v if absf(s) < 1.6 else Vector3.ZERO)
			return
		if _e.estado in [E.TAJO_AVISO, E.TAJO] and lejos < 4.4:
			if Partida.sabe(&"bloquear"):
				c.bloquea = true
				ir.call(n * 0.2)
				return
			ir.call(lado if fuera.call(-n) else (-n + lado * 0.3).normalized())
			return
	if _e.ultima and _tipo == "aprende":
		_duelo(c, ir, n, lejos)
		return
	var meta := Vector3.INF
	if _tipo == "aprende":
		if not is_instance_valid(_va) or _va.rota:
			_va = null
			var mejor := 1e9
			for g in _e.grietas: # la más cercana de las que pueden pillarlo
				if not g.rota and g.global_position.z < CENTRO.z:
					var l := _enfrente(g.global_position).distance_to(h.global_position)
					if l < mejor:
						mejor = l
						_va = g
		if _va:
			meta = _enfrente(_va.global_position)
	else:
		_cambia -= 1.0 / Engine.physics_ticks_per_second
		if _cambia < 0.0:
			_cambia = _azar.randf_range(1.0, 3.0)
			_paseo = CENTRO + Vector3(_azar.randf_range(-9, 9), 0, _azar.randf_range(-1, 5.5))
		meta = _paseo
	if meta != Vector3.INF:
		var q := (meta - h.global_position) * plano
		var v := q.normalized() * minf(1.0, q.length() * 1.5)
		for g in _e.grietas: # rodea el suelo flojo, si lo conoce
			var w := (g.global_position - h.global_position) * plano
			if _tipo == "aprende" and not g.rota and w.length() < 1.9 and v.dot(w) > 0.0 and q.length() > 0.9:
				v = Vector3(w.z, 0, -w.x).normalized() * signf(v.dot(Vector3(w.z, 0, -w.x)) + 0.001)
		if q.length() > 0.12:
			ir.call(v)
