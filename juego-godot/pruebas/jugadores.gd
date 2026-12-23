extends Node
## Jugadores automáticos para medir la dificultad. Uso (sin ventana y a toda velocidad):
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/jugadores.tscn -- <machaca|aprende> <peleas> <semilla> [dash] [bloquear]
## "machaca" se acerca y pega sin parar. "aprende" lee los avisos con reflejos humanos y a veces falla.

var _escena: Node
var _azar := RandomNumberGenerator.new()
var _estado := -1
var _reacciona := 0.0
var _plan := true
var _tipo := "aprende"
var _t := 0.0
var _vistos := {}
var _danos := {}      ## en qué estaba la criatura cada vez que el héroe perdió un corazón
var _antes := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_tipo = a[0]
	Partida.ruta = "user://partida_bot_%s_%s.json" % ["-".join(a), OS.get_process_id()]
	Partida.nueva("Prueba", 0)
	for sabe in a.slice(3):
		Partida.habilidades.append(sabe)
	Sonido.silencio = true
	Calidad.automatico = false
	_escena = load("res://escenas/principal.tscn").instantiate()
	_escena.zona_inicial = load("res://escenas/zonas/plaza_robleda.tscn") # la plaza suelta, sin el resto del mundo
	add_child(_escena)
	await _tick(10)
	_escena.empezar()
	for n in int(a[1]):
		var s := int(a[2]) + n
		Juego.azar.seed = s * 7919
		_azar.seed = s * 31 + 5
		_escena.repetir()
		await _tick(5)
		Juego.heroe.global_position = Vector3(1, 0.05, 6.5)
		Juego.criatura.despertar()
		_t = 0.0
		_vistos = {}
		_danos = {}
		_antes = Juego.heroe.corazones
		var fuera := 0
		while _t < 150.0 and Juego.modo == Juego.Modo.JUGANDO:
			_jugar()
			await get_tree().physics_frame
			if Juego.heroe.corazones < _antes:
				var causa: String = Bestia.Estado.keys()[Juego.criatura.estado] + ("" if _plan else " (fallo)")
				_danos[causa] = _danos.get(causa, 0) + 1
				if OS.has_environment("DETALLE"):
					print("  daño: %s t=%.2f lejos=%.1f plan=%s onda=%s pos=%s" % [causa, Juego.criatura.t, (Juego.criatura.pies() - Juego.heroe.global_position).length(), _plan, _onda_cerca(3.0), Juego.heroe.global_position.snapped(Vector3.ONE * 0.1)])
			_antes = Juego.heroe.corazones
			_t += 1.0 / Engine.physics_ticks_per_second
			var b: Bestia = Juego.criatura
			if not (is_finite(b._p.x) and is_finite(b._alto) and Juego.zona.dentro(Juego.heroe.global_position, -1.5) == Juego.heroe.global_position and Juego.heroe.global_position.y > -0.5):
				fuera += 1
		Juego.heroe.control = {}
		print("%s semilla %d: %s en %d s, corazones %d, vida bestia %.1f, escombros %d, errores %d, %s" % [_tipo, s, "GANA" if not Juego.criatura.viva() else "pierde",
			_t, Juego.heroe.corazones, Juego.criatura.vida, Escombro.activos.size(), fuera, JSON.stringify(_danos)])
	get_tree().quit()


func _tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _jugar() -> void:
	var h := Juego.heroe
	var b: Bestia = Juego.criatura
	var d := b._p - h.global_position
	var lejos := maxf(0.01, Vector2(d.x, d.z).length())
	var n := Vector3(d.x, 0, d.z) / lejos
	var paso := 1.0 / Engine.physics_ticks_per_second
	var c := {"mueve": Vector2.ZERO, "golpe": false, "esquiva": false}
	var ir := func(v: Vector3) -> void:
		var l := Basis(Vector3.UP, -Juego.giro) * v
		c.mueve = Vector2(l.x, l.z)
	if b.estado != _estado:
		_estado = b.estado
		var nombre: String = Bestia.Estado.keys()[_estado]
		_vistos[nombre] = _vistos.get(nombre, 0) + 1
		if not _estado in [Bestia.Estado.EMBISTE, Bestia.Estado.ZARPAZO]: # el aviso ya lo había visto
			_reacciona = 0.16 + _azar.randf() * 0.16
			_plan = _azar.randf() < 0.82
	_reacciona -= paso
	if _tipo == "machaca":
		if lejos > 2.9:
			ir.call(n)
		elif _azar.randf() < 0.07:
			c.golpe = true
	elif _reacciona < 0.0 and _plan:
		var espacio := 4.4 if Partida.sabe(&"dash") else 6.0 # sin dash guarda más distancia
		var E := Bestia.Estado
		var lado := Vector3(n.z, 0, -n.x) * (1.0 if int(_t / 9.0) % 2 else -1.0)
		if not Partida.sabe(&"dash") and (_onda_cerca(9.0) or (b.estado in [E.ZARPA_AVISO, E.ZARPAZO, E.PISA_AVISO, E.AIRE] and b.t > 0.12 and lejos < 9.0)):
			# sin dash se aparta corriendo en cuanto la ve prepararse, o se cubre si ya no le da tiempo
			if Partida.sabe(&"bloquear") and lejos < 4.0 and b.t > 0.3 and b.estado != E.PISA_AVISO:
				c.bloquea = true
				ir.call(n * 0.2)
			elif b.estado == E.AIRE: # se sale del círculo por donde más cerca queda
				var fuera_de := (h.global_position - b.destino) * Vector3(1, 0, 1)
				ir.call(fuera_de.normalized() if fuera_de.length() > 0.3 else lado)
			else:
				ir.call(-n if h.global_position.length() < 9.0 else (lado - n * 0.5).normalized())
		elif _onda_cerca():
			c.esquiva = h._espera_esquiva <= 0.0
			ir.call(n if Partida.sabe(&"dash") else -n)
		elif not Partida.sabe(&"dash") and b.estado == E.DESCANSA and b.t > b._descanso * 0.7:
			ir.call(-n) # pega y se retira antes de que se recupere
		elif b.abierta():
			if lejos > 3.0:
				ir.call(n)
			elif _azar.randf() < 0.1:
				c.golpe = true
		elif (b.estado == E.ZARPA_AVISO and b.t > (0.32 if b.contraataca else 0.46) and lejos < 5.0) or (b.estado == E.EMBISTE and lejos < 4.8) \
				or (b.estado == E.AIRE and b._despues == E.CAE and b.t > 0.4 and lejos < 4.0) or (b.estado == E.PISA_AVISO and b.t > 0.72 and lejos < 5.0):
			if Partida.sabe(&"dash"):
				c.esquiva = h._espera_esquiva <= 0.0
			elif Partida.sabe(&"bloquear") and b.estado != E.PISA_AVISO:
				c.bloquea = true
			if Partida.sabe(&"dash") or b.estado == E.EMBISTE:
				ir.call(lado)
			else: # sin dash se aparta corriendo
				ir.call(n * 0.2 if c.get("bloquea", false) else -n)
		elif b.estado == E.EMBISTE_AVISO and b._hecho: # la raya del suelo ya no se mueve: a un lado
			ir.call(lado)
		elif _piedra_cerca():
			c.golpe = true
			ir.call(n * 0.2)
		elif lejos > espacio + 1.2:
			ir.call(n)
		elif lejos < espacio:
			ir.call(-n)
	h.control = c


func _piedra_cerca() -> bool:
	for e: Escombro in Escombro.activos:
		if e.lanzado_por is Criatura and e.global_position.distance_to(Juego.heroe.global_position) < 3.2:
			return true
	return false


func _onda_cerca(margen := 1.3) -> bool:
	for o in get_tree().get_nodes_in_group(&"temporales"):
		if o is OndaSuelo:
			var d: Vector3 = Juego.heroe.global_position - o.global_position
			var falta: float = Vector2(d.x, d.z).length() - 0.5 - o._t * o.velocidad
			if falta > 0.0 and falta < margen:
				return true
	return false
