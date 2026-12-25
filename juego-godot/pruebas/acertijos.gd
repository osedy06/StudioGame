extends Node
## Juega de verdad los laberintos y acertijos de una vida: anda, pisa, empuja, gira, golpea y se equivoca aposta.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/acertijos.tscn -- <vida> [jardin|salas]

var _fallos := 0
var _e: Node
var _h: Heroe


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Sonido.silencio = true
	Partida.ruta = "user://partida_acertijos_%s.json" % "_".join(a)
	Partida.nueva("Prueba", 0)
	Partida.vida = int(a[0]) if a.size() > 0 else 0
	Partida.hora = 0.2
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(3)
	Juego.modo = Juego.Modo.JUGANDO
	_h = Juego.heroe
	if a.size() < 2 or a[1] == "jardin":
		await _jardin()
	if a.size() < 2 or a[1] == "salas":
		await _salas()
	print("ACERTIJOS ", a, ": ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


# ---- Jardín ---------------------------------------------------------------------------------------------------

func _jardin() -> void:
	Partida.marcar("susurro_bosque") # aquí nadie interrumpe
	await _viajar(&"bosque", &"robleda")
	_quitar_criaturas()
	_poner(40, 96)
	await _andar_hasta_zona(Vector2(0, 1), &"jardin")
	_ver("del bosque se baja al jardín", _e.zona_actual == &"jardin")
	var z: Jardin = Juego.zona
	var puerta := Jardin.celda(Enigmas.PUERTA_SETOS)
	await _ir(puerta.x, 3)
	await _ir(puerta.x, 12.5, 2.0)
	_ver("la verja no deja pasar", _h.global_position.z < 10.6)
	await _ir(puerta.x, 6)
	var g: Piezas.Guardian = z.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Piezas.Guardian)[0]
	await _ir(g.global_position.x - 1.6, g.global_position.z + 0.6)
	_ver("la estatua se puede tocar", g.disponible(_h))
	g.usar()
	await _contestar(Enigmas.preguntas(Partida.vida, 0)[0], false)
	_ver("si se falla, se calla", g._callada and not Partida.bandera("verja_jardin"))
	g.usar()
	await _segundos(0.3)
	await _cerrar_charla()
	await _ir(puerta.x, 3)
	await _ir(puerta.x, -3.5)
	await _ir(puerta.x, 3)
	_ver("al alejarse vuelve a preguntar", not g._callada)
	g.usar()
	for p: Dictionary in Enigmas.preguntas(Partida.vida, 1):
		await _contestar(p, true)
	await _segundos(0.5)
	_ver("con las respuestas buenas abre la verja", Partida.bandera("verja_jardin"))
	await _segundos(1.5)
	# --- el laberinto
	await _ir(puerta.x, 6)
	var ruta: Array = z._d.ruta
	await _ir(puerta.x, puerta.y)
	for i in range(1, ruta.size()):
		var antes: Array = ruta[i - 1]
		var ahora: Array = ruta[i]
		if ahora[0] == antes[0]:
			await _segundos(0.9)
			_ver("la losa cambia los setos (paso %d)" % i, z._estado == ahora[1])
			continue
		var pisa: bool = i + 1 < ruta.size() and ruta[i + 1][0] == ahora[0]
		await _a_celda(z, ruta, i, pisa)
		if z._estado != (1 - ahora[1] if pisa else ahora[1]):
			_ver("solo pisa las losas que quiere (paso %d)" % i, false)
			return
	var meta := Jardin.celda(z._d.meta)
	await _ir(meta.x, 48.5)
	await _segundos(0.6)
	_ver("se sale del laberinto (%s)" % _h.global_position, Enigmas.resuelto("jardin") and _h.global_position.z > 47.8)
	await _ir(24, 48.5)
	await _ir(24, 53.4)
	var v := Partida.corazones_extra
	await _usar("Abrir")
	_ver("el cofre del fondo se abre", Partida.corazones_extra == v + 1)
	await _ir(33.4, 54)
	await _usar("Mover la palanca")
	await _segundos(1.8)
	for p: Vector2 in [Vector2(Jardin.VUELTA, 54), Vector2(Jardin.VUELTA, 4), Vector2(puerta.x, 3.5)]:
		await _ir(p.x, p.y, 14.0)
	_ver("el pasillo lleva de vuelta a la entrada", _h.global_position.distance_to(Vector3(puerta.x, 0, 3.5)) < 1.0)
	await _andar_hasta_zona(Vector2(0, -1), &"bosque")
	_ver("se vuelve al bosque", _e.zona_actual == &"bosque")
	Partida.vida += 1
	Mundo.crear(Partida.vida)
	await _viajar(&"jardin", &"bosque")
	_ver("en otra vida sigue resuelto", Juego.zona._setos.all(func(s: Piezas.Seto) -> bool: return not s.fuera))
	Partida.vida -= 1
	Mundo.crear(Partida.vida)


## Va a la siguiente celda de la ruta. Si tiene losa y no quiere pisarla, la bordea.
func _a_celda(z: Jardin, ruta: Array, i: int, pisa: bool) -> void:
	var c: Vector2i = ruta[i][0]
	var m := Jardin.celda(c)
	if pisa or not c in z._d.losas or i + 1 >= ruta.size():
		if c in z._d.losas and not pisa:
			return
		await _ir(m.x, m.y)
		return
	var d1 := Vector2(ruta[i - 1][0] - c)
	var d2 := Vector2(ruta[i + 1][0] - c)
	if d1 == -d2:
		var p := Vector2(d1.y, d1.x) * 1.02
		await _ir((m + d1 * 1.6 + p).x, (m + d1 * 1.6 + p).y)
		await _ir((m + d2 * 1.6 + p).x, (m + d2 * 1.6 + p).y)
	else:
		for q: Vector2 in [d1 * 1.6 + d2 * 1.02, (d1 + d2) * 1.02, d2 * 1.6 + d1 * 1.02]:
			await _ir((m + q).x, (m + q).y)


func _contestar(p: Dictionary, bien: bool) -> void:
	await _segundos(0.3)
	var b: Array = _e.hud.paneles.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return not x.is_queued_for_deletion() and x.text in p.opciones and (x.text == p.buena) == bien)
	if b.is_empty():
		_ver("sale la pregunta «%s»" % p.texto, false)
		return
	b[0].pressed.emit()
	await _segundos(0.3)


# ---- Salas -----------------------------------------------------------------------------------------------------

func _salas() -> void:
	Partida.marcar("susurro_cripta")
	await _viajar(&"cripta", &"inicio")
	_quitar_criaturas()
	_poner(-22.5, -3.2)
	await _segundos(0.4)
	await _usar("Mirar dentro del ataúd")
	await _segundos(1.5)
	_ver("de la cripta se baja a las salas", _e.zona_actual == &"salas")
	var z: Salas = Juego.zona
	await _ir(0, 4)
	await _ir(0, -9, 3.0)
	_ver("la verja del patio está cerrada", _h.global_position.z > -8.0)
	await _losas(_pieza("SueloQueCede"))
	await _luz(_pieza("SalaDeLuz"))
	await _piedras(_pieza("SalaDePiedras"))
	_ver("con tres, la verja sigue cerrada", not Partida.bandera("verja_salas_norte"))
	await _voces(_pieza("SalaDeVoces"))
	await _segundos(2.5)
	_ver("con las cuatro se abre la verja y arden los cuencos", Partida.bandera("verja_salas_norte") and z._cuencos.values().all(func(c: Piezas.Cuenco) -> bool: return c.encendido))
	await _cruces(_pieza("Cruces"))
	await _ir(26, -22.6)
	var v := Partida.corazones_extra
	await _usar("Abrir")
	_ver("el cofre se abre", Partida.corazones_extra == v + 1)
	await _ir(30, -19.4)
	await _usar("Mover la palanca")
	await _segundos(1.8)
	await _ir(26.5, -18)
	await _ir(26.5, -5)
	_ver("del tesoro se sale a la sala de la luz", _h.global_position.z > -6.2)
	_poner(0, 12)
	await _segundos(0.6)
	await _andar_hasta_zona(Vector2(0, 1), &"cripta")
	_ver("se vuelve a la cripta", _e.zona_actual == &"cripta")
	Partida.vida += 1
	Mundo.crear(Partida.vida)
	await _viajar(&"salas", &"cripta")
	await _segundos(0.6)
	_ver("en otra vida sigue todo resuelto", Enigmas.NOMBRES.all(Enigmas.resuelto) and _pieza("SalaDePiedras").celdas().all(func(c: Vector2i) -> bool: return c in _pieza("SalaDePiedras")._d.huecos))


func _losas(s: SueloQueCede) -> void:
	await _ir(-9, 0)
	await _ir(-16.4, 0)
	var camino: Array = s._d.camino
	var mala := Vector2i(Enigmas.LOSAS.x - 1, (camino[0].y + 1) % Enigmas.LOSAS.y)
	var p := s.to_global(s.centro(mala))
	await _ir(-16.9, 1.0)
	await _ir(-16.9, p.z)
	await _ir(p.x, p.z, 1.0)
	await _segundos(2.0)
	_ver("una losa mala cede y se vuelve a la puerta (%s)" % _h.global_position, _h.global_position.distance_to(Vector3(-16.4, 3, 1.0)) < 1.0 and Juego.modo == Juego.Modo.JUGANDO)
	await _ir(-16.9, s.to_global(s.centro(camino[0])).z)
	_ver("antes de pisar, la maqueta se ve", not s._tapa.visible and _e.camara._arriba == 0.0)
	Juego.giro = 1.2
	_e.camara._giro_deseado = 1.2
	for c: Vector2i in camino:
		p = s.to_global(s.centro(c))
		await _ir(p.x, p.z)
		if c == camino[0]:
			await _segundos(1.6)
			Input.action_press("girar_derecha")
			await _segundos(0.6)
			Input.action_release("girar_derecha")
			_ver("al pisar la primera buena se mira desde arriba, sin girar y con la maqueta tapada (giro %.2f)" % Juego.giro, s._tapa.visible and _e.camara._arriba == 1.0 and absf(Juego.giro - PI / 2) < 0.02 and _e.camara.global_basis.z.y > 0.98)
	await _ir(-33, p.z)
	await _segundos(0.3)
	_ver("por el camino de la maqueta se cruza", Enigmas.resuelto("losas"))
	await _segundos(1.0)
	_ver("al otro lado la cámara vuelve", _e.camara._arriba == 0.0 and Juego.modo == Juego.Modo.JUGANDO)
	await _ir(-33, 0)
	await _ir(-16.4, 0)
	await _ir(-9, 0)
	_ver("resuelto, el suelo aguanta", _h.global_position.x > -10.0)


func _luz(s: SalaDeLuz) -> void:
	for c: Vector2i in s._d.toca:
		_ver("aún no está resuelto", not Enigmas.resuelto("luz"))
		var p := s.to_global(s.lugar(c))
		_poner(p.x - 1.0, p.z + (0.4 if c.y < Enigmas.LUZ.y - 1 else 0.0))
		await _segundos(0.2)
		if c.x > 0 and Vector2i(c.x - 1, c.y) in s._d.cristales:
			_poner(p.x, p.z + 1.0)
			await _segundos(0.2)
		_ver("se alcanza el espejo %s" % c, s._espejos[c].disponible(_h))
		s._espejos[c].usar()
	await _segundos(0.4)
	_ver("los cristales con luz a la vez", Enigmas.resuelto("luz"))


func _piedras(s: SalaDePiedras) -> void:
	_poner(-7, 9)
	await _segundos(0.3)
	await _ir(-7, 12.6)
	var primero := true
	for paso: Array in Enigmas.resolver_piedras(s._d):
		await _empujon(s, paso[0], paso[1])
		if primero: # la palanca las devuelve, y se empieza otra vez
			primero = false
			await _por_celdas(s, Enigmas.puerta_piedras(s._d))
			await _ir(-7, 9.6)
			await _ir(-8.4, 9.6)
			await _usar("Mover la palanca")
			await _segundos(0.9)
			_ver("la palanca devuelve las piedras", s.celdas() == s._d.piedras)
			await _ir(-7, 9.6)
			await _ir(-7, 12.6)
			await _empujon(s, paso[0], paso[1])
	s._recien = 2.0 # como recién abierta la partida
	s._t_puerta = 0.0
	_poner(s.to_global(s.lugar(s.celdas()[0])).x, s.to_global(s.lugar(s.celdas()[0])).z)
	await _segundos(0.8)
	_ver("si aparece dentro de una piedra, acaba donde se puede andar", Enigmas.anda_piedras(s._d, s.celdas()).has(s.celda_de(_h.global_position)))
	_ver("las tres piedras en su hueco", Enigmas.resuelto("piedras"))
	await _por_celdas(s, Enigmas.puerta_piedras(s._d))
	await _ir(-7, 9)
	_ver("se puede salir de la sala", _h.global_position.z < 10.0)


func _empujon(s: SalaDePiedras, piedra: Vector2i, hacia: Vector2i) -> void:
	await _por_celdas(s, piedra - hacia)
	var p: SalaDePiedras.Piedra = s._piedras.filter(func(x: SalaDePiedras.Piedra) -> bool: return x.celda == piedra)[0]
	if not p.disponible(_h):
		_ver("se puede empujar la piedra %s hacia %s desde %s" % [piedra, hacia, s.celda_de(_h.global_position)], false)
	p.usar()
	await _segundos(0.45)
	if p.celda != piedra + hacia:
		_ver("la piedra se mueve", false)


## Anda de celda en celda, como una persona, sin atravesar piedras.
func _por_celdas(s: SalaDePiedras, meta: Vector2i) -> void:
	var ini := s.celda_de(_h.global_position)
	var de := {ini: ini}
	var cola := [ini]
	var i := 0
	while i < cola.size() and not de.has(meta):
		var c: Vector2i = cola[i]
		i += 1
		for l in Enigmas.LADOS:
			var n: Vector2i = c + l
			if de.has(n) or n in s.celdas() or n in s._d.columnas or not (Rect2i(Vector2i.ZERO, s._d.tamano).has_point(n) or n == Enigmas.puerta_piedras(s._d)):
				continue
			de[n] = c
			cola.append(n)
	if not de.has(meta):
		_ver("hay paso hasta %s" % meta, false)
		return
	var ruta := [meta]
	while ruta[0] != ini:
		ruta.push_front(de[ruta[0]])
	for c: Vector2i in ruta:
		var p := s.to_global(s.lugar(c))
		await _ir(p.x, p.z)


func _voces(s: SalaDeVoces) -> void:
	_poner(7, 9)
	await _segundos(0.3)
	await _ir(7, 15)
	await _segundos(1.5)
	_ver("la luz canta", s._toca >= 0)
	var mala: int = range(5).filter(func(i: int) -> bool: return s.nota_de(i) != s.canto()[0])[0]
	await _golpear(s, mala)
	_ver("una nota mala borra lo tocado y pone roja la bola", s._van.is_empty() and _color(s) == s.MAL and not Enigmas.resuelto("voces"))
	_ver("se empieza con 4 notas", s.canto().size() == 4)
	for r in 3:
		if r == 1: # fallar en la segunda no devuelve a la primera
			await _golpear(s, range(5).filter(func(i: int) -> bool: return s.nota_de(i) != s.canto()[0])[0])
			_ver("fallar repite solo esa ronda", s.ronda == 1 and s.canto().size() == 5 and _color(s) == s.MAL)
			await _segundos(1.8)
			_ver("la bola vuelve a su color", _color(s) == s.NORMAL)
		for n: int in s.canto().duplicate():
			await _golpear(s, range(5).filter(func(i: int) -> bool: return s.nota_de(i) == n)[0])
		_ver("la ronda %d acaba con la bola verde" % (r + 1), _color(s) == s.BIEN and Enigmas.resuelto("voces") == (r == 2))
	_ver("devolver el canto lo resuelve", Enigmas.resuelto("voces"))


func _color(s: SalaDeVoces) -> Color:
	return s._bola.mesh.material.albedo_color


func _golpear(s: SalaDeVoces, sitio: int) -> void:
	var p := s.to_global(s.lugar(sitio))
	await _ir(_h.global_position.x, 22)
	await _ir(p.x, 22)
	await _ir(p.x, p.z + 1.3)
	_h.rumbo = PI
	_h.control = {"mueve": Vector2.ZERO, "golpe": true, "esquiva": false}
	await _segundos(0.6)
	_h.control = {}


func _cruces(c: Cruces) -> void:
	_poner(0, -5)
	await _segundos(0.3)
	await _ir(0, -14)
	var bien: Array = c._d
	await _por_boca(c, bien[0][0])
	_ver("contra el aire se avanza", c.paso == 1)
	var mala: Vector2i = bien[1][1]
	await _por_boca(c, mala)
	_ver("a favor del aire se vuelve al principio", c.paso == 0 and _h.global_position.z > -15.0)
	for i in bien.size():
		await _por_boca(c, bien[i][0])
	_ver("cinco cruces buenos llevan al final (%s)" % _h.global_position, Enigmas.resuelto("cruces") and _h.global_position.x > 20.0)


func _por_boca(c: Cruces, d: Vector2i) -> void:
	await _ir(0, -19)
	var b := c.to_global(c.boca(d, c.fondo + 0.6))
	await _ir(b.x, b.z, 4.0)
	await _segundos(1.3)


# ---- Mandos -----------------------------------------------------------------------------------------------------

func _pieza(clase: String) -> Node:
	return Juego.zona.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.get_script() and n.get_script().get_global_name() == clase)[0]


## Anda en línea recta hasta un punto. Si no llega a tiempo, sigue adelante: ya lo dirá la comprobación siguiente.
func _ir(x: float, z: float, tope := 6.0) -> void:
	var t := 0.0
	while t < tope:
		var d := Vector2(x - _h.global_position.x, z - _h.global_position.z)
		if d.length() < 0.14 or Juego.modo != Juego.Modo.JUGANDO:
			break
		_h.control = {"mueve": d.normalized().rotated(Juego.giro) * clampf(d.length() * 1.6, 0.25, 1.0), "golpe": false, "esquiva": false}
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_h.control = {}


func _usar(que: String) -> void:
	for i: Interactivo in get_tree().get_nodes_in_group(&"interactivos"):
		if i.disponible(_h) and i.accion == que:
			i.usar()
			await _segundos(0.4)
			await _cerrar_charla()
			return
	_ver("se puede «%s» en %s" % [que, _h.global_position], false)


func _cerrar_charla() -> void:
	for i in 60:
		if not _e.hud.paneles.ocupado():
			return
		_e.hud.paneles._pasar()
		await _pasos(3)


func _viajar(zona: StringName, por: StringName) -> void:
	_e.viajar(zona, por)
	await _segundos(1.6)


func _andar_hasta_zona(hacia: Vector2, zona: StringName) -> void:
	for i in 80:
		_h.control = {"mueve": hacia.rotated(Juego.giro), "golpe": false, "esquiva": false}
		await _segundos(0.1)
		if _e.zona_actual == zona:
			break
	_h.control = {}
	await _segundos(1.2)


func _quitar_criaturas() -> void:
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()


func _poner(x: float, z: float) -> void:
	_h.colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien  " if bien else "FALLA ", que)
	_fallos += int(not bien)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
