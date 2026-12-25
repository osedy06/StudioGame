class_name Taller
## Lo que Bruno sabe hacer: templar la espada, reforzar la ropa, mejorar las herramientas y volver a afilarlas.
## Se paga con lo de la bolsa y, si falta, con lo del almacén.

static func abrir() -> void:
	var a := Recursos.ajustes
	var templada: bool = Partida.espada == "templada"
	var opciones := [_opcion("Templar la espada", a.espada, "" if not templada else "Ya llevas la mejor que sé hacer.", func() -> void:
		Recursos.pagar(a.espada)
		Partida.espada = "templada"
		_hecho("Templada con cristal. Ahora sí corta. Y si la dejas coger impulso, verás cómo se enciende."))]
	for que: String in Recursos.HERRAMIENTAS:
		var n := Recursos.nivel(que)
		if n == 0:
			continue
		var gastada: bool = Partida.herramientas[que].uso >= a.dura[n] * 0.3
		if gastada:
			opciones.append(_opcion("Afilar el %s" % que, a.reparar[n], "", func() -> void:
				Recursos.reparar(que)
				_hecho("Como el primer día. O mejor, que el primer día no lo vi.")))
		var precio := Recursos.precio_mejora(que)
		if not precio.is_empty():
			opciones.append(_opcion("Forjar un %s" % Recursos.HERRAMIENTAS[que][n + 1], precio, "", func() -> void:
				Recursos.mejorar(que)
				_hecho("Mira cómo pesa. Con esto, donde dabas dos golpes darás uno." if n == 1 else "Plata en el filo. No he hecho otra igual, ni creo que haga más.")))
	if Partida.traje != "viaje":
		opciones.append(_opcion("Coser almas a la ropa", a.coser, "" if not Trajes.cosido(Partida.traje) else "Esa ya lleva todas las que aguanta.", func() -> void:
			Recursos.pagar(a.coser)
			Partida.marcar("cosido_" + Partida.traje)
			_hecho("No me mires así, el hilo es hilo. Lo que esa ropa sabía hacer, ahora lo hace mejor.")))
	opciones.append({"texto": "Nada, gracias", "puede": true, "pega": "", "hace": Callable()})
	Juego.elegir("La forja de Bruno", opciones)


static func _opcion(texto: String, precio: Dictionary, impide: String, hace: Callable) -> Dictionary:
	return {"texto": "%s (%s)" % [texto, Recursos.lista(precio)], "puede": impide == "" and Recursos.alcanza(precio),
		"pega": impide if impide != "" else Recursos.lo_que_tengo(precio), "hace": hace}


static func _hecho(frase: String) -> void:
	Partida.guardar()
	Sonido.tocar("bloqueo")
	Sonido.tocar("aprender")
	Juego.conversar("Bruno, el herrero", [frase], load("res://arte/retratos/bruno.png"), Callable(), false)
