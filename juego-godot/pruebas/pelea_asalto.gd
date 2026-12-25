extends Node
## Jugadores automáticos contra los mini jefes que atacan Robleda. Aviso: aquí se ve cómo se los vence. Uso:
## godot --headless --fixed-fps 60 --path . res://pruebas/pelea_asalto.tscn -- <madre|manada|apagaluces> <machaca|sabe> <peleas> <semilla> [sitio]
## "machaca" va a por lo que tiene más cerca y pega. "sabe" conoce el truco y se aparta de los ataques, con reflejos humanos.
## Con VIVIDOS=1 no es el primer ataque y vienen acompañantes.
## Con FOTOS=<carpeta> (y sin --headless) guarda una imagen de cada momento.

var _tipo := ""
var _como := ""
var _fotos := OS.get_environment("FOTOS")
var _hechas := {}
var _reacciona := 0.0
var _antes := &""


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	_como = a[1]
	Sonido.silencio = true
	Calidad.automatico = false
	Partida.ruta = "user://partida_asalto_%s.json" % OS.get_process_id()
	Partida.nueva("Prueba", 0)
	var e: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(e)
	get_viewport().disable_3d = true
	var ganadas := 0
	var suma := 0.0
	for n in int(a[2]):
		var s := int(a[3]) + n
		Partida.nueva("Prueba", 0)
		Partida.corazones_extra = int(OS.get_environment("EXTRA"))
		Partida.hora = 0.63 if _tipo == "apagaluces" else 0.2
		e._poner_zona(&"robleda")
		Juego.zona._bestia.free()
		Juego.zona._bestia = null
		var asaltos: Asaltos = e.find_children("*", "Asaltos", true, false)[0]
		var sitio: String = a[4] if a.size() > 4 else Asaltos.SITIOS.keys()[s % 4]
		var en: Vector2 = Asaltos.SITIOS[sitio].en
		var fuera: Vector2 = (en - Asaltos.SITIOS[sitio].pared).normalized()
		var pie := en + fuera * 3.5 - fuera.orthogonal()   # delante de la fachada, mire a donde mire
		e._colocar(Transform3D(Basis(), Juego.zona.punto(pie.x, pie.y) + Vector3.UP * 0.1))
		e._entrar()
		if _fotos:
			e.hud.get_node("Portada").visible = false
		Juego.azar.seed = s * 7919
		await _tick(10)
		if OS.get_environment("VIVIDOS"): # ya ha habido ataques antes: este trae compañía
			Asaltos.al_dia().historia = {"salvada": int(OS.get_environment("VIVIDOS"))}
		asaltos.empezar(_tipo, sitio)
		var b := asaltos.bicho
		var t := 0.0
		var errores := 0
		var suelo := b.global_position.y
		while t < 150.0 and Juego.heroe.vivo and is_instance_valid(b) and b.viva() and b.estado != &"marcha":
			_jugar(b)
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			if _fotos:
				Juego.heroe.corazones = maxi(Juego.heroe.corazones, 3)
				await _foto(b)
			if is_instance_valid(b) and (not b.global_position.is_finite() or absf(b.global_position.y - suelo) > 4.0):
				errores += 1
		Juego.heroe.control = {}
		var gana := Juego.heroe.vivo and (not is_instance_valid(b) or not b.viva())
		ganadas += int(gana)
		suma += t
		print("%s %s %d en %s: %s en %d s, corazones %d, vida %.1f, errores %d" % [_tipo, _como, s, sitio, "GANA" if gana else "pierde" if not Juego.heroe.vivo else "sin final", t, Juego.heroe.corazones, b.vida if is_instance_valid(b) else -1.0, errores])
		await _tick(10)
	print("TOTAL %s %s: %d de %s, media %d s" % [_tipo, _como, ganadas, a[2], suma / int(a[2])])
	get_tree().quit()


func _tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _manda(dir: Vector3, golpe := false, corre := true) -> void:
	var v := Vector2(dir.x, dir.z).rotated(Juego.giro) if dir.length() > 0.1 else Vector2.ZERO
	Juego.heroe.control = {"mueve": v.limit_length(1.0), "golpe": golpe, "esquiva": false, "corre": corre}


func _plano(v: Vector3) -> Vector3:
	return v * Vector3(1, 0, 1)


## Va hacia algo y le pega cuando llega.
func _pega(c: Criatura) -> void:
	var d := _plano(c.global_position - Juego.heroe.global_position)
	if d.length() - c.radio < 1.5:
		Juego.heroe.rumbo = atan2(d.x, d.z)
		_manda(d.normalized() * 0.15, Engine.get_physics_frames() % 14 == 0)
	else:
		_manda(d.normalized())


func _jugar(b: MiniJefe) -> void:
	var h := Juego.heroe
	if b.estado != _antes:
		_antes = b.estado
		_reacciona = Juego.uno_de(0.16, 0.34)
	_reacciona -= 1.0 / Engine.physics_ticks_per_second
	if _como == "machaca":
		var cerca: Criatura = b
		for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
			if c.viva() and c.global_position.distance_to(h.global_position) < cerca.global_position.distance_to(h.global_position):
				if not c is Madre.Cria: # va a por la grande
					cerca = c
		_pega(cerca)
		return
	var d := _plano(b.global_position - h.global_position)
	if b is Madre:
		var cria: Criatura = null
		for c in b.crias:
			if is_instance_valid(c) and c.viva() and (not cria or c.global_position.distance_to(h.global_position) < cria.global_position.distance_to(h.global_position)):
				cria = c
		if _reacciona <= 0.0 and b.estado in [&"encoge", &"salta"] and d.length() < 6.5 and not cria:
			_manda(-d.normalized().rotated(Vector3.UP, 0.7))
		elif cria:
			_pega(cria)
		else:
			_pega(b)
	elif b is Manada:
		var ataca: Bicho = null
		for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
			if (c is Manada or c is Manada.OtraManada) and c.viva() and c.estado in [&"aviso", &"carga"] and c.t > 0.25:
				ataca = c
		if ataca:
			_manda(_plano(ataca.hacia_heroe()).rotated(Vector3.UP, PI / 2))
		else:
			_pega(b)
	elif b is Apagaluces:
		if b.estado in [&"caida", &"asedia"]:
			_pega(b)
		else:
			var f := Apagaluces.farol_cerca(h.global_position, 40.0)
			if not f:
				_manda(Vector3.ZERO)
				return
			var va := _plano(f.global_position + Vector3(0, 0, 1.2) - h.global_position)
			if b.estado == &"pica" and _reacciona <= 0.0:
				_manda(b.hacia_heroe().rotated(Vector3.UP, PI / 2))
			else:
				_manda(va.normalized() if va.length() > 0.8 else Vector3.ZERO)


## Una imagen por estado.
func _foto(b: MiniJefe) -> void:
	if not is_instance_valid(b):
		return
	var e := String(b.estado)
	if b is Madre and b._sueltas() > 0:
		e += "_crias"
	if b is Manada and b._astuto:
		e += "_astuto"
	if _hechas.has(e) or b.t < {"asedia": 1.4, "caida": 0.5, "aviso": 0.5, "salta": 0.3, "pica": 0.3, "llega": 0.4}.get(String(b.estado), 0.35):
		return
	_hechas[e] = true
	get_tree().paused = true
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_fotos, _tipo, e], 0.92)
	get_viewport().disable_3d = true
	get_tree().paused = false
