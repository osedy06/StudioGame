extends Node
## Las posadas: se entra, se paga la cama, se descansa gratis en el banco, se sale y se despierta dentro al caer.
## Uso: godot --headless --fixed-fps 60 --path . res://pruebas/posadas.tscn

var _e: Node
var _fallos := 0


func _ready() -> void:
	Sonido.silencio = true
	Partida.ruta = "user://partida_posadas.json"
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	_e = load("res://escenas/principal.tscn").instantiate()
	add_child(_e)
	await _segundos(0.3)
	_e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	_e.hud.portada.visible = false
	for c: Array in [[&"robleda", &"posada"], [&"pantano", &"posada_juncal"]]:
		await _probar(c[0], c[1])
	printerr("POSADAS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _probar(fuera: StringName, id: StringName) -> void:
	_e.viajar(fuera, id)
	await _segundos(1.5)
	var h := Juego.heroe
	_ver("%s: la entrada queda junto a la puerta" % id, h.is_on_floor() and _cerca("Entrar en la posada") != null)
	for mando: bool in [false, true]:
		Controles.con_mando = mando
		await _segundos(0.1)
		var t: String = _e.hud.get_node("Juego/Hablar").text
		_ver("el aviso nombra el botón configurado: " + t, t == "%s · Entrar en la posada" % Controles.nombre(&"hablar"))
	Controles.con_mando = false
	_cerca("Entrar en la posada").usar()
	await _segundos(1.5)
	_ver("se entra", _e.zona_actual == id and Juego.modo == Juego.Modo.JUGANDO and h.is_on_floor())
	# andando desde la puerta hasta la cama
	h.control = {"mueve": Vector2(0.66, -0.75), "golpe": false, "esquiva": false}
	await _segundos(1.3)
	h.control = {}
	_ver("andando se llega a una cama", _cerca("Descansar") != null)
	var tope: int = h.maximo()
	Partida.materiales.moneda = 4
	h.corazones = 1
	Partida.hora = 0.75
	await _elegir(0, false)
	_ver("sin monedas bastantes no hay cama, y lo dice", _e.hud.paneles.ocupado() and Partida.materiales.moneda == 4 and h.corazones == 1)
	_e.hud.paneles._cerrar()
	await _segundos(0.3)
	await _elegir(1)
	_ver("el banco es gratis y cura hasta la mitad", Partida.materiales.moneda == 4 and h.corazones == ceili(tope / 2.0) and not Ambiente.es_de_noche())
	h.corazones = tope - 1
	await _elegir(1)
	_ver("el banco nunca quita corazones", h.corazones == tope - 1)
	h.corazones = 1
	Partida.materiales.moneda = 7
	Partida.hora = 0.75
	await _elegir(0)
	_ver("la cama cuesta 5, cura entero y amanece", Partida.materiales.moneda == 2 and h.corazones == tope and not Ambiente.es_de_noche())
	_ver("queda guardado dónde despertar", Partida.descanso.zona == String(id) and Partida.lugar.zona == String(id) and not Partida.mapas.has(String(id)))
	_e.hud.paneles.abrir_mapa()
	await _segundos(0.2)
	_ver("dentro se mira el mapa de fuera", _e.hud.paneles._mapa.zonas[_e.hud.paneles._mapa._i] == String(fuera))
	_e.hud.paneles._cerrar()
	await _segundos(0.2)
	Partida.apuntar("Prueba", "leído en " + id)
	_e.hud.paneles.abrir_cuaderno()
	await _segundos(0.2)
	_ver("lo leído dentro se apunta en el territorio de fuera", Partida.notas[-1].zona == String(fuera) and _e.hud.paneles.ocupado())
	_e.hud.paneles._cerrar()
	await _segundos(0.2)
	_e.repetir()
	await _segundos(2.5)
	_ver("al caer se despierta en la posada", _e.zona_actual == id and h.vivo and h.is_on_floor() and Juego.modo == Juego.Modo.JUGANDO)
	h.colocar(Transform3D(Basis(), Vector3(0, 0.1, 3.4)))
	await _segundos(0.5)
	h.control = {"mueve": Vector2(0, 1), "golpe": false, "esquiva": false}
	await _segundos(1.5)
	h.control = {}
	await _segundos(1.0)
	_ver("andando se sale a la calle", _e.zona_actual == fuera and h.is_on_floor())


func _cerca(que: String) -> Interactivo:
	for n: Interactivo in get_tree().get_nodes_in_group(&"interactivos"):
		if n.accion == que and n.disponible(Juego.heroe):
			return n
	return null


func _elegir(n: int, espera := true) -> void:
	_cerca("Descansar").usar()
	await _segundos(0.2)
	(_e.hud.paneles._abierto.find_children("*", "Button", true, false)[n] as Button).pressed.emit()
	await _segundos(0.2)
	if espera:
		for i in 10:
			if _e.hud.paneles.ocupado():
				_e.hud.paneles._pasar()
			await _segundos(0.1)
		await _segundos(1.6)


func _ver(que: String, bien: bool) -> void:
	printerr("  bien   " if bien else "  FALLA  ", que)
	if not bien:
		_fallos += 1


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
