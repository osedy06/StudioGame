extends Node
## Jugadores automáticos contra la Reina Sin Vida, en su sala. Aviso: aquí se ve cómo se la vence. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pelea_reina.tscn -- <machaca|aprende|tantea|quieto> <peleas> <semilla> [dash] [bloquear]
## "machaca" solo pega a la Reina. "aprende" conoce el orden y lee los avisos con reflejos humanos, fallando a veces.
## "tantea" también los lee, pero no conoce el orden: prueba y recuerda. "quieto" no se mueve.
## Con la variable FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada momento de la pelea.

const CENTRO := Vector3(0, 0, -19)

var _azar := RandomNumberGenerator.new()
var _tipo := "aprende"
var _e: Reina
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _t := 0.0
var _lado := 1.0
var _sabe: Array[String] = []        ## el orden que "tantea" va descubriendo
var _mal := {}                       ## puesto -> llamas que ya fallaron ahí
var _va: Pebetero
var _fotos := OS.get_environment("FOTOS")
var _hechas := {}
var _solo := OS.get_environment("SOLO")   ## nombre del único momento que se quiere guardar


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_reina_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Partida.corazones_extra = int(OS.get_environment("EXTRA")) # EXTRA=3: con más corazones, sus golpes fuertes quitan dos
	Sonido.silencio = true
	Calidad.automatico = false
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	await _tick(5)
	for sabe in a.slice(3):
		Partida.habilidades.append(StringName(sabe))
	get_viewport().disable_3d = true
	p._poner_zona(&"cripta")
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	for n: Node3D in Juego.zona.find_children("*", "Node3D", true, false): # el haz que irá apagado durante la pelea
		if Vector2(n.global_position.x, n.global_position.z + 19).length() < 0.6:
			n.visible = false
	_e = Juego.zona.criatura(Reina, 0, -19)
	p.process_mode = PROCESS_MODE_ALWAYS
	await _tick(5)
	var suelo: float = Juego.zona.punto(0, -19).y
	var ganadas := 0
	for n in int(a[1]):
		var s := int(a[2]) + n
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		Juego.modo = Juego.Modo.JUGANDO
		_e.reponer()
		_sabe.clear()
		_mal.clear()
		_va = null
		Juego.heroe.reponer()
		Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(0, -11.8) + Vector3.UP * 0.1))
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
			var nombre: String = Reina.Estado.keys()[_e.estado]
			if _e.estado != previo:
				previo = _e.estado
				usos[nombre] = usos.get(nombre, 0) + 1
			if Juego.heroe.corazones < antes:
				danos[nombre] = danos.get(nombre, 0) + 1
			antes = Juego.heroe.corazones
			var u: Vector3 = _e.global_position - CENTRO
			if not _e.global_position.is_finite() or absf(u.x) > 11.0 or absf(u.z) > 7.0 or absf(u.y - suelo) > 0.3:
				errores += 1
		Juego.heroe.control = {}
		ganadas += int(not _e.viva())
		print("%s %d: %s en %d s, corazones %d, llamas %d, fallos %d, errores %d, daños %s, usos %s" % [_tipo, s, "GANA" if not _e.viva() else "pierde" if not Juego.heroe.vivo else "sin final",
			_t, Juego.heroe.corazones, _e.hechas.size(), _e.fallos, errores, JSON.stringify(danos), JSON.stringify(usos)])
		for i in 900 if _fotos else 30:
			await get_tree().physics_frame
			if _fotos:
				if Juego.modo == Juego.Modo.LEYENDO:
					Juego.modo = Juego.Modo.JUGANDO
				await _foto()
	print("TOTAL %s %s: %d de %s" % [_tipo, " ".join(a.slice(3)), ganadas, a[1]])
	get_tree().quit()


## Una imagen por estado, en su momento más claro.
func _foto() -> void:
	var e: String = Reina.Estado.keys()[_e.estado]
	var k: float = {"MANOS_AVISO": 0.7, "MANOS": 0.3, "TAJO": 0.14, "LAMENTO": 0.36, "SE_VA": 0.15, "TAJO_AVISO": 0.6, "LAMENTO_AVISO": 0.95, "RABIA": 0.7, "HERIDA": 0.1, "DORMIDA": 0.1, "DERROTADA": 3.4, "FLOTA": 0.6}.get(e, 0.8)
	if e == "DERROTADA" and _hechas.has(e):
		e = "DERROTADA_humo"
		k = 5.2
	if e == "FLOTA" and _e.cansada > 0.5:
		e = "FLOTA_cansada"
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


## La llama que toca apagar ahora, según lo que sabe cada jugador.
func _elegir_llama() -> Pebetero:
	var n := _e.hechas.size()
	var quiere := ""
	if _tipo == "aprende":
		quiere = Mundo.actual.orden_reina[n]
	elif n < _sabe.size():
		quiere = _sabe[n]
	else:
		var quedan := _e.pebeteros.filter(func(p: Pebetero) -> bool: return p.encendida and not p.clase in _mal.get(n, []))
		quiere = quedan[_azar.randi_range(0, quedan.size() - 1)].clase if quedan else ""
	for p in _e.pebeteros:
		if p.clase == quiere and p.encendida:
			return p
	return null


var _antes_n := 0
var _antes_f := 0
func _aprender() -> void:
	if _va and _e.fallos > _antes_f:
		_mal[_antes_n] = _mal.get(_antes_n, []) + [_va.clase]
		_va = null
	elif _va and _e.hechas.size() > _antes_n:
		if _sabe.size() < _e.hechas.size():
			_sabe.append(_e.hechas[-1])
		_va = null
	_antes_n = _e.hechas.size()
	_antes_f = _e.fallos


func _jugar() -> void:
	var h := Juego.heroe
	var E := Reina.Estado
	var c := {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false, "corre": true, "bloquea": false}
	var ir := func(v: Vector3) -> void:
		var l := Basis(Vector3.UP, -Juego.giro) * v
		c.mueve = Vector2(l.x, l.z).limit_length(1.0)
	var plano := Vector3(1, 0, 1)
	var d := (_e.global_position - h.global_position) * plano
	var lejos := maxf(0.01, d.length())
	var n := d / lejos
	_aprender()
	if _e.estado != _estado:
		_estado = _e.estado
		if not _estado in [E.TAJO, E.LAMENTO, E.MANOS]:
			_reacciona = 0.17 + _azar.randf() * 0.16
			_plan = _azar.randf() < 0.82
			_lado = 1.0 if _azar.randf() < 0.5 else -1.0
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	h.control = c
	if _tipo == "quieto":
		if _e.estado == E.DORMIDA:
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
		return absf(p.x) > 10.6 or absf(p.z) > 6.8
	if _plan and _reacciona < 0.0:
		# manos: salir del círculo
		for m in get_tree().get_nodes_in_group(&"temporales"):
			if m is ManoMuerta and m._t > 0.25 and m._t < m.espera + 0.2:
				var q: Vector3 = (h.global_position - m.global_position) * plano
				if q.length() < 1.5:
					var v := q.normalized() if q.length() > 0.2 else Vector3(n.z, 0, -n.x) * _lado
					for p in _e.pebeteros: # no salir contra la piedra, sino bordeándola
						var w := (p.global_position - h.global_position) * plano
						if w.length() < 1.7 and v.dot(w.normalized()) > 0.3:
							v = Vector3(w.z, 0, -w.x).normalized() * _lado
					if fuera.call(v):
						v = -v if absf(v.dot(q)) < 0.3 else Vector3(v.z, 0, -v.x)
					ir.call(v)
					return
		var lado := Vector3(n.z, 0, -n.x) * _lado
		if fuera.call(lado):
			lado = -lado
		if _e.estado in [E.LAMENTO_AVISO, E.LAMENTO] and _e._marca and _e.t < 1.4:
			for r in _e._rumbos:
				var f := Vector3(sin(r), 0, cos(r))
				var de_lado: float = (h.global_position - _e.global_position).dot(Vector3(f.z, 0, -f.x))
				if (h.global_position - _e.global_position).dot(f) > 0.0 and absf(de_lado) < 1.45:
					ir.call(Vector3(f.z, 0, -f.x) * (1.0 if de_lado > 0 else -1.0))
					return
		if _e.estado in [E.TAJO_AVISO, E.TAJO] and lejos < 4.2:
			if Partida.sabe(&"dash") and _e._marca and _e.estado == E.TAJO_AVISO and _e.t > _e._aviso * 0.94:
				c.esquiva = h._espera_esquiva <= 0.0
				ir.call(lado)
				return
			if Partida.sabe(&"bloquear"):
				c.bloquea = true
				ir.call(n * 0.2)
				return
			ir.call(lado if fuera.call(-n) else (-n + lado * 0.3).normalized())
			return
	for a in get_tree().get_nodes_in_group(&"almas"):
		var q: Vector3 = (a.global_position - h.global_position) * plano
		if q.length() < 2.6:
			ir.call(q.normalized() * 0.4)
			c.golpe = q.length() < 2.1 and _azar.randf() < 0.2
			return
	if not _e.despierta() or _e.estado in [E.RABIA]:
		ir.call(n if not _e.despierta() else Vector3.ZERO)
		return
	if not _va or not _va.encendida:
		_va = _elegir_llama()
	if _va:
		var q := (_va.global_position - h.global_position) * plano
		var otra := false
		for p in _e.pebeteros: # rodea las que no tocan
			otra = otra or (p != _va and p.global_position.distance_to(h.global_position) < 1.5)
		if q.length() > 1.7:
			ir.call((q.normalized() + Vector3(q.z, 0, -q.x).normalized() * (0.9 if otra else 0.0)).normalized())
		else:
			ir.call(q.normalized() * 0.3)
			c.golpe = _azar.randf() < 0.14 and _e.cansada > 0.0
