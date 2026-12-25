extends Node
## El Paso del Vértigo: se pasa solo con el salto de siempre, caerse cuesta lo justo, nunca mata y se puede dejar.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/reto_saltos.tscn [-- pasar]   (sin nada, las reglas; con "pasar", jugadores automáticos)

var _fallos := 0
var _h: Heroe
var _r: RetoSaltos
var _cuenta := 0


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
		r.t = AjustesReto.leer().roca_cada - float(a[5]) - 0.1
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
	_poner(Vector3(74.2, 4.55, 58.5))
	await _cuadros(10)
	_h.corazones = 3
	_poner(Vector3(76.0, 3.4, 58.5))
	await _cuadros(120)
	_ver("caerse quita un corazón y se repite desde el último descanso", _h.corazones == 2 and _h.global_position.distance_to(Vector3(74.2, 4.5, 58.5)) < 0.6)
	_h.corazones = 1
	_poner(Vector3(76.0, 3.4, 58.5))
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
	for d in 2:
		_poner(_r.descansos[d + 1].punto + Vector3.UP * 0.05)
		await _cuadros(10)
		for c in get_tree().get_nodes_in_group(&"interactivos"):
			if c is RetoSaltos.Cuerda and c.disponible(_h):
				c.usar()
		await _cuadros(60)
		_ver("la cuerda del descanso %d devuelve a la entrada" % (d + 1), _h.global_position.distance_to(RetoSaltos.ENTRADA) < 0.6)
	# el cofre del final
	_poner(Vector3(96.8, 4.85, 59.8))
	await _cuadros(20)
	var extra := Partida.corazones_extra
	for c in get_tree().get_nodes_in_group(&"interactivos"):
		if c is Cosas.Cofre and c.id == "vertigo2":
			_ver("el cofre queda a mano", c.disponible(_h))
			c.usar()
	_ver("da un corazón y plata", Partida.corazones_extra == extra + 1 and Partida.materiales.plata >= 4)


## Jugadores automáticos. El que calcula ve venir todo; los torpes calculan igual, pero dudan y no saltan justo en el borde.
func _pasar() -> void:
	for torpe: float in ([0.0, 0.5, 1.0] if not "loco" in OS.get_cmdline_user_args() else [-1.0]):
		var n := 5
		var bien := 0
		var antes := _r.caidas
		_golpes = 0
		_lleva.clear()
		for intento in n:
			_azar.seed = intento * 31 + 7
			_h.corazones = _h.maximo()
			_poner(RetoSaltos.ENTRADA)
			await _cuadros(60 + intento * 37)
			bien += int(await _cruzar(torpe))
		print("    torpeza %.1f: llega %d de %d (en 60 s), %.1f caídas por intento; se cae en %s" % [torpe, bien, n, float(_r.caidas - antes) / n, _lleva])
		if torpe == 0.0:
			_ver("se puede pasar solo con el salto", bien >= 4)
		elif torpe < 0.0:
			_ver("a lo loco se cae muchas veces", _r.caidas - antes >= n * 8)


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


const VUELO := 0.56
var _azar := RandomNumberGenerator.new()
var _golpes := 0
var _lleva := {}


func _cruzar(torpe: float) -> bool:
	var i := 0
	var duda := 0.0
	var visto := 0.0
	var falla := 0.0
	var lleva := 0.0
	var previo := -1
	_cuenta = _r.caidas
	for cuadro in 120 * 60:
		await get_tree().physics_frame
		if Juego.modo != Juego.Modo.JUGANDO:
			_manda(Vector2.ZERO)
			previo = -1
			continue
		var p := _h.global_position
		if _h.corazones < 3:
			_h.corazones = _h.maximo() # solo interesa contar caídas
		if _r.caidas > _cuenta:
			_cuenta = _r.caidas
			_lleva[i] = _lleva.get(i, 0) + 1
		if p.x > 96.05 and _h.is_on_floor():
			return true
		if not _h.is_on_floor():
			var va := _meta(i) - p
			_manda(Vector2(va.x, va.z).limit_length(1.0) if Vector2(va.x, va.z).length() > 0.15 else Vector2.ZERO)
			continue
		i = 0
		for n in _r.pasos.size():
			if _en(_r.pasos[n]):
				i = n + 1
		if i != previo:
			previo = i
			lleva = 0.0
			duda = _azar.randf_range(0.0, 0.3) * maxf(torpe, 0.0) # lo que tarda en saltar desde que lo ve claro
			visto = 0.0
			falla = _azar.randf_range(-0.5, 0.25) * maxf(torpe, 0.0)
		lleva += 1.0 / 120.0
		var aqui := _r.pasos[i - 1] if i > 0 else null
		var borde := 57.0 if i == 0 else _borde(aqui)
		var va := _meta(i) - p
		var dir := Vector2(va.x, va.z).normalized()
		if visto > 0.0 or _sale(i, 0.05):
			visto += 1.0 / 120.0
		if torpe >= 0.0 and visto <= duda and lleva < _aguanta(aqui):
			var sitio := Vector3(borde - 0.4, 0, 58.5) if i == 0 else Vector3(borde - 0.35, 0, aqui.global_position.z)
			if aqui is RetoSaltos.Montacargas:
				for r in _r.rocas:
					if r.sobre == aqui:
						sitio.z -= r._lado * 1.05
			var q := Vector2(sitio.x - p.x, sitio.z - p.z)
			_manda(q.limit_length(1.0) * 0.8 if q.length() > 0.12 else Vector2.ZERO)
			continue
		_manda(dir, p.x > borde - 0.1 + falla)
	return false


## Segundos que se puede quedar ahí.
func _aguanta(n: Node3D) -> float:
	if n is RetoSaltos.Tabla:
		return AjustesReto.leer().tabla_aguanta - 0.12
	for r in _r.rocas:
		if r.sobre == n and not n is RetoSaltos.Montacargas and r.falta() < 0.35:
			return 0.0
	return 99.0


func _borde(n: Node3D) -> float:
	return n.global_position.x + _medio(n)


func _medio(n: Node3D) -> float:
	return RetoSaltos.Tabla.LADO / 2 if n is RetoSaltos.Tabla else n.tam.x / 2 if n is RetoSaltos.Montacargas else (n as Bloque).tamano.x / 2


func _meta(i: int) -> Vector3:
	return _r.pasos[i].global_position if i < _r.pasos.size() else Vector3(96.8, 4.8, 58.5)


func _sitio(i: int, dentro_de: float) -> Vector3:
	return _r.pasos[i].sitio(dentro_de) if i < _r.pasos.size() and _r.pasos[i] is RetoSaltos.Montacargas else _meta(i)


## ¿Sale bien saltar hacia el paso i dentro de "t" segundos, contando con lo que venga después hasta poder parar?
func _sale(i: int, t: float) -> bool:
	var llega := t + VUELO
	var a := _sitio(i, llega)
	if i > 0:
		var de := _sitio(i - 1, t)
		var hueco := a.x - (_medio(_r.pasos[i]) if i < _r.pasos.size() else 0.8) - de.x - _medio(_r.pasos[i - 1])
		if hueco > 2.75 or a.y - de.y > 0.5 or a.y - de.y < -1.6:
			return false
	for k in _r.troncos:
		if k.antes_de == i:
			for q: float in [0.1, 0.2, 0.3, 0.4]:
				if absf(k.sitio(t + q).z - 58.3) < 1.45:
					return false
	if i >= _r.pasos.size():
		return true
	var n := _r.pasos[i]
	if n is RetoSaltos.Montacargas and n.va.x != 0.0:
		return true
	var hasta := 1.3
	if n is RetoSaltos.Tabla:
		if not n.firme():
			return false
		hasta = AjustesReto.leer().tabla_aguanta - 0.15
	else:
		var con_roca := false
		for r in _r.rocas:
			if r.sobre == n:
				con_roca = true
				var f := r.falta()
				while f < llega - 0.1:
					f += AjustesReto.leer().roca_cada
				hasta = f - llega - 0.12
		if not con_roca and n is Bloque:
			return true
	var d := 0.08
	while d < hasta:
		if _sale(i + 1, llega + d):
			return true
		d += 0.08
	return false


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1
