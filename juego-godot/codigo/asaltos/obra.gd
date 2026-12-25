class_name Obra
extends Interactivo
## Una casa rota tras un ataque. Los vecinos la arreglan con el tiempo; quien les ayuda con materiales cae mejor.

var casa: StringName


static func nueva(cual: StringName) -> Obra:
	var o := Obra.new()
	o.casa = cual
	o.radio = 2.6
	o.accion = "Mirar la casa rota"
	return o


func disponible(quien: Node3D) -> bool:
	return Partida.ciudad.get("danos", {}).has(String(casa)) and super(quien)


func usar() -> void:
	var a := Asaltos.ajustes
	Juego.elegir("Han apilado los cascotes a un lado. Falta casi todo lo demás.", [
		_opcion("Echar una mano", a.arreglar, Edificio.Estado.RECONSTRUIDO),
		_opcion("Dejarla mejor de lo que estaba", a.reforzar, Edificio.Estado.REFORZADO),
		{"texto": "Dejarlo", "puede": true, "pega": "", "hace": Callable()}])


func _opcion(texto: String, precio: Dictionary, queda: Edificio.Estado) -> Dictionary:
	return {"texto": "%s (%s)" % [texto, Recursos.lista(precio)], "puede": Recursos.alcanza(precio), "pega": Recursos.lo_que_tengo(precio),
		"hace": _levantar.bind(precio, queda)}


func _levantar(precio: Dictionary, queda: Edificio.Estado) -> void:
	if not Recursos.pagar(precio):
		return
	Partida.ciudad.danos.erase(String(casa))
	Partida.poner_estado_edificio(casa, queda)
	Asaltos.apuntar("reconstruidas")
	for s: Dictionary in Asaltos.SITIOS.values():
		if s.casa == casa and s.vive != "":
			Asaltos.caer_mejor(s.vive, Asaltos.ajustes.casa_levantada)
	for v: String in Asaltos.VECINOS:
		if Asaltos.aprecio(v) <= 0 or Trato.hecho(v) < 0:
			Asaltos.caer_mejor(v, 1)
	Partida.guardar()
	Juego.sacudir(0.2)
	for i in 5:
		Efectos.polvo(global_position + Vector3(i * 1.2 - 2.4, 0.6 + (i % 2) * 1.4, -0.6), 12, 1.0, 1.0)
	Sonido.tocar("hacha")
	await get_tree().create_timer(0.25, false).timeout
	Sonido.tocar("hacha")
	Sonido.tocar("aprender")
