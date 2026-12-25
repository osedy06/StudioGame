class_name Pasos
## Lo que abre y cierra caminos: verjas, palancas y bajadas a otro lugar.


## Verja de hierro. Se levanta cuando se marca su nombre en la partida, y ya no vuelve a caer.
class Verja extends Node3D:
	var id := ""
	var ancho := 3.0
	var alto := 3.3
	var _f: Figura
	var _s := StaticBody3D.new()
	var _t: Tween

	static func nueva(quien: String, metros: float, altura := 3.3) -> Verja:
		var v := Verja.new()
		v.id = quien
		v.ancho = metros
		v.alto = altura
		return v

	func _ready() -> void:
		add_to_group(&"verjas")
		_f = Figura.new()
		_f.dibujo = load("res://arte/objetos/verja.png")
		_f.relieve = load("res://arte/objetos/verja_relieve.png")
		_f.alto = alto
		add_child(_f)
		_s.collision_layer = Capas.SOLIDO
		_s.collision_mask = 0
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(ancho, 5, 0.6)
		c.shape = b
		c.position.y = 2.5
		_s.add_child(c)
		add_child(_s)
		if Partida.bandera("verja_" + id):
			quitar()

	func quitar() -> void:
		_s.collision_layer = 0
		_f.visible = false

	## Con `espera`, la reja tarda ese rato en subir: lo que necesita la cámara para llegar a mirarla.
	func abrir(espera := 0.0) -> void:
		_s.collision_layer = 0
		if _t:
			_t.kill()
		_t = create_tween()
		_t.tween_interval(espera)
		_t.tween_callback(func() -> void:
			Sonido.tocar("derrumbe", 0.7)
			Juego.sacudir(0.25))
		_t.tween_property(_f, "position:y", alto * 0.98, 1.6).set_trans(Tween.TRANS_QUAD)
		_t.tween_callback(func() -> void: _f.visible = false)

	## Cae de golpe a la espalda de quien ha entrado.
	func cerrar() -> void:
		_s.collision_layer = Capas.SOLIDO
		if _t:
			_t.kill()
		_f.visible = true
		_f.position.y = alto * 0.98
		_t = create_tween()
		_t.tween_property(_f, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_t.tween_callback(func() -> void:
			Sonido.tocar("impacto", 0.8)
			Juego.sacudir(0.35)
			Efectos.polvo(global_position, 12, 0.8, 0.6))


## Palanca en la pared. Levanta la verja que lleva su nombre, aunque esté en otra zona.
class Palanca extends Interactivo:
	var id := ""
	var _brazo := MeshInstance3D.new()

	static func nueva(quien: String) -> Palanca:
		var p := Palanca.new()
		p.id = quien
		return p

	func _ready() -> void:
		accion = "Mirar la palanca" if Partida.bandera("verja_" + id) else "Mover la palanca"
		var base := Malla.new()
		base.caja(Vector3(-0.3, 0, -0.2), Vector3(0.3, 0.55, 0.2), Vector2(1.5, 0.7))
		var mi := MeshInstance3D.new()
		mi.mesh = base.terminar(load("res://materiales/borde.tres"))
		add_child(mi)
		var m := Malla.new()
		m.caja(Vector3(-0.05, 0, -0.05), Vector3(0.05, 0.95, 0.05), Vector2(1.5, 0.27))
		m.caja(Vector3(-0.1, 0.9, -0.1), Vector3(0.1, 1.1, 0.1), Vector2(1.5, 0.27))
		_brazo.mesh = m.terminar(load("res://materiales/tabla.tres"))
		_brazo.position.y = 0.5
		_brazo.rotation.z = -0.7 if Partida.bandera("verja_" + id) else 0.7
		add_child(_brazo)

	func usar() -> void:
		if Partida.bandera("verja_" + id):
			Sonido.tocar("bloqueo", 0.4)
			Juego.decir("Ya está movida. Lo que abría sigue abierto.", 3.5)
			return
		Partida.marcar("verja_" + id)
		accion = "Mirar la palanca"
		Sonido.tocar("bloqueo")
		create_tween().tween_property(_brazo, "rotation:z", -0.7, 0.3).set_trans(Tween.TRANS_BACK)
		var aqui := false
		for v: Verja in get_tree().get_nodes_in_group(&"verjas"):
			if v.id == id:
				aqui = true
				v.abrir(0.7)
				Juego.ensenar.emit(v.global_position + Vector3.UP, 2.6)
		if not aqui: # está en otra zona, o no es una verja
			Juego.decir("Algo pesado se mueve, lejos de aquí.", 4.0)


## Bajada (o subida) a otro sitio: se usa y se viaja. "puede" dice si ya se puede; si no, se lee "cerrado".
class Bajada extends Interactivo:
	var zona := &""
	var entrada := &""
	var puede := Callable()
	var cerrado: PackedStringArray = []
	var titulo := ""

	static func nueva(que: String, a: StringName, por: StringName, condicion := Callable(), como := "", textos: PackedStringArray = []) -> Bajada:
		var b := Bajada.new()
		b.accion = que
		b.zona = a
		b.entrada = por
		b.puede = condicion
		b.titulo = como
		b.cerrado = textos
		return b

	func usar() -> void:
		if puede.is_valid() and not puede.call():
			Juego.conversar(titulo, cerrado)
			return
		Sonido.tocar("madera", 0.6)
		Juego.viajar(zona, entrada)
