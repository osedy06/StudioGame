class_name Cosas
## Las cosas del mundo con las que se puede hacer algo. Todas heredan de Interactivo.


class Letrero extends Interactivo:
	var titulo := "Poste del camino"
	var paginas: PackedStringArray = []
	var dibujo := "objetos/cartel"
	var alto := 1.5
	var al_leer := Callable()

	static func nuevo(que: String, textos: PackedStringArray, imagen := "objetos/cartel", altura := 1.5) -> Letrero:
		var l := Letrero.new()
		l.titulo = que
		l.paginas = textos
		l.dibujo = imagen
		l.alto = altura
		return l

	func _ready() -> void:
		accion = "Leer"
		if dibujo != "":
			dibujar(dibujo, alto, 0.2)

	func usar() -> void:
		if al_leer.is_valid():
			al_leer.call()
		Juego.conversar(titulo, paginas)


class Cofre extends Interactivo:
	var id := ""
	var cerrado_con_llave := false
	var premio := {}                    ## hierro, cristal, esencia, llave, corazon, traje
	var paginas: PackedStringArray = []
	var _f: Figura

	static func nuevo(quien: String, da: Dictionary, textos: PackedStringArray, llave := false) -> Cofre:
		var c := Cofre.new()
		c.id = quien
		c.premio = da
		c.paginas = textos
		c.cerrado_con_llave = llave
		return c

	func _ready() -> void:
		accion = "Abrir"
		_f = dibujar("objetos/cofre", 1.0, 0.5)
		_abierto()

	func _abierto() -> void:
		if Partida.bandera("cofre_" + id):
			_f.mostrar("cofre_abierto")

	func disponible(quien: Node3D) -> bool:
		return super(quien) and not Partida.bandera("cofre_" + id)

	func usar() -> void:
		if cerrado_con_llave:
			if Partida.materiales.llave < 1:
				Sonido.tocar("bloqueo", 0.5)
				Juego.conversar("Cofre viejo", ["Está cerrado con una llave que no tienes."], null, Callable(), false)
				return
			Partida.materiales.llave -= 1
		for k: String in premio:
			if k == "traje":
				Trajes.dar(premio[k])
			elif k == "corazon":
				Partida.corazones_extra += 1
				Juego.heroe.curar(99)
				Juego.heroe.corazones_cambiados.emit(Juego.heroe.corazones)
			else:
				Partida.materiales[k] += premio[k]
		Partida.marcar("cofre_" + id)
		_abierto()
		Sonido.tocar("cofre")
		Efectos.chispas(global_position + Vector3.UP * 0.7, 30, Color(1, 0.85, 0.4), 5.0)
		Efectos.destello(global_position + Vector3.UP, Color(1, 0.8, 0.4), 4.0, 0.6)
		if not paginas.is_empty():
			Juego.conversar("Cofre", paginas)


class Hoguera extends Interactivo:
	var id := "hoguera"
	var texto := "Las brasas calientan. Si caes, despertarás aquí."
	var _t := 0.0
	var _luz: OmniLight3D

	static func nueva(quien: String, frase: String) -> Hoguera:
		var h := Hoguera.new()
		h.id = quien
		h.texto = frase
		return h

	func _ready() -> void:
		accion = "Descansar"
		dibujar("objetos/hoguera", 0.95, 0.55, 1.6)
		_luz = OmniLight3D.new()
		_luz.light_color = Color(1, 0.62, 0.3)
		_luz.omni_range = 9.0
		_luz.light_specular = 0.0
		_luz.position = Vector3(0, 1.2, 0.6)
		add_child(_luz)

	func _process(delta: float) -> void:
		if _luz:
			_t += delta
			_luz.light_energy = 2.4 * (1.0 + 0.16 * sin(_t * 11.0) + 0.1 * sin(_t * 23.0))
			if fmod(_t, 0.25) < delta:
				Efectos.chispas(global_position + Vector3.UP * 0.5, 1, Color(1, 0.6, 0.2), 1.6)

	func usar() -> void:
		Juego.descansado.emit(self)
		Juego.conversar("", [texto], null, Callable(), false)


## Cama de una posada. Se paga con monedas; quien no lleva puede echarse en el banco, que cura a medias.
class Cama extends Interactivo:
	var id := ""
	var a_medias := false
	var al_dormir := ""
	var al_echarte := ""
	var manta := Color.WHITE
	var casera := ""             ## vecina que cobra la cama; sube o baja el precio según el trato, pero nunca la niega

	static func nueva(quien: String, bien: String, regular: String, color: Color, cobra := "") -> Cama:
		var c := Cama.new()
		c.id = quien
		c.al_dormir = bien
		c.al_echarte = regular
		c.manta = color
		c.casera = cobra
		return c

	func _ready() -> void:
		accion = "Descansar"
		_caja(Vector3(-0.7, 0, -1.1), Vector3(0.7, 0.42, 1.1), load("res://materiales/tabla.tres"))
		_caja(Vector3(-0.7, 0, -1.2), Vector3(0.7, 1.05, -1.08), load("res://materiales/tabla.tres"))
		_caja(Vector3(-0.62, 0.42, -1.05), Vector3(0.62, 0.56, 1.02), _tela(Color(0.86, 0.8, 0.68)))
		_caja(Vector3(-0.42, 0.56, -1.0), Vector3(0.42, 0.7, -0.56), _tela(Color(0.95, 0.92, 0.84)))
		_caja(Vector3(-0.67, 0.36, -0.42), Vector3(0.67, 0.62, 1.06), _tela(manta))
		var s := StaticBody3D.new()
		s.collision_layer = Capas.SOLIDO
		s.collision_mask = 0
		var f := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(1.4, 1.2, 2.3)
		f.shape = b
		f.position.y = 0.6
		s.add_child(f)
		add_child(s)

	func _tela(color: Color) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		return m

	func _caja(p0: Vector3, p1: Vector3, material: Material) -> void:
		var m := Malla.new()
		m.caja(p0, p1, Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(material)
		add_child(mi)

	func usar() -> void:
		var precio := _precio()
		var dice: String = Posada.DICE.get(Trato.de(casera), "") if casera != "" else ""
		Juego.elegir("Descansar" + ("" if dice == "" else "\n" + dice), [
			{"texto": "En una cama, por %s" % Recursos.lista(precio), "puede": Recursos.alcanza(precio), "pega": Recursos.lo_que_tengo(precio), "hace": _dormir.bind(false)},
			{"texto": "En el banco, gratis (cura hasta la mitad)", "puede": true, "pega": "", "hace": _dormir.bind(true)},
			{"texto": "Ahora no", "puede": true, "pega": "", "hace": Callable()}])

	func _precio() -> Dictionary:
		return Recursos.ajustes.posada if casera == "" else Trato.precio(casera, Recursos.ajustes.posada)

	func _dormir(gratis: bool) -> void:
		if not gratis and not Recursos.pagar(_precio()):
			return
		a_medias = gratis
		Juego.descansado.emit(self)
		Juego.conversar("", [al_echarte if gratis else al_dormir], null, Callable(), false)


## Piedra con mineral: se pica con el pico. Todo lo que hace está en codigo/recursos/recurso.gd.
class Veta:
	static func nueva(que: String) -> Recurso:
		return Recurso.nuevo(que)


## Escala de cuerda: hay que soltarla desde arriba. Desde entonces se sube y se baja por ella.
class Escala extends Interactivo:
	var id := ""
	var arriba := Vector3.ZERO
	var abajo := Vector3.ZERO
	var _cuerda := MeshInstance3D.new()

	static func nueva(quien: String, a: Vector3, b: Vector3) -> Escala:
		var e := Escala.new()
		e.id = quien
		e.arriba = a
		e.abajo = b
		return e

	func suelta() -> bool:
		return Partida.bandera("escala_" + id)

	func _ready() -> void:
		var alto := arriba.y - abajo.y
		var hacia := (abajo - arriba) * Vector3(1, 0, 1)
		var borde := arriba.lerp(abajo, 0.5)
		_cuerda.position = Vector3(borde.x, 0, borde.z) - global_position * Vector3(1, 0, 1)
		_cuerda.rotation.y = atan2(hacia.x, hacia.z)
		add_child(_cuerda)
		var m := Malla.new()
		if suelta():
			for s: float in [-0.35, 0.35]:
				m.caja(Vector3(s - 0.04, abajo.y - global_position.y, 0.28), Vector3(s + 0.04, arriba.y - global_position.y + 0.1, 0.36), Vector2(1.5, 0.27))
			for i in int(alto / 0.32):
				var y := abajo.y - global_position.y + 0.2 + i * 0.32
				m.caja(Vector3(-0.42, y, 0.25), Vector3(0.42, y + 0.09, 0.39), Vector2(1.5, 0.27))
		else: # enrollada en el borde, con un cabo que cuelga donde no se llega
			m.caja(Vector3(0.18, arriba.y - global_position.y - 0.75, 0.3), Vector3(0.25, arriba.y - global_position.y + 0.1, 0.37), Vector2(1.5, 0.27))
			m.caja(Vector3(0.18, arriba.y - global_position.y + 0.04, -0.1), Vector3(0.25, arriba.y - global_position.y + 0.1, 0.37), Vector2(1.5, 0.27))
			for i in 4:
				m.caja(Vector3(-0.45, arriba.y - global_position.y + i * 0.11, -0.35 + i * 0.05), Vector3(0.45, arriba.y - global_position.y + 0.1 + i * 0.11, 0.05 - i * 0.05), Vector2(1.5, 0.27))
		_cuerda.mesh = m.terminar(load("res://materiales/tabla.tres"))

	func _en(quien: Node3D, p: Vector3) -> bool:
		return quien.global_position.distance_to(p) < 1.5

	func disponible(quien: Node3D) -> bool:
		var sube := _en(quien, arriba)
		accion = "Bajar" if sube and suelta() else "Soltar la escala" if sube else "Subir" if suelta() else "Mirar arriba"
		return sube or _en(quien, abajo)

	func usar() -> void:
		if not suelta() and not _en(Juego.heroe, arriba):
			Juego.conversar("", ["Arriba, en el borde, hay una escala enrollada. Desde aquí no llegas a ella."], null, Callable(), false)
			return
		if not suelta():
			Partida.marcar("escala_" + id)
			Sonido.tocar("madera")
			_cuerda.queue_free()
			_cuerda = MeshInstance3D.new()
			_ready()
			return
		var h := Juego.heroe
		var meta := abajo if _en(h, arriba) else arriba
		Sonido.tocar("paso")
		Juego.trepar(h.global_position, meta)


## Algo que se recoge del suelo una sola vez.
class Hallazgo extends Interactivo:
	var id := ""
	var dibujo := ""
	var al_coger := Callable()

	static func nuevo(quien: String, imagen: String, hace: Callable) -> Hallazgo:
		var h := Hallazgo.new()
		h.id = quien
		h.dibujo = imagen
		h.al_coger = hace
		return h

	func _ready() -> void:
		accion = "Recoger"
		visible = not Partida.bandera("hallazgo_" + id)
		dibujar(dibujo, 0.9)

	func usar() -> void:
		Partida.marcar("hallazgo_" + id)
		visible = false
		Sonido.tocar("cofre")
		Efectos.chispas(global_position + Vector3.UP * 0.6, 24, Color(1, 0.9, 0.6), 5.0)
		al_coger.call()


## Pluma clavada por el jugador, con su nota.
class Pluma extends Interactivo:
	var datos := {}

	func _ready() -> void:
		accion = "Leer la pluma"
		radio = 1.2
		var m := Malla.new()
		m.caja(Vector3(-0.02, 0, -0.02), Vector3(0.02, 0.5, 0.02), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
		mi.rotation.z = 0.25
		add_child(mi)
		var hoja := MeshInstance3D.new()
		var q := PrismMesh.new()
		q.size = Vector3(0.16, 0.5, 0.03)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("7fd0ff") if int(datos.vida) == Partida.vida else Color("b99a6b")
		mat.emission_enabled = true
		mat.emission = mat.albedo_color * 0.35
		q.material = mat
		hoja.mesh = q
		hoja.position = Vector3(-0.17, 0.62, 0)
		hoja.rotation.z = 0.25
		add_child(hoja)

	func usar() -> void:
		var vieja := "" if int(datos.vida) == Partida.vida else " (de otra vida)"
		Juego.conversar("Tu pluma" + vieja, [datos.texto if datos.texto != "" else "(sin nota)"], null, Callable(), false)


static var _dado := {"clase": "", "cuantos": 0, "cuando": -9.0}


## Mete algo en la bolsa y lo dice. Si caen varios seguidos de lo mismo, los cuenta juntos.
static func dar(clase: String, cuantos: int, donde: Vector3) -> void:
	Partida.materiales[clase] += cuantos
	Sonido.tocar("esquiva_perfecta", 0.7)
	Efectos.chispas(donde + Vector3.UP * 0.7, 16, Recursos.COLORES.get(clase, Color(0.6, 0.9, 1.0)), 4.0)
	var seguido: bool = _dado.clase == clase and Partida.tiempo - _dado.cuando < 1.6 and Partida.tiempo >= _dado.cuando
	_dado = {"clase": clase, "cuantos": cuantos + (_dado.cuantos if seguido else 0), "cuando": Partida.tiempo}
	# mientras no se haya visto en el inventario, se dice dónde queda
	var primera := Inventario.es_nuevo(clase)
	Juego.decir("+%s%s" % [Recursos.cuanto(clase, _dado.cuantos) if clase == "moneda" else "%d %s" % [_dado.cuantos, Recursos.NOMBRES[clase]], "  (en el inventario: I)" if primera else ""], 3.0 if primera else 1.8)
