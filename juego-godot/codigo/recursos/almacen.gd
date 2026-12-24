class_name Almacen
extends Interactivo
## La puerta de la casa de almacenamiento. Está en ruinas hasta que se arregla con madera; luego guarda lo que no cabe en la bolsa.
## El montón de fuera crece con lo que hay dentro.

var casa: Edificio
var _fuera := Node3D.new()


static func nuevo(edificio: Edificio) -> Almacen:
	var a := Almacen.new()
	a.casa = edificio
	return a


func _ready() -> void:
	radio = 2.2
	add_child(_fuera)
	Partida.guardada.connect(_amontonar)
	_amontonar()


func disponible(quien: Node3D) -> bool:
	accion = "Abrir el almacén" if Recursos.almacen_abierto() else "Mirar la casa vacía"
	return super(quien)


func usar() -> void:
	var a := Recursos.ajustes
	var estado := Partida.estado_edificio(Recursos.ALMACEN, Edificio.Estado.EN_RUINAS)
	if estado == Edificio.Estado.EN_RUINAS:
		Juego.elegir("Una casa vacía. El suelo está seco y las paredes aguantan.", [
			{"texto": "Arreglarla para guardar cosas (%s)" % Recursos.lista(a.arreglar_almacen), "puede": Recursos.alcanza(a.arreglar_almacen),
				"pega": Recursos.lo_que_tengo(a.arreglar_almacen), "hace": _obra.bind(a.arreglar_almacen, Edificio.Estado.RECONSTRUIDO)},
			{"texto": "Dejarla como está", "puede": true, "pega": "", "hace": Callable()}])
	elif estado == Edificio.Estado.REFORZADO:
		Juego.almacen_abierto.emit()
	else:
		Juego.elegir("Almacén", [
			{"texto": "Guardar y sacar cosas", "puede": true, "pega": "", "hace": func() -> void: Juego.almacen_abierto.emit()},
			{"texto": "Reforzarlo para que quepa más (%s)" % Recursos.lista(a.reforzar_almacen), "puede": Recursos.alcanza(a.reforzar_almacen),
				"pega": Recursos.lo_que_tengo(a.reforzar_almacen), "hace": _obra.bind(a.reforzar_almacen, Edificio.Estado.REFORZADO)},
			{"texto": "Nada", "puede": true, "pega": "", "hace": Callable()}])


## Polvo, martillazos y la casa cambia.
func _obra(precio: Dictionary, queda: Edificio.Estado) -> void:
	if not Recursos.pagar(precio):
		return
	Juego.sacudir(0.2)
	for i in 5:
		Efectos.polvo(global_position + Vector3(i * 1.6 - 3.4, 0.6 + (i % 2) * 1.4, 0.3), 12, 1.0, 1.0)
	Sonido.tocar("hacha")
	casa.cambiar_estado(queda)
	await get_tree().create_timer(0.22, false).timeout
	Sonido.tocar("hacha")
	await get_tree().create_timer(0.22, false).timeout
	Sonido.tocar("madera")
	Sonido.tocar("aprender")
	Efectos.chispas(global_position + Vector3.UP * 2.0, 30, Color(1, 0.85, 0.4), 5.0)
	Juego.decir("La casa vuelve a servir." if queda == Edificio.Estado.RECONSTRUIDO else "Vigas nuevas y clavos buenos. Ahora cabe mucho más.", 4.0)
	_amontonar()


## Leña apilada y piedras junto a la puerta, según lo guardado.
func _amontonar() -> void:
	for n in _fuera.get_children():
		n.queue_free()
	if not Recursos.almacen_abierto():
		return
	for i in mini(5, ceili(int(Partida.almacen.get("madera", 0)) / 12.0)):
		_poner("madera", 0.72, Vector3(2.35 + (i % 3) * 0.55 + (i / 3) * 0.28, 0, -1.55 + (i / 3) * 0.45))
	var n := 0
	for que: String in ["hierro", "cristal", "plata"]:
		var hay := int(Partida.almacen.get(que, 0))
		if hay > 0:
			_poner(que, 0.5 + minf(0.35, hay / 80.0), Vector3(4.2 + n * 0.55, 0, -1.4 + (n % 2) * 0.3))
			n += 1


func _poner(que: String, alto: float, donde: Vector3) -> void:
	var f := Figura.new()
	f.dibujo = load("res://arte/objetos/%s.png" % que)
	f.relieve = load("res://arte/objetos/%s_relieve.png" % que)
	f.alto = alto
	f.position = donde
	_fuera.add_child(f)
