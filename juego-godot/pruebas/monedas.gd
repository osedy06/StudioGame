extends Node
## Las monedas: quién las suelta, qué se paga con ellas, la comida de los puestos y lo que pasa al caer. Uso:
## godot --headless --fixed-fps 60 --path juego-godot res://pruebas/monedas.tscn

var _fallos := 0
var _e: Node


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Sonido.silencio = true
	Partida.ruta = "user://partida_monedas.json"
	Partida.nueva("Prueba", 0)
	Partida.marcar("bestia_plaza")
	Partida.hora = 0.25
	_reglas()
	_e = load("res://escenas/principal.tscn").instantiate()
	_e.process_mode = PROCESS_MODE_PAUSABLE
	add_child(_e)
	await _pasos(5)
	_e._poner_zona(&"robleda")
	Juego.modo = Juego.Modo.JUGANDO
	_e.hud.portada.visible = false
	await _pasos(30)
	await _criaturas()
	await _puestos()
	await _comer()
	print("MONEDAS: ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(_fallos)


func _ver(que: String, bien: bool) -> void:
	print("  ", "bien " if bien else "FALLA", "  ", que)
	if not bien:
		_fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _reglas() -> void:
	_ver("una moneda, dos monedas", Recursos.lista({"moneda": 1}) == "1 moneda" and Recursos.lista({"madera": 2, "moneda": 6}) == "2 de madera y 6 monedas")
	_ver("lo inofensivo no da; lo fuerte da más, con tope", Recursos.monedas_de(0.5) == 0 and Recursos.monedas_de(1.6) == 1 and Recursos.monedas_de(9.0) == 4 and Recursos.monedas_de(500.0) == Recursos.ajustes.monedas_tope)
	Partida.materiales.moneda = 300
	_ver("en el almacén caben todas y ahí se cobran", Recursos.mover("moneda", 9999) == 300 and Recursos.pagar({"moneda": 5}) and Partida.almacen.moneda == 295)
	Partida.materiales.moneda = 8
	_ver("al morir se pierden las de la bolsa y no las guardadas", Recursos.perder_bolsa() == {"moneda": 8} and Partida.almacen.moneda == 295)
	Partida.almacen = {}


## Vence de verdad a una de cada clase y espera a que las monedas lleguen al héroe.
func _criaturas() -> void:
	var h := Juego.heroe
	for clase: Script in [Murcielago, Babosa, Esqueleto, Lobo, Tocon, Mimico, Conejo]:
		Partida.materiales.moneda = 0
		var b: Bicho = clase.new()
		Juego.zona.add_child(b)
		b.global_position = h.global_position + Vector3(1.4, 0.1, 0)
		await _pasos(3)
		var toca := Recursos.monedas_de(b.vida_maxima)
		if b is Lobo and b.fanfarron:
			toca = 0
		b.morir()
		for i in 600:
			h.invulnerable = 1.0
			h.corazones = h.maximo()
			await get_tree().physics_frame
			if toca > 0 and int(Partida.materiales.moneda) >= toca:
				break
			if toca == 0 and i > 120:
				break
		_ver("%s da %d" % [clase.get_global_name(), toca], int(Partida.materiales.moneda) == toca)
		if is_instance_valid(b):
			b.queue_free()
	Partida.materiales.moneda = 5
	await _pasos(60)
	_ver("se ven en pantalla", _e.hud._monedas.visible and _e.hud._cuantas.text == str(int(Partida.materiales.moneda)))
	Partida.materiales.moneda = 0
	Botin.monedas(30, h.global_position)
	await _pasos(400)
	_ver("un jefe suelta 30 en pocas piezas", int(Partida.materiales.moneda) == 30)


func _puesto(z: float) -> Puesto:
	for i: Node in get_tree().get_nodes_in_group(&"interactivos"):
		if i is Puesto and absf(i.position.z - Juego.zona.punto(0, z).z) < 0.04:
			return i
	return null


func _pulsar(empieza: String) -> void:
	await _pasos(3)
	for b: Button in _e.hud.paneles._abierto.find_children("*", "Button", true, false):
		if b.text.begins_with(empieza):
			b.pressed.emit()
			await _pasos(3)
			return
	_ver("no está el botón " + empieza, false)


func _puestos() -> void:
	var rosa := _puesto(11.4)
	_ver("hay dos puestos en Robleda", rosa != null and rosa.quien != null and _puesto(11.5) != null)
	for p: Puesto in [rosa, _puesto(11.5)]:
		_e._colocar(Transform3D(Basis(), p.global_position + Vector3(0, 0.1, 1.0)))
		await _pasos(20)
		_ver("se llega a %s y se puede pulsar" % p.titulo, p.disponible(Juego.heroe) and _e.hud.get_node("Juego/Hablar").text.ends_with("Comprar comida"))
	Partida.materiales.moneda = 7
	rosa.usar()
	await _pulsar("Castañas")
	_ver("se paga y va a la bolsa", int(Partida.materiales.moneda) == 2 and Recursos.raciones("castanas") == 1)
	await _pulsar("Pan")
	_ver("sin monedas bastantes no se vende", int(Partida.materiales.moneda) == 2 and Recursos.raciones("pan") == 0 and _e.hud.paneles.ocupado())
	await _pulsar("Nada")
	Partida.materiales.moneda = 100
	Partida.comida.castanas = Recursos.ajustes.comida_cabe
	_ver("no se compra más de lo que cabe", not Recursos.comprar("castanas") and int(Partida.materiales.moneda) == 100)
	rosa.quien.visible = false
	rosa.usar()
	await _pasos(3)
	_ver("si Rosa no está, cerrado", "de día" in "".join(_e.hud.paneles._paginas))
	while _e.hud.paneles.ocupado():
		_e.hud.paneles._pasar()
	rosa.quien.visible = true


func _comer() -> void:
	var h := Juego.heroe
	Partida.comida = {"castanas": 2}
	h.corazones = 1
	_e.hud.paneles.abrir_inventario("castanas")
	await _pasos(3)
	var b: Button = get_viewport().gui_get_focus_owner()
	b.pressed.emit()
	await _pasos(5)
	_ver("comer cura dos y gasta una", h.corazones == 3 and Recursos.raciones("castanas") == 1)
	h.corazones = h.maximo()
	_ver("entero, no se gasta", not Recursos.comer("castanas") and Recursos.raciones("castanas") == 1)
	_e.hud.paneles._cerrar()
	Partida.materiales.moneda = 9
	Partida.guardar()
	Partida.nueva("Otra", 0)
	Partida.cargar()
	_ver("se guarda y se recupera", Partida.nombre == "Prueba" and Recursos.raciones("castanas") == 1 and int(Partida.materiales.moneda) == 9)
