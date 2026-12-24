class_name Piezas
## Piezas que comparten los laberintos y acertijos.


static func brillante(color: Color, fuerza := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = fuerza
	m.roughness = 1.0
	return m


static func caja(tam: Vector3, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	b.material = material
	mi.mesh = b
	return mi


static func choque(tam: Vector3) -> StaticBody3D:
	var s := StaticBody3D.new()
	s.collision_layer = Capas.SOLIDO
	s.collision_mask = 0
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	c.shape = b
	c.position.y = tam.y / 2
	s.add_child(c)
	return s


static func foco(color: Color, fuerza: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = fuerza
	l.omni_range = alcance
	l.light_specular = 0.0
	return l


## Marca un acertijo como resuelto. Ya no se deshace, tampoco en otra vida.
static func resolver(que: String) -> void:
	if Enigmas.resuelto(que):
		return
	Partida.marcar("acertijo_" + que)
	Sonido.tocar("aprender")
	Juego.sacudir(0.25)


## Cuenco de piedra con fuego o sin él.
class Cuenco extends Node3D:
	var encendido := false
	var _llama: Figura
	var _luz: OmniLight3D
	var _t := 0.0

	func _ready() -> void:
		var m := Malla.new()
		m.caja(Vector3(-0.42, 0, -0.42), Vector3(0.42, 0.18, 0.42), Vector2(1.5, 0.7))
		m.caja(Vector3(-0.22, 0.18, -0.22), Vector3(0.22, 0.8, 0.22), Vector2(1.5, 1.4))
		m.caja(Vector3(-0.5, 0.8, -0.5), Vector3(0.5, 1.02, 0.5), Vector2(1.5, 0.7))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(load("res://materiales/borde.tres"))
		add_child(mi)
		add_child(Piezas.choque(Vector3(0.9, 2.0, 0.9)))
		_llama = Figura.new()
		_llama.dibujo = load("res://arte/objetos/hoguera.png")
		_llama.relieve = load("res://arte/objetos/hoguera_relieve.png")
		_llama.alto = 0.8
		_llama.position = Vector3(0, 0.96, 0)
		add_child(_llama)
		_llama._malla.material_override.set_shader_parameter(&"fuerza_luz", 1.6)
		_luz = Piezas.foco(Color(1, 0.62, 0.3), 0.0, 8.0)
		_luz.position = Vector3(0, 1.9, 0.5)
		add_child(_luz)
		poner(encendido, true)

	func poner(si: bool, sin_ruido := false) -> void:
		if si and not encendido and not sin_ruido:
			Sonido.tocar("llama_prende", 0.7)
			Efectos.chispas(global_position + Vector3.UP * 1.2, 24, Color(1, 0.6, 0.2), 5.0)
		encendido = si
		_llama.visible = si
		_luz.visible = si

	func _process(delta: float) -> void:
		_t += delta
		_luz.light_energy = 2.0 * (1.0 + 0.16 * sin(_t * 11.0 + position.x) + 0.1 * sin(_t * 23.0))


## Palanca que se puede mover todas las veces que se quiera.
class Tirador extends Interactivo:
	var hace := Callable()
	var _brazo := MeshInstance3D.new()

	static func nuevo(que: Callable) -> Tirador:
		var t := Tirador.new()
		t.hace = que
		return t

	func _ready() -> void:
		accion = "Mover la palanca"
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
		_brazo.rotation.z = 0.7
		add_child(_brazo)

	func usar() -> void:
		Sonido.tocar("bloqueo", 0.7)
		var t := create_tween()
		t.tween_property(_brazo, "rotation:z", -0.7, 0.2).set_trans(Tween.TRANS_BACK)
		t.tween_property(_brazo, "rotation:z", 0.7, 0.5)
		hace.call()


## Estatua que hace preguntas. Si se falla, se calla hasta que el jugador se aleja, y luego pregunta otras cosas.
class Guardian extends Interactivo:
	signal convencida
	var id := ""
	var _intento := 0
	var _callada := false
	var _ojos: OmniLight3D

	func _ready() -> void:
		accion = "Tocar la estatua"
		radio = 2.4
		dibujar("objetos/estatua", 3.4, 0.7)
		_ojos = Piezas.foco(Color(0.6, 0.85, 1.0), 0.0, 5.0)
		_ojos.position = Vector3(0, 2.8, 0.8)
		add_child(_ojos)

	func disponible(quien: Node3D) -> bool:
		return super(quien) and not Partida.bandera("verja_" + id)

	func usar() -> void:
		if _callada:
			Sonido.tocar("bloqueo", 0.4)
			Juego.conversar("", ["La piedra está fría. No contesta."], null, Callable(), false)
			return
		_preguntar(Enigmas.preguntas(Partida.vida, _intento), 0)

	func _preguntar(lista: Array, cual: int) -> void:
		if cual >= lista.size():
			_ojos.light_energy = 3.0
			Sonido.tocar("aprender", 0.8)
			convencida.emit()
			return
		_ojos.light_energy = 0.8 + cual * 0.8
		var p: Dictionary = lista[cual]
		var opciones := []
		for o: String in p.opciones:
			opciones.append({"texto": o, "puede": true, "pega": "", "hace": func() -> void:
				if o == p.buena:
					Sonido.tocar("campana_hueso", 0.6)
					_preguntar.call_deferred(lista, cual + 1)
				else:
					_callar()})
		Juego.elegir("«%s»" % p.texto, opciones)

	func _callar() -> void:
		_callada = true
		_intento += 1
		_ojos.light_energy = 0.0
		Sonido.tocar("derrumbe", 0.4)
		Juego.sacudir(0.2)

	func _process(_delta: float) -> void:
		if _callada and is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(global_position) > 9.0:
			_callada = false


## Seto que sale del suelo y se hunde. Hundido, solo asoman sus flores (rojas) o sus setas (moradas).
class Seto extends Node3D:
	const TONOS := [Color(0.95, 0.08, 0.12), Color(0.58, 0.22, 1.0)]
	var color := 0
	var tamano := Vector2(3, 2)
	var fuera := true
	var _matas := Node3D.new()
	var _s: StaticBody3D
	var _t: Tween

	func _ready() -> void:
		var az := RandomNumberGenerator.new()
		az.seed = hash(position)
		add_child(_matas)
		for i in int(tamano.x * 2.0):
			for j in int(tamano.y):
				var p := Vector3((i + 0.5) / 2.0 - tamano.x / 2, -0.05, j + 0.5 - tamano.y / 2) + Vector3(az.randf_range(-0.12, 0.12), 0, az.randf_range(-0.2, 0.2))
				_figura("arbusto", az.randf_range(1.3, 1.6), p, _matas, 0.0)
				if (i + j) % 2 == 0:
					_figura(["flores", "setas"][color], 0.6, p + Vector3(0, 0.75, 0.25), _matas, 0.6)
		for i in 5: # lo que siempre asoma
			_figura(["flores", "setas"][color], 0.42, Vector3((i + 0.5) / 5.0 * tamano.x - tamano.x / 2, 0, az.randf_range(-0.6, 0.6)), self, 0.6)
		_s = Piezas.choque(Vector3(tamano.x, 4, tamano.y))
		add_child(_s)
		poner(fuera, 0.0)

	func _figura(que: String, alto: float, p: Vector3, en: Node3D, tinte: float) -> void:
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/%s.png" % que)
		f.relieve = load("res://arte/objetos/%s_relieve.png" % que)
		f.alto = alto
		f.viento = 0.3
		en.add_child(f)
		f.position = p
		f._malla.material_override.set_shader_parameter(&"color_golpe", TONOS[color])
		f._malla.material_override.set_shader_parameter(&"golpe", tinte)

	func poner(si: bool, tarda: float) -> void:
		fuera = si
		_s.get_child(0).set_deferred(&"disabled", not si)
		if _t:
			_t.kill()
		_matas.visible = true
		if tarda <= 0.0:
			_matas.position.y = 0.0 if si else -2.4
			_matas.visible = si
			return
		_t = create_tween()
		_t.tween_property(_matas, "position:y", 0.0 if si else -2.4, tarda).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		if not si:
			_t.tween_callback(_matas.hide)
		Efectos.polvo(global_position, 8, 0.8, 0.5, 0.8, Color(0.3, 0.4, 0.2))


## Losa del suelo que se hunde al pisarla. Hay que bajarse antes de que vuelva a servir.
class LosaPisada extends Node3D:
	signal pisada
	var _m: MeshInstance3D
	var _dentro := true          ## al cargar la partida encima no cuenta

	func _ready() -> void:
		var marco := Piezas.caja(Vector3(2.0, 0.08, 2.0), load("res://materiales/borde.tres"))
		add_child(marco)
		_m = Piezas.caja(Vector3(1.5, 0.12, 1.5), load("res://materiales/losa.tres"))
		_m.position.y = 0.06
		add_child(_m)
		for i in 4: # una flor de cada color en las esquinas
			var c := Piezas.caja(Vector3(0.22, 0.1, 0.22), Piezas.brillante(Seto.TONOS[i % 2], 0.7))
			c.position = Vector3(0.85 if i in [0, 3] else -0.85, 0.06, 0.85 if i < 2 else -0.85)
			add_child(c)

	func _physics_process(_delta: float) -> void:
		var h := Juego.heroe
		if not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO:
			return
		var d := (h.global_position - global_position).abs()
		var esta := maxf(d.x, d.z) < (0.9 if _dentro else 0.7) and d.y < 0.5
		if esta and not _dentro and h.is_on_floor():
			Sonido.tocar("piedra", 0.9)
			pisada.emit()
		_m.position.y = 0.0 if esta else 0.06
		_dentro = esta
