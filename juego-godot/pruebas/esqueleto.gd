extends Node
## El esqueleto encadena tajos, no se cansa porque te cubras y sí si se lo paras justo a tiempo. Mide también
## cuánto cuesta vencerlo machacando, cubriéndose siempre y parando a tiempo. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/esqueleto.tscn

const TOPE := 60.0

var _fallos := 0
var _e: Node
var _h: Heroe


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_esqueleto_%d.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	Juego.azar.seed = 5
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	get_viewport().disable_3d = true
	await _pasos(3)
	Partida.marcar("susurro_cripta")
	_e._poner_zona(&"cripta")
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	for maestro: bool in [false, true]:
		var r := {}
		for modo: String in ["machaca", "cubierto", "a tiempo"]:
			var suma := [0, 0.0, 0.0, 0, 0]
			for i in 6:
				var p: Array = await _pelea(modo, maestro)
				for k in 5:
					suma[k] += p[k]
			r[modo] = suma
			print("  %s, %-8s: vence %d de 6, pierde %.1f corazones, %.0f s; racha más larga %d" % ["maestro" if maestro else "normal ", modo, suma[0], suma[1] / 6.0, suma[2] / 6.0, suma[3]/6])
		_ver("encadena dos tajos", r["cubierto"][3] >= 12)
		_ver("cubrirse sin más no lo cansa a la primera", r["cubierto"][4] == 0)
		_ver("parar a tiempo lo vence", r["a tiempo"][0] == 6)
		_ver("machacar sale caro", r["machaca"][1] / 6.0 >= 2.0)
	print("ESQUELETO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	_fallos += 0 if bien else 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## [vencido, corazones perdidos, segundos, racha de tajos más larga, veces que jadeó tras un solo tajo cubierto]
func _pelea(modo: String, maestro: bool) -> Array:
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.free()
	_h.colocar(Transform3D(Basis(), Juego.zona.punto(0, 12.4) + Vector3.UP * 0.1))
	_h.reponer()
	var c: Esqueleto = Juego.zona.criatura(Esqueleto, 0, 9.5, {"maestro": maestro})
	var hz := float(Engine.physics_ticks_per_second)
	var perdidos := 0.0
	var antes := _h.corazones
	var racha := 0
	var pronto := 0
	var era := &""
	var t := 0.0
	while t < TOPE and is_instance_valid(c) and c.viva():
		var v := (c.global_position - _h.global_position) * Vector3(1, 0, 1)
		var hacia := v.normalized().rotated(Vector3.UP, -Juego.giro) if v.length() > 1.6 else Vector3.ZERO
		var abierta := c.guardia(_h.global_position) == &"golpe" or c._vendida > 0.0
		c._choques = 0 if modo != "machaca" else c._choques # mirar la guardia cuenta como choque
		var cubre := false
		var golpe := false
		match modo:
			"machaca": golpe = int(t * hz) % int(hz * 0.35) == 0
			"cubierto":
				cubre = not abierta
				golpe = abierta and int(t * hz) % int(hz * 0.35) == 0
			"a tiempo": # se cubre una décima antes de que caiga el tajo
				cubre = c.estado == &"aviso" and not c._amago and c.t > 0.5 or c.estado == &"empuja" and c.t > 0.26 or c.estado == &"tajo" and c.t < 0.05
				golpe = not cubre and (abierta or _h.contra > 0.0) and int(t * hz) % int(hz * 0.35) == 0
		_h.rumbo = atan2(v.x, v.z)
		_h.control = {"mueve": Vector2(hacia.x, hacia.z), "golpe": golpe, "esquiva": false, "bloquea": cubre}
		await _pasos(1)
		t += 1.0 / hz
		perdidos += maxi(0, antes - _h.corazones)
		_h.curar(99)
		antes = _h.corazones
		if is_instance_valid(c):
			if c.estado == &"tajo":
				racha = maxi(racha, c._van)
			if modo == "cubierto" and c.estado == &"jadea" and era == &"tajo" and c._descanso == Esqueleto.JADEO_PARADO:
				pronto += 1
			era = c.estado
	var vencido := not is_instance_valid(c) or not c.viva()
	return [int(vencido), perdidos, t, racha, pronto]
