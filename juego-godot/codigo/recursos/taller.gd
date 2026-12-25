class_name Taller
## Lo que Bruno sabe hacer: templar la espada, reforzar la ropa, mejorar las herramientas y volver a afilarlas.
## Se paga con lo de la bolsa y, si falta, con lo del almacén.

static func abrir() -> void:
	var a := Recursos.ajustes
	var trato := Trato.de("bruno")
	if trato == "enfadado": # lo justo para no dejar a nadie sin herramientas
		_solo_afilar()
		return
	var de_la_espada := Trato.precio("bruno", a.espada)
	var templada: bool = Partida.espada == "templada"
	var opciones := [_opcion("Templar la espada", de_la_espada, "" if not templada else "Ya llevas la mejor que sé hacer.", func() -> void:
		Recursos.pagar(de_la_espada)
		Partida.espada = "templada"
		_hecho("Templada con cristal. Ahora sí corta. Y si la dejas coger impulso, verás cómo se enciende."))]
	for que: String in Recursos.HERRAMIENTAS:
		var n := Recursos.nivel(que)
		if n == 0:
			continue
		var gastada: bool = Partida.herramientas[que].uso >= a.dura[n] * 0.3
		if gastada:
			opciones.append(_afilar(que))
		var precio := Trato.precio("bruno", Recursos.precio_mejora(que))
		if not precio.is_empty():
			opciones.append(_opcion("Forjar un %s" % Recursos.HERRAMIENTAS[que][n + 1], precio, "", func() -> void:
				Recursos.mejorar(que, precio)
				_hecho("Mira cómo pesa. Con esto, donde dabas dos golpes darás uno." if n == 1 else "Plata en el filo. No he hecho otra igual, ni creo que haga más.")))
	if Partida.traje != "viaje":
		var de_coser := Trato.precio("bruno", a.coser)
		opciones.append(_opcion("Coser almas a la ropa", de_coser, "" if not Trajes.cosido(Partida.traje) else "Esa ya lleva todas las que aguanta.", func() -> void:
			Recursos.pagar(de_coser)
			Partida.marcar("cosido_" + Partida.traje)
			_hecho("No me mires así, el hilo es hilo. Lo que esa ropa sabía hacer, ahora lo hace mejor.")))
	opciones.append({"texto": "Nada, gracias", "puede": true, "pega": "", "hace": Callable()})
	Juego.elegir("La forja de Bruno" + {"frio": "\n«Hoy el carbón está caro. Para ti.»", "amigo": "\n«Precio de amigo. No se lo cuentes a Rosa.»"}.get(trato, ""), opciones)


static func _afilar(que: String) -> Dictionary:
	var precio := Trato.precio("bruno", Recursos.ajustes.reparar[Recursos.nivel(que)])
	return _opcion("Afilar el %s" % que, precio, "", func() -> void:
		Recursos.reparar(que, precio)
		_hecho("Como el primer día. O mejor, que el primer día no lo vi."))


static func _solo_afilar() -> void:
	var opciones := []
	for que: String in Recursos.HERRAMIENTAS:
		var n := Recursos.nivel(que)
		if n > 0 and Partida.herramientas[que].uso >= Recursos.ajustes.dura[n] * 0.3:
			opciones.append(_afilar(que))
	opciones.append({"texto": "Irse", "puede": true, "pega": "", "hace": Callable()})
	Juego.elegir("La forja de Bruno\n«Te afilo lo que lleves, y porque es mi oficio. Lo demás, el día que me demuestres que te importa este pueblo.»", opciones)


static func _opcion(texto: String, precio: Dictionary, impide: String, hace: Callable) -> Dictionary:
	return {"texto": "%s (%s)" % [texto, Recursos.lista(precio)], "puede": impide == "" and Recursos.alcanza(precio),
		"pega": impide if impide != "" else Recursos.lo_que_tengo(precio), "hace": hace}


static func _hecho(frase: String) -> void:
	Partida.guardar()
	Sonido.tocar("bloqueo")
	Sonido.tocar("aprender")
	Juego.conversar("Bruno, el herrero", [frase], load("res://arte/retratos/bruno.png"), Callable(), false)
