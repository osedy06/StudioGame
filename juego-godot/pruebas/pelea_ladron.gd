extends Node
## Jugadores automáticos contra el Ladrón, en su claro del bosque. Aviso: aquí se ve cómo se lo vence. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pelea_ladron.tscn -- <machaca|aprende|pasea|quieto> <peleas> <semilla> [dash] [bloquear]
## Con DUELO=1, el duelo limpio en vez de la pelea: "aprende" se aparta del salto y pega cuando se le clavan las armas.
## "machaca" solo pega. "aprende" esquiva los tajos, se deja robar y pega cuando tiene las manos llenas, con reflejos humanos.
## "esquiva" lo evita todo y pega cuando puede, sin entender nada. "quieto" no se mueve.
## Con la variable FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada momento de la pelea.

const CENTRO := Vector3(56, 0, 90)

var _azar := RandomNumberGenerator.new()
var _tipo := "aprende"
var _e: Ladron
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _t := 0.0
var _lado := 1.0
var _fotos := OS.get_environment("FOTOS")
var _hechas := {}
var _solo := OS.get_environment("SOLO")   ## nombre del único momento que se quiere guardar


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_ladron_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.marcar("ladron_visto")
	Sonido.silencio = true
	Calidad.automatico = false
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	await _tick(5)
	for sabe in a.slice(3):
		Partida.habilidades.append(StringName(sabe))
	get_viewport().disable_3d = true
	p._poner_zona(&"bosque")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	_e = Juego.zona.criatura(Ladron, 56, 90)
	p.process_mode = PROCESS_MODE_ALWAYS
	await _tick(5)
	var suelo: float = Juego.zona.punto(56, 90).y
	var ganadas := 0
	for n in int(a[1]):
		var s := int(a[2]) + n
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		Juego.modo = Juego.Modo.JUGANDO
		_e.reponer()
		_e.collision_layer = Capas.CRIATURA
		Juego.heroe.reponer()
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(56, 93.0) + Vector3.UP * 0.1))
		await _tick(3)
		if OS.get_environment("DUELO"):
			_e.retar()
		_t = 0.0
		var danos := {}
		var errores := 0
		var antes: int = Juego.heroe.corazones
		var previo := -1
		var usos := {}
		while _t < 150.0 and Juego.heroe.vivo and _e.viva() and (not OS.get_environment("DUELO") or _e.duelo):
			_jugar()
			await get_tree().physics_frame
			_t += 1.0 / Engine.physics_ticks_per_second
			if _fotos: # para las imágenes hay que llegar al final
				Juego.heroe.corazones = maxi(Juego.heroe.corazones, 3)
				await _foto()
			var nombre: String = Ladron.Estado.keys()[_e.estado]
			if _e.estado != previo:
				previo = _e.estado
				usos[nombre] = usos.get(nombre, 0) + 1
			if Juego.heroe.corazones < antes:
				danos[nombre] = danos.get(nombre, 0) + 1
			antes = Juego.heroe.corazones
			var u: Vector3 = _e.global_position - CENTRO
			if not _e.global_position.is_finite() or absf(u.x) > 9.6 or absf(u.z) > 6.4 or u.y < suelo - 0.6 or u.y > suelo + (3.0 if _e.duelo else 0.6):
				errores += 1
		Juego.heroe.control = {}
		if not _e.viva() or not Juego.heroe.vivo:
			await _tick(200)
		if not Juego.heroe.vivo:
			_e.reponer()
		if Juego.heroe.desarmado or not Partida.robado.is_empty() or Juego.modo == Juego.Modo.PAUSA:
			errores += 1000
		ganadas += int(not _e.viva())
		print("%s %d: %s en %d s, corazones %d, caidas %d, errores %d, daños %s, usos %s" % [_tipo, s, "GANA" if not _e.viva() else "pierde" if not Juego.heroe.vivo else "sin final",
			_t, Juego.heroe.corazones, _e.caidas, errores, JSON.stringify(danos), JSON.stringify(usos)])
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
	var e: String = Ladron.Estado.keys()[_e.estado]
	var k: float = {"RONDA": 0.3, "ATRAPA": 0.2, "ROBO_AVISO": 0.7, "ROBO": 0.2, "RISA": 0.3, "TAJOS": 0.5, "GIRO": 0.4, "HUYE": 0.35, "GUARDA": 0.45, "CAE": 1.0, "REMATE": 0.22, "CLAVADO": 0.4, "DERROTADO": 2.0}.get(e, 0.3)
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


func _jugar() -> void:
	var h := Juego.heroe
	var E := Ladron.Estado
	var c := {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": true, "bloquea": false}
	var ir := func(v: Vector3) -> void:
		var l := Basis(Vector3.UP, -Juego.giro) * v
		c.mueve = Vector2(l.x, l.z).limit_length(1.0)
	var d := (_e.global_position - h.global_position) * Vector3(1, 0, 1)
	var lejos := maxf(0.01, d.length())
	var n := d / lejos
	if _e.estado != _estado:
		_estado = _e.estado
		if not _estado in [E.TAJOS, E.GIRO, E.ROBO]:
			_reacciona = 0.17 + _azar.randf() * 0.16
			_plan = _azar.randf() < 0.85
			_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	h.control = c
	if OS.get_environment("MIRA") and _e.estado == E.ROBO and _e.t > 0.25 and _e.t < 0.27:
		print("robo lejos %.2f heroe %s ladron %s invul %.2f paseo %s" % [lejos, h.global_position, _e.global_position, h.invulnerable, Juego.paseo])
	if _tipo == "quieto":
		if _e.estado == E.QUIETO:
			ir.call(n)
			c.golpe = lejos < 2.0 and _azar.randf() < 0.05
		return
	var pega := func(v: float) -> void:
		if lejos > 1.6:
			ir.call(n)
		if lejos < 2.0 and _azar.randf() < v:
			c.golpe = true
	if _e.duelo and _e.estado == E.CLAVADO and _tipo != "machaca":
		if _reacciona < 0.0:
			pega.call(0.2)
		return
	if _e.duelo and _e.estado == E.REMATE and _plan and _reacciona < 0.0 and _tipo != "machaca":
		var f := (h.global_position - _e._salto_a) * Vector3(1, 0, 1)
		if f.length() < 2.4:
			ir.call(f.normalized() if f.length() > 0.2 else Vector3(n.z, 0, -n.x) * _lado)
			c.esquiva = Partida.sabe(&"dash") and h._espera_esquiva <= 0.0
		return
	if _tipo == "machaca" or _e.estado == E.QUIETO:
		pega.call(0.09)
		return
	if _plan and _reacciona < 0.0:
		var lado := Vector3(n.z, 0, -n.x) * _lado
		if ((h.global_position + lado * 2.0 - CENTRO) / Vector3(9, 1, 5.8)).length() > 1.0:
			lado = -lado
		if _e.estado in [E.TAJOS_AVISO, E.TAJOS, E.GIRO_AVISO, E.GIRO] and lejos < 4.6:
			ir.call((-n + lado * 0.6).normalized())
			return
		if _tipo == "esquiva" and _e.estado in [E.ROBO_AVISO, E.ROBO] and lejos < 6.0:
			ir.call(lado)
			return
	if _tipo == "esquiva":
		pega.call(0.06)
		return
	if _e.libres() == 0 and _e.estado in [E.HUYE, E.QUIEBRO]: # le corta el paso
		var f := _e.global_position + _e._v * minf(0.5, lejos / 9.0) - h.global_position
		ir.call(Vector3(f.x, 0, f.z).normalized())
		c.golpe = lejos < 1.75 and _azar.randf() < 0.12
		return
	if _e.estado in [E.ROBO_AVISO, E.ROBO]:
		return
	ir.call(n * signf(lejos - 4.0) * 0.6 if absf(lejos - 4.0) > 0.4 else Vector3.ZERO)
