extends Node
## Talar, picar, renacer, mejorar, guardar y abrir partidas de antes, sin nadie a los mandos.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/recursos.tscn

var _fallos := 0
var _e: Node


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_recursos.json"
	_reglas()
	_partida_de_antes()
	Partida.nueva("Prueba", 0)
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _pasos(5)
	await _entrar()
	for c in get_tree().get_nodes_in_group(&"criaturas"):
		c.queue_free()
	await _talar()
	await _picar()
	await _almacen()
	await _otra_vida()
	print("RECURSOS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _entrar() -> void:
	_e._poner_zona(&"robleda")
	_e._colocar(_e.get_node("Zona").get_child(0).entradas[&"inicio"])
	_e._entrar()
	await _pasos(60)


func _reglas() -> void:
	Partida.nueva("Prueba", 0)
	_ver("al empezar no hay herramientas", Recursos.nivel("hacha") == 0 and Recursos.nivel("pico") == 0)
	Recursos.coger("hacha")
	Recursos.coger("pico")
	var viejo := [Recursos.golpes("hierro"), Recursos.golpes("cristal"), Recursos.golpes("plata")]
	_ver("cuanto más fino, más golpes %s" % [viejo], viejo[0] < viejo[1] and viejo[1] < viejo[2])
	for i in 40:
		Recursos.gastar("pico", "cristal")
	_ver("el pico se gasta (%s)" % Recursos.estado("pico"), Recursos.estado("pico") == "muy gastado")
	for i in 10:
		Recursos.gastar("pico", "cristal")
	_ver("mellado pide el doble, pero sigue picando", Recursos.mellada("pico") and Recursos.golpes("hierro") == viejo[0] * 2)
	_ver("sin material no se afila ni se mejora", not Recursos.reparar("pico") and not Recursos.mejorar("pico"))
	Partida.materiales.madera = 1
	Partida.almacen = {"madera": 9, "hierro": 9}
	_ver("se paga con la bolsa y el almacén", Recursos.mejorar("pico") and Partida.materiales.madera == 0 and Partida.almacen.madera == 6 and Partida.almacen.hierro == 3)
	var mejor := [Recursos.golpes("hierro"), Recursos.golpes("cristal"), Recursos.golpes("plata")]
	_ver("con mejor pico, menos golpes %s" % [mejor], mejor[0] < viejo[0] and mejor[1] < viejo[1] and mejor[2] < viejo[2])
	Partida.materiales.madera = 18
	_ver("de vuelta a la bolsa solo sale lo que cabe", Recursos.mover("madera", -9999) == -2 and Partida.materiales.madera == 20 and Partida.almacen.madera == 4)
	_ver("al almacén solo entra lo que cabe", Recursos.mover("madera", 9999) == 20 and Partida.almacen.madera == 24)


## Una partida de la 0.6.0 no trae nada de esto: tiene que abrir y conservar lo suyo.
func _partida_de_antes() -> void:
	var f := FileAccess.open(Partida.ruta, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 2, "nombre": "Edu", "motivo": 1, "vida": 1, "hora": 0.3, "habilidades": ["dash"], "corazones_extra": 1, "espada": "templada",
		"materiales": {"hierro": 3, "cristal": 2, "esencia": 5, "llave": 1}, "banderas": {"bestia_plaza": true}, "edificios": {}, "descanso": {}, "lugar": {}, "mapas": {}, "plumas": [], "notas": []}))
	f.close()
	Partida.materiales = {}
	Partida.herramientas = {}
	Partida.cargar()
	_ver("una partida de la 0.6.0 abre y conserva lo suyo", Partida.nombre == "Edu" and Partida.materiales.hierro == 3 and Partida.materiales.llave == 1 and Partida.sabe(&"dash"))
	_ver("y recibe los materiales y herramientas nuevos", Partida.materiales.madera == 0 and Partida.materiales.plata == 0 and Recursos.nivel("pico") == 0)
	Recursos.coger("hacha")
	Partida.almacen = {"madera": 7}
	Recursos.agotar("x", "madera")
	Partida.guardar()
	Partida.nueva("Otra", 0)
	Partida.cargar()
	_ver("lo nuevo se guarda y se recupera", Recursos.nivel("hacha") == 1 and Partida.almacen.madera == 7 and Partida.agotados.has("x"))


func _mas_cercano(clase: String, x: float, z: float) -> Recurso:
	var mejor: Recurso
	for r: Recurso in get_tree().get_nodes_in_group(&"recursos"):
		if r.clase == clase and (not mejor or r.global_position.distance_to(Vector3(x, r.global_position.y, z)) < mejor.global_position.distance_to(Vector3(x, mejor.global_position.y, z))):
			mejor = r
	return mejor


func _junto(r: Node3D, lado := Vector3(0, 0, 1.5)) -> void:
	Juego.heroe.colocar(Transform3D(Basis(), r.global_position + lado + Vector3.UP * 0.1))
	await _pasos(20)


## Mantiene la tecla hasta que se rompe. Devuelve los golpes dados.
func _trabajar(r: Recurso) -> int:
	var golpes := 0
	var antes := r.vida
	r.usar()
	Juego.heroe.faena.sigue = true
	for i in 6000:
		await get_tree().physics_frame
		if r.vida < antes:
			antes = r.vida
			golpes += 1
		if not Juego.heroe.faena.activa():
			break
	Juego.heroe.faena.sigue = false
	return golpes


func _talar() -> void:
	var r := _mas_cercano("madera", 37.6, 0.4)
	await _junto(r)
	r.usar()
	await _pasos(5)
	_ver("sin hacha no se tala", not Juego.heroe.faena.activa())
	var h: HerramientaSuelta
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is HerramientaSuelta and n.que == "hacha":
			h = n
	await _junto(h)
	_ver("el hacha se puede coger", h.disponible(Juego.heroe))
	h.usar()
	await _cerrar()
	_ver("y ya no está", Recursos.nivel("hacha") == 1 and not h.disponible(Juego.heroe))
	await _junto(r)
	r.usar()
	await _pasos(20)
	Juego.heroe.control = {"mueve": Vector2(0, 1), "golpe": false, "esquiva": false}
	await _pasos(10)
	Juego.heroe.control = {}
	_ver("moverse corta la faena", not Juego.heroe.faena.activa())
	await _junto(r)
	Juego.heroe.faena.empezar(r, "hacha")
	await _pasos(10)
	Juego.heroe.recibir_golpe(Juego.heroe.global_position + Vector3(1, 0, 0))
	await _pasos(5)
	_ver("un golpe corta la faena", not Juego.heroe.faena.activa())
	await _pasos(300)
	await _junto(r)
	var n := await _trabajar(r)
	_ver("el árbol cae en %d golpes" % n, n == 4 and not r.entero())
	await _pasos(500)
	Juego.heroe.colocar(Transform3D(Basis(), r.global_position + Vector3(r._lado * 1.4, 0.1, 0.6)))
	await _pasos(300)
	_ver("deja %d de madera" % Partida.materiales.madera, Partida.materiales.madera == 3)
	_ver("queda el tocón y no se puede talar", r._pie.visible and not r._planta.visible and not r.disponible(Juego.heroe))
	# salir y volver no lo adelanta
	var sitio := r.global_position
	_e._poner_zona(&"bosque")
	_e._poner_zona(&"robleda")
	await _pasos(5)
	r = _mas_cercano("madera", sitio.x, sitio.z)
	_ver("al volver a la zona sigue talado", not r.entero())
	Partida.tiempo += 160.0
	await _pasos(80)
	_ver("a mitad de espera asoma un brote", r._planta.visible and r._planta.scale.y < 0.6 and not r.entero())
	Partida.tiempo += 90.0
	await _pasos(80)
	_ver("y al cumplirse el tiempo está entero", r.entero() and not r._pie.visible and Partida.agotados.is_empty())


func _picar() -> void:
	Recursos.coger("pico")
	var r := _mas_cercano("hierro", 50.5, -21.5)
	await _junto(r)
	var n := await _trabajar(r)
	await _pasos(300)
	_ver("el hierro se rompe en %d golpes y deja %d" % [n, Partida.materiales.hierro], n == 5 and Partida.materiales.hierro == 2)
	r = _mas_cercano("cristal", -43, -23)
	await _junto(r)
	n = await _trabajar(r)
	await _pasos(300)
	_ver("el cristal, en %d golpes" % n, n == 9 and Partida.materiales.cristal == 1)
	Partida.materiales.hierro = 15
	r = _mas_cercano("hierro", 51.4, 36.2)
	await _junto(r)
	r.usar()
	await _pasos(5)
	_ver("con la bolsa llena no se pica", not Juego.heroe.faena.activa())


func _almacen() -> void:
	var a: Almacen
	for n in get_tree().get_nodes_in_group(&"interactivos"):
		if n is Almacen:
			a = n
	await _junto(a, Vector3(0, 0, 0.8))
	_ver("el almacén se alcanza y empieza en ruinas", a.disponible(Juego.heroe) and not Recursos.almacen_abierto())
	Partida.materiales.madera = 10
	a.usar()
	await _pasos(3)
	_pulsar("Arreglarla")
	await _pasos(120)
	_ver("con madera se arregla", Recursos.almacen_abierto() and Partida.materiales.madera == 0 and a.casa.estado == Edificio.Estado.RECONSTRUIDO)
	Partida.materiales.madera = 12
	a.usar()
	await _pasos(3)
	_pulsar("Guardar y sacar")
	await _pasos(3)
	_ver("se abre el panel", _e.hud.paneles.ocupado())
	_pulsar("Guardar todo")
	_ver("guardar todo vacía la bolsa", Partida.materiales.madera == 0 and Partida.almacen.madera == 12 and Partida.almacen.hierro == 15)
	_pulsar("◀ 1")
	_ver("se saca de uno en uno", Partida.materiales.madera == 1 and Partida.almacen.madera == 11)
	_pulsar("Cerrar")
	await _pasos(5)
	_ver("al cerrar el juego sigue", Juego.modo == Juego.Modo.JUGANDO and a._fuera.get_child_count() > 0)
	Partida.almacen = {"madera": 30, "hierro": 20, "cristal": 9, "plata": 3}
	Partida.materiales.merge({"madera": 0, "hierro": 0, "cristal": 0}, true)
	Taller.abrir()
	await _pasos(3)
	_pulsar("Forjar un pico de hierro")
	await _cerrar()
	_ver("Bruno mejora el pico con lo del almacén", Recursos.nivel("pico") == 2 and Partida.almacen.hierro == 14)


func _otra_vida() -> void:
	Recursos.agotar("robleda_1_1", "plata")
	Partida.materiales.merge({"madera": 12, "hierro": 3, "cristal": 0, "plata": 1, "esencia": 5, "llave": 1}, true)
	var h := Juego.heroe
	for i in 80:
		h.invulnerable = 0.0
		h.recibir_golpe(h.global_position + Vector3(1, 0, 0), 1.0)
		await _pasos(6)
		if not h.vivo:
			break
	await _pasos(3)
	var m := Partida.materiales
	_ver("al morir se pierden los materiales de la bolsa", not h.vivo and m.madera + m.hierro + m.cristal + m.plata == 0)
	_ver("la esencia y la llave se conservan", m.esencia == 5 and m.llave == 1)
	_ver("la pantalla dice qué se ha perdido", "12 de madera, 3 de hierro y 1 de plata" in _e.hud.get_node("Final/Caja/Texto").text)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Partida.ruta))
	_ver("cerrar el juego ahí no los devuelve", int(d.materiales.madera) == 0 and int(d.almacen.hierro) == 14)
	_ver("morir con la bolsa vacía no dice nada", Recursos.perder_bolsa().is_empty())
	await _pasos(500) # la pantalla de haber caído tarda en salir
	_e.repetir()
	await _pasos(400)
	_ver("en otra vida todo ha renacido y se conserva lo guardado", Partida.agotados.is_empty() and Partida.vida == 1 and Partida.almacen.hierro == 14 and Recursos.nivel("pico") == 2)


func _pulsar(empieza: String) -> void:
	for b: Button in _e.hud.paneles._abierto.find_children("*", "Button", true, false):
		if b.text.begins_with(empieza):
			b.pressed.emit()
			return
	_ver("no está el botón " + empieza, false)


func _cerrar() -> void:
	for i in 60:
		await get_tree().process_frame
		if not _e.hud.paneles.ocupado():
			return
		_e.hud.paneles._pasar()
