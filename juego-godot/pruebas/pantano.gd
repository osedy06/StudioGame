extends Node
## Juega el pantano sin nadie a los mandos: el barro, los vados, el ahogado, lo hondo, el atajo a Robleda y lo que cambia en Juncal.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/pantano.tscn
## Aviso: aquí se ven los secretos.

var _fallos := 0
var _e: Node


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_prueba_pantano.json"
	Partida.nueva("Prueba", 0)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _ir(&"pantano", &"bosque")
	await _barro()
	await _barro_a_lo_bruto()
	await _vados()
	await _ahogado()
	await _estacas()
	await _hondo()
	await _juncal()
	await _guardado_en_pared()
	await _bosque()
	printerr("PANTANO: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


## Una partida guardada donde ahora hay una casa: se abre fuera, a un paso, y se puede andar.
func _guardado_en_pared() -> void:
	if _e.zona_actual != &"pantano":
		await _ir(&"pantano", &"bosque")
	for c: Vector2 in [Vector2(46.6, 47.5), Vector2(66.6, 45.0), Vector2(55.2, 44.0)]:
		var p := Vector3(c.x, 0.1, c.y)
		await _e._colocar_guardado(p)
		var q := Juego.heroe.global_position
		_ver("guardado dentro de una casa, se aparece fuera (%.1f m)" % q.distance_to(p), q.distance_to(p) > 0.4 and q.distance_to(p) < 8.0 and _e.hueco_cerca(q).distance_to(q) < 0.1)
	var libre := Vector3(60, 0.1, 41)
	await _e._colocar_guardado(libre)
	_ver("un sitio libre no se toca", Juego.heroe.global_position.distance_to(libre) < 0.2)


func _barro() -> void:
	_quitar_criaturas()
	_poner(24, 29.0)
	await _andar(Vector2(0, 1), 4.0, true)
	_ver("corriendo, el barro se lo traga y vuelve a la orilla (z %.1f)" % _z(), _z() < 32.0 and Juego.modo == Juego.Modo.JUGANDO)
	_poner(24, 29.0)
	await _andar(Vector2(0, 1), 9.0)
	_ver("andando sin parar, también (z %.1f)" % _z(), _z() < 42.0)
	_poner(24, 29.0)
	var c := Juego.heroe.corazones
	for i in 16:
		await _andar(Vector2(0, 1), 1.2)
		await _segundos(1.2)
		if _z() > 43.0:
			break
	_ver("parándose a tiempo se cruza sin perder nada (z %.1f)" % _z(), _z() > 43.0 and Juego.heroe.corazones == c)


## Ni saltos ni dash cruzan el barro: sin pararse, siempre se vuelve a la orilla.
func _barro_a_lo_bruto() -> void:
	var sabia: Array = Partida.habilidades.duplicate()
	for truco: String in ["saltos", "dobles", "dash", "saltos y dash", "dobles y dash"]:
		for c: String in ["dash", "doble", "agua"]:
			if not Partida.sabe(StringName(c)):
				Partida.habilidades.append(c)
		var lejos := 0.0
		var cae := false
		_poner(24, 27.0)
		Juego.heroe.invulnerable = 0.0
		var antes: int = Juego.heroe.corazones
		for i in int(12.0 * Engine.physics_ticks_per_second):
			var h := Juego.heroe
			var o := _orden(Vector2(0, 1), true)
			if _z() > 30.0: # coge carrerilla y desde la orilla lo intenta todo, sin soltar
				o["salta"] = ("saltos" in truco or "dobles" in truco) and (h.is_on_floor() or ("dobles" in truco and h.velocity.y < 0.0))
				o["esquiva"] = "dash" in truco and (truco == "dash" or (not h.is_on_floor() and h.velocity.y < 0.5))
			h.control = o
			await get_tree().physics_frame
			lejos = maxf(lejos, _z())
			if h.corazones < antes or _e._cambiando:
				cae = true
				break
			if _z() > 42.4:
				break
		Juego.heroe.control = _orden(Vector2.ZERO)
		await _segundos(1.5)
		_ver("a base de %s no se cruza (llega a z %.1f)" % [truco, lejos], cae and lejos < 41.6)
	Partida.habilidades.assign(sabia)


func _vados() -> void:
	var oeste := Pantano.bueno_es_oeste(0)
	for v: Array in [[Pantano.VADO_OESTE, oeste], [Pantano.VADO_ESTE, not oeste]]:
		_poner(v[0][0].x, v[0][0].y)
		var c: int = Juego.heroe.corazones
		for p: Vector2 in v[0].slice(1) + [Vector2(60, 47.0)]:
			await _hasta(p, 6.0)
			if Juego.heroe.corazones < c:
				break
		if v[1]:
			_ver("el vado bueno llega a Juncal (z %.1f)" % _z(), _z() > 41.0 and Juego.heroe.corazones == c)
		else:
			_ver("el vado falso acaba en el agua", Juego.heroe.corazones == c - 1)
		await _segundos(1.0)
	var luces := Juego.zona.get_children().filter(func(n: Node) -> bool: return n is Fatuo)
	_ver("hay dos luces, y solo una dice la verdad", luces.size() == 2 and luces[0].verdad != luces[1].verdad)


func _ahogado() -> void:
	var h := Juego.heroe
	var oeste := Pantano.bueno_es_oeste(0)
	_poner(45.0 if oeste else 75.0, 30.0)
	var a: Ahogado = Juego.zona.criatura(Ahogado, 48.6 if oeste else 71.4, 29)
	await _segundos(0.3)
	_ver("bajo el agua no le entra la espada", a.recibir_espada(1.0, h.global_position) != &"golpe" and a.vida == a.vida_maxima)
	var antes := h.corazones
	var golpes := 0
	var fuera := 0
	var minimo := antes
	for i in 900:
		minimo = mini(minimo, h.corazones)
		h.curar(99) if h.corazones < 3 else null
		await _segundos(0.1)
		if not a.viva():
			break
		if a.estado == &"pesa":
			fuera += 1
			if a.recibir_espada(1.0, h.global_position) == &"golpe":
				golpes += 1
	_ver("sale a por el héroe (%d veces a tiro)" % fuera, fuera > 0)
	_ver("fuera del agua se le vence (%d golpes)" % golpes, not a.viva() and golpes > 0)
	_ver("y su agarrón hace daño si no se esquiva", minimo < antes) # se cura por el camino: cuenta lo más bajo que llegó
	await _segundos(1.0)


func _estacas() -> void:
	_quitar_criaturas()
	for v in 200:
		var c := Pantano.cuentas(v)
		for i in 3:
			if c[i * 2][1] == c[i * 2 + 1][1] or c[i * 2][0] == c[i * 2 + 1][0]:
				_ver("vida %d: de cada signo hay una cuenta buena y una mala" % v, false)
	var es := Juego.zona.get_children().filter(func(n: Node) -> bool: return n is Estacas.Estaca)
	_ver("hay seis estacas y solo tres se reflejan", es.size() == 6 and es.filter(func(e: Node) -> bool: return e.get_children().any(func(n: Node) -> bool: return n is Reflejo)).size() == 3)
	for e: Node3D in es:
		for d: float in [0.0, 0.6, 1.2, 1.8]:
			if Juego.zona.terreno.h(e.position.x, e.position.z + d) > -1.0:
				_ver("la estaca de %s tiene agua delante" % e.sitio, false)
	var h := Juego.heroe
	var sitios := [Vector2(37.9, 36), Vector2(112, 23.4), Vector2(97.2, 40), Vector2(56, 61.0), Vector2(59.4, 19.6), Vector2(30, 27.8)]
	for i in 6:
		_poner(sitios[i].x, sitios[i].y)
		h.global_position.y = 0.3 # sobre las tablas, no debajo
		await _segundos(0.4)
		_ver("se llega con la mano a la estaca de %s (y %.1f)" % [es[i].sitio, h.global_position.y], es[i].disponible(h) and h.global_position.y > -0.6)
	var ojo: Interactivo = Juego.zona._jaula.dentro
	_poner(103, 59.6)
	await _segundos(0.2)
	_ver("con la jaula cerrada no se coge nada", not ojo.disponible(h))
	var z: Pantano = Juego.zona
	for mal: int in [1, 0]:
		var c := Pantano.cuentas(0)
		for i in 3:
			var n: int = c[i * 2][0] if c[i * 2][1] else c[i * 2 + 1][0]
			for k in (n + mal) % 6:
				z._ruedas[i].usar()
		z._probar()
		_ver("con la cuenta %s, la jaula %s" % [["buena", "mala"][mal], ["se abre", "sigue cerrada"][mal]], Partida.bandera("estacas") == (mal == 0))
	await _segundos(1.4)
	_ver("y lo de dentro queda a mano", ojo.disponible(h))
	ojo.usar()
	await _charla()
	var a: Ahogado = Juego.zona.criatura(Ahogado, 71.4, 29)
	await _segundos(0.3)
	_ver("con ello se ve lo que va por debajo", a._luz != null and a._luz.visible)
	a.queue_free()


func _hondo() -> void:
	_quitar_criaturas()
	_poner(21, 69.6)
	await _hasta(Vector2(21, 73), 5.0)
	Juego.heroe.control = _orden(Vector2.ZERO)
	await _segundos(6.0)
	_ver("dejarse llevar por el barro manso baja a lo hondo", _e.zona_actual == &"hondo" and Juego.heroe.vivo)
	await _segundos(1.0)
	_ver("al llegar no se sabe el paso ligero", not Partida.sabe(&"ligero"))
	_poner(62, 14)
	await _andar(Vector2(-1, 0), 3.0, true)
	_ver("entrando en el lago corriendo se aprende", Partida.sabe(&"ligero"))
	await _segundos(1.0)
	await _charla()
	_poner(62, 14)
	await _segundos(1.0)
	await _andar(Vector2(-1, 0), 4.5, true)
	_ver("y con eso se cruza (x %.1f)" % _x(), _x() < 41.0)
	_poner(62, 14)
	await _segundos(1.0)
	await _andar(Vector2(-1, 0), 6.0)
	_ver("andando, no (x %.1f)" % _x(), _x() > 52.0)
	_buscar("Los de abajo").usar()
	await _charla()
	_ver("lo de abajo queda apuntado", Partida.bandera("juncal_visto"))
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Pasos.Palanca:
			n.usar()
	await _segundos(1.0)
	_ver("la palanca abre el desagüe", Partida.bandera("verja_desague"))
	await _charla()
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Pasos.Bajada and n.accion == "Subir por el desagüe":
			n.usar()
			break
	await _segundos(1.6)
	_ver("por el desagüe se sale en Robleda", _e.zona_actual == &"robleda")
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Pasos.Bajada and n.accion == "Meterse en el desagüe":
			n.usar()
			break
	await _segundos(1.6)
	_ver("y se puede volver a bajar", _e.zona_actual == &"hondo")


func _juncal() -> void:
	await _ir(&"pantano", &"raiz")
	_quitar_criaturas()
	_poner(24, 29.0)
	await _segundos(1.0)
	await _andar(Vector2(0, 1), 2.6, true)
	_ver("con el paso ligero el barro ya no lo agarra (z %.1f)" % _z(), _z() > 41.0)
	_poner(62.6, 71.4)
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Cosas.Hallazgo and n.id == "zapato":
			_ver("en el islote de en medio hay algo que recoger", n.disponible(Juego.heroe))
			n.usar()
	await _charla()
	var plata: int = Partida.materiales.plata
	_vecino("vera").hablar()
	await _charla()
	_ver("su dueña lo reconoce y lo agradece", Partida.bandera("zapato_devuelto") and Partida.materiales.plata == plata + 2)
	_vecino("vera").hablar()
	await _charla()
	_ver("y solo una vez", Partida.materiales.plata == plata + 2)
	for callar: bool in [true, false]:
		Partida.banderas.erase("juncal_callado")
		var extra: int = Partida.corazones_extra
		_vecino("ubalda").hablar()
		for i in 60:
			await _segundos(0.05)
			var p: Paneles = _e.hud.paneles
			if p._dialogo.visible:
				p._pasar()
			elif p.ocupado():
				(p._abierto.find_children("*", "Button", true, false)[1 if callar else 0] as Button).pressed.emit()
			elif Juego.modo == Juego.Modo.JUGANDO and i > 6:
				break
		await _segundos(0.5)
		if callar:
			_ver("callar deja a todos donde estaban", Partida.bandera("juncal_callado") and not Partida.bandera("juncal_en_paz") and _vecino("vera") != null)
		else:
			_ver("contarlo los deja ir y da un corazón", Partida.bandera("juncal_en_paz") and Partida.corazones_extra == extra + 1 and _vecino("vera") == null and _vecino("fermin") != null)
	await _ir(&"bosque", &"pantano")
	await _ir(&"pantano", &"bosque")
	_ver("al volver solo queda Fermín", _vecino("ubalda") == null and _vecino("fermin") != null and Juego.modo == Juego.Modo.JUGANDO)
	_e.guardar()
	Partida.cargar()
	_ver("lo aprendido y lo decidido se guardan", Partida.sabe(&"ligero") and Partida.bandera("juncal_en_paz"))


## El rincón del río, de ida y de vuelta, corriendo como lo haría una persona.
func _bosque() -> void:
	await _ir(&"bosque", &"pantano")
	_quitar_criaturas()
	for v: Array in [[32.0, 18.5, "ida"], [19.4, 32.5, "vuelta"]]:
		_poner(73.8, v[0])
		var c: int = Juego.heroe.corazones
		await _segundos(1.0)
		await _hasta(Vector2(73.8, v[1]), 4.0, true)
		_ver("el rincón del río, %s (z %.1f)" % [v[2], _z()], absf(_z() - v[1]) < 1.5 and Juego.heroe.corazones == c)
	_poner(100, 98)
	Juego.heroe.control = _orden(Vector2(0, 1))
	await _segundos(2.4)
	Juego.heroe.control = {}
	await _segundos(1.2)
	_ver("andando hacia el sur se llega al pantano", _e.zona_actual == &"pantano")


# ---- mandos ---------------------------------------------------------------------------------------------

func _orden(m: Vector2, corre := false) -> Dictionary:
	return {"mueve": m.rotated(Juego.giro), "golpe": false, "esquiva": false, "corre": corre}


func _andar(hacia: Vector2, segundos: float, corre := false) -> void:
	Juego.heroe.control = _orden(hacia, corre)
	var c: int = Juego.heroe.corazones
	for i in int(segundos * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		if Juego.heroe.corazones < c or Juego.modo != Juego.Modo.JUGANDO:
			break
	Juego.heroe.control = _orden(Vector2.ZERO)
	if _e._cambiando or Juego.heroe.corazones < c:
		await _segundos(1.5)


func _hasta(p: Vector2, segundos: float, corre := false) -> void:
	for i in int(segundos * Engine.physics_ticks_per_second):
		var d := p - Vector2(_x(), _z())
		if d.length() < 0.4 or _e._cambiando:
			break
		Juego.heroe.control = _orden(d.normalized(), corre)
		await get_tree().physics_frame
	Juego.heroe.control = _orden(Vector2.ZERO)
	if _e._cambiando:
		await _segundos(1.5)


func _x() -> float:
	return Juego.heroe.global_position.x


func _z() -> float:
	return Juego.heroe.global_position.z


func _poner(x: float, z: float) -> void:
	Juego.heroe.curar(99)
	Juego.heroe.colocar(Transform3D(Basis(), Juego.zona.punto(x, z) + Vector3.UP * 0.1))


func _ir(zona: StringName, entrada: StringName) -> void:
	_e.viajar(zona, entrada)
	await _segundos(1.6)
	Juego.modo = Juego.Modo.JUGANDO


func _quitar_criaturas() -> void:
	for b in get_tree().get_nodes_in_group(&"criaturas"):
		b.queue_free()


func _vecino(cual: String) -> Vecino:
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.id == cual and not v.is_queued_for_deletion():
			return v
	return null


func _buscar(como: String) -> Node:
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Cosas.Letrero and n.titulo == como:
			return n
	return null


func _charla() -> void:
	for i in 60:
		await _segundos(0.05)
		if not _e.hud.paneles.ocupado():
			return
		_e.hud.paneles._pasar()


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	_fallos += 0 if bien else 1


func _segundos(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
