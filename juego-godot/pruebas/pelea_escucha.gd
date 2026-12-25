extends Node
## Jugadores automáticos contra El Que Escucha, en su claro. Aviso: aquí se ve cómo se le vence. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pelea_escucha.tscn -- <machaca|aprende|tantea|quieto> <peleas> <semilla> [dash] [bloquear]
## "machaca" solo pega. "aprende" ya sabe qué campanas sirven y lee los avisos con reflejos humanos, fallando a veces.
## "tantea" también los lee, pero prueba las campanas al azar. "quieto" no se mueve: mide si la bestia lo encuentra.
## Con la variable FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada momento de la pelea.

var _azar := RandomNumberGenerator.new()
var _tipo := "aprende"
var _e: Escucha
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _t := 0.0
var _va: Campana
var _lado := 1.0
var _fotos := OS.get_environment("FOTOS")
var _hechas := {}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_escucha_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.corazones_extra = int(OS.get_environment("EXTRA")) # EXTRA=3: con más corazones, sus golpes fuertes quitan dos
	Sonido.silencio = true
	Calidad.automatico = false
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	await _tick(5)
	for sabe in a.slice(3):
		Partida.habilidades.append(StringName(sabe))
	Partida.hora = 0.3
	get_viewport().disable_3d = true
	p._poner_zona(&"bosque")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	_e = Juego.zona.criatura(Escucha, 50, 12, {"rocas": Juego.zona._rocas})
	p.process_mode = PROCESS_MODE_ALWAYS
	await _tick(5)
	var ganadas := 0
	for n in int(a[1]):
		var s := int(a[2]) + n
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		Juego.modo = Juego.Modo.JUGANDO
		_e.reponer()
		Juego.heroe.reponer()
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(44, 15.5) + Vector3.UP * 0.1))
		await _tick(3)
		_t = 0.0
		var danos := {}
		var caidas := 0
		var errores := 0
		var antes: int = Juego.heroe.corazones
		var previo := -1
		var usos := {}
		while _t < 240.0 and Juego.heroe.vivo and _e.viva():
			_jugar()
			await get_tree().physics_frame
			_t += 1.0 / Engine.physics_ticks_per_second
			if _fotos:
				await _foto()
			var nombre: String = Escucha.Estado.keys()[_e.estado]
			if _e.estado != previo:
				previo = _e.estado
				usos[nombre] = usos.get(nombre, 0) + 1
				caidas += int(_e.estado == Escucha.Estado.ATURDIDA)
			if Juego.heroe.corazones < antes:
				danos[nombre] = danos.get(nombre, 0) + 1
			antes = Juego.heroe.corazones
			var u: Vector3 = (_e.global_position - Juego.zona.punto(50, 12)) * Vector3(1, 0, 1)
			if not _e.global_position.is_finite() or Vector2(u.x / 13.0, u.z / 8.6).length() > 1.05 or _e.global_position.y < 4.2 or _e.global_position.y > 9.4:
				errores += 1
		Juego.heroe.control = {}
		ganadas += int(not _e.viva())
		print("%s %d: %s en %d s, corazones %d, vida %.1f, caídas %d, errores %d, daños %s, usos %s" % [_tipo, s, "GANA" if not _e.viva() else "pierde" if not Juego.heroe.vivo else "sin final",
			_t, Juego.heroe.corazones, _e.vida, caidas, errores, JSON.stringify(danos), JSON.stringify(usos)])
		await _tick(30)
	print("TOTAL %s %s: %d de %s" % [_tipo, " ".join(a.slice(3)), ganadas, a[1]])
	get_tree().quit()


## Una imagen por estado, en su momento más claro.
func _foto() -> void:
	var e: String = Escucha.Estado.keys()[_e.estado] + ("_campana" if _e._campana else "")
	var k: float = {"ZARPAZO": 0.2, "GOLPE": 0.22, "CHOQUE": 0.15, "CARGA": 0.35, "CARGA_campana": 0.35, "DORMIDA": 0.1, "ZARPA_AVISO": 0.6, "GOLPE_AVISO": 0.75, "CARGA_AVISO": 0.75, "DERROTADA": 0.0}.get(e, 0.8)
	if _hechas.has(e) or _e.t < k:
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


func _jugar() -> void:
	var h := Juego.heroe
	var E := Escucha.Estado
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
		if not _estado in [E.CARGA, E.ZARPAZO, E.GOLPE]:
			_reacciona = 0.17 + _azar.randf() * 0.16
			_plan = _azar.randf() < 0.82
			_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	if _tipo == "quieto":
		if _e.estado == E.DORMIDA:
			ir.call(n)
		h.control = c
		return
	if _tipo == "machaca" or _e.abierta():
		if lejos > 2.4:
			ir.call(n)
		elif _azar.randf() < (0.09 if _tipo == "machaca" else 0.14):
			c.golpe = true
		h.control = c
		return
	for o in get_tree().get_nodes_in_group(&"temporales"): # la onda, de un salto
		if o is OndaSuelo and _plan and h.is_on_floor():
			var falta: float = (o.global_position - h.global_position).length() - (0.5 + o._t * o.velocidad)
			if falta > 0.3 and falta < 1.6:
				c.salta = true
	if h.is_on_floor() and h._moviendo and Vector2(h.velocity.x, h.velocity.z).length() < 1.5: # una roca delante
		c.salta = true
	var ataca := _e.estado in [E.ZARPA_AVISO, E.ZARPAZO, E.GOLPE_AVISO, E.GOLPE, E.CARGA_AVISO, E.CARGA, E.RUGE, E.SALTO, E.ENCIMA, E.CAE]
	if ataca and _reacciona < 0.0 and _plan and (lejos < 5.5 or _e.estado in [E.CARGA_AVISO, E.CARGA] or (_e.estado == E.SALTO and h.global_position.distance_to(_e._salto_a) < 3.0)):
		var lado := Vector3(n.z, 0, -n.x) * _lado
		if ((h.global_position + lado * 3.0 - Vector3(50, 0, 12)) * plano).length() > 9.0:
			lado = -lado
		var justo: bool = (_e.estado == E.ZARPA_AVISO and _e._marca and _e.t > _e._aviso * 0.95 and lejos < 4.5) or (_e.estado == E.GOLPE_AVISO and _e.t > _e._aviso * 0.95 and lejos < 5.0) or (_e.estado == E.CARGA and lejos < 4.5)
		if Partida.sabe(&"dash") and justo:
			c.esquiva = h._espera_esquiva <= 0.0
			ir.call(lado)
		elif Partida.sabe(&"bloquear") and _e.estado in [E.ZARPA_AVISO, E.ZARPAZO] and lejos < 4.0:
			c.bloquea = true
			ir.call(n * 0.2)
		elif _e.estado in [E.CARGA_AVISO, E.CARGA]:
			ir.call(lado)
		else:
			ir.call(-n if ((h.global_position - n * 3.0 - Vector3(50, 0, 12)) * plano).length() < 9.0 else (lado - n * 0.4).normalized())
		h.control = c
		return
	# ir a por una campana
	if not is_instance_valid(_va) or _e._vibran.get(_va, 0.0) > 0.0:
		_va = null
		var mejor := 1e9
		for q: Campana in get_tree().get_nodes_in_group(&"campanas"):
			if _e._vibran.get(q, 0.0) > 0.0 or (_tipo == "aprende" and (not q.clase in Mundo.actual.campanas_buenas or (q == _e._ultima_campana and _e.furia >= _e.ajustes.furia_escarmienta))):
				continue
			var nota := q.global_position.distance_to(h.global_position) if _tipo == "aprende" else _azar.randf()
			if nota < mejor:
				mejor = nota
				_va = q
	if _va:
		var frente := _va.global_position + Vector3(0, 0, 1.4)
		var m := (frente - h.global_position) * plano
		if m.length() > 0.5:
			ir.call(m.normalized())
			c.corre = m.length() > 2.0 # el último tramo, despacio
		else:
			ir.call(((_va.global_position - h.global_position) * plano).normalized() * 0.3)
			c.golpe = _azar.randf() < 0.12
	elif lejos < 5.0:
		ir.call(-n)
	h.control = c
