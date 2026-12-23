class_name Cosas
## Las cosas del mundo con las que se puede hacer algo. Todas heredan de Interactivo.


class Letrero extends Interactivo:
	var titulo := "Poste del camino"
	var paginas: PackedStringArray = []
	var dibujo := "objetos/cartel"
	var alto := 1.5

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
		Juego.conversar(titulo, paginas)


class Cofre extends Interactivo:
	var id := ""
	var cerrado_con_llave := false
	var premio := {}                    ## hierro, cristal, esencia, llave, corazon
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
			_f._malla.material_override.set_shader_parameter(&"color_golpe", Color.BLACK)
			_f.scale = Vector3(1, 0.72, 1)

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
			if k == "corazon":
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
	var con_fuego := true
	var _t := 0.0
	var _luz: OmniLight3D

	static func nueva(quien: String, frase: String, fuego := true) -> Hoguera:
		var h := Hoguera.new()
		h.id = quien
		h.texto = frase
		h.con_fuego = fuego
		return h

	func _ready() -> void:
		accion = "Descansar"
		if not con_fuego:
			return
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


## Piedra con mineral. Vuelve a llenarse al descansar o al volver a la zona.
class Veta extends Interactivo:
	var clase := "hierro"
	var _icono: Figura

	static func nueva(que: String) -> Veta:
		var v := Veta.new()
		v.clase = que
		return v

	func _ready() -> void:
		accion = "Recoger"
		dibujar("objetos/rocas", 1.0, 0.45)
		_icono = dibujar("objetos/" + clase, 0.75)
		_icono.position = Vector3(0.1, 0.55, 0.1)
		if clase == "cristal":
			var l := OmniLight3D.new()
			l.light_color = Color(0.45, 0.85, 1.0)
			l.light_energy = 1.1
			l.omni_range = 4.0
			l.position.y = 1.0
			_icono.add_child(l)

	func disponible(quien: Node3D) -> bool:
		return super(quien) and _icono.visible

	func usar() -> void:
		_icono.visible = false
		Cosas.dar(clase, 1, global_position)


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
		else: # enrollada en el borde
			for i in 4:
				m.caja(Vector3(-0.45, arriba.y - global_position.y + i * 0.11, -0.35 + i * 0.05), Vector3(0.45, arriba.y - global_position.y + 0.1 + i * 0.11, 0.05 - i * 0.05), Vector2(1.5, 0.27))
		_cuerda.mesh = m.terminar(load("res://materiales/tabla.tres"))

	func _en(quien: Node3D, p: Vector3) -> bool:
		return quien.global_position.distance_to(p) < 1.5

	func disponible(quien: Node3D) -> bool:
		var sube := _en(quien, arriba)
		accion = "Bajar" if sube and suelta() else "Soltar la escala" if sube else "Subir"
		return sube or (suelta() and _en(quien, abajo))

	func usar() -> void:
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


static func dar(clase: String, cuantos: int, donde: Vector3) -> void:
	Partida.materiales[clase] += cuantos
	Sonido.tocar("esquiva_perfecta", 0.7)
	Efectos.chispas(donde + Vector3.UP * 0.7, 16, Color(0.6, 0.9, 1.0) if clase != "hierro" else Color(0.9, 0.85, 0.8), 4.0)
	Juego.decir("+%d %s" % [cuantos, {"hierro": "hierro", "cristal": "cristal", "esencia": "esencia de alma", "llave": "llave"}[clase]], 1.8)
