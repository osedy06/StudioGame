class_name Estacas
## Las piezas de la prueba del pantano: estacas talladas, ruedas para poner la cuenta y la jaula que se abre con ella.

const NOMBRES := {"pez": "Un pez tallado", "garza": "Una garza tallada", "luna": "Una luna tallada"}


static func _poste(en: Node3D, medio: float, alto: float, signo: String) -> void:
	var m := Malla.new()
	m.caja(Vector3(-medio, -1.8, -medio), Vector3(medio, alto, medio), Vector2(1.5, 0.5))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	en.add_child(mi)
	var s := Sprite3D.new()
	s.texture = load("res://arte/objetos/signo_%s.png" % signo)
	s.pixel_size = 0.5 / 16
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.position = Vector3(0, alto - 0.3, medio + 0.02)
	en.add_child(s)


static func _muesca(en: Node3D, y: float, medio: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(medio * 1.5, 0.06, 0.05)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f2dc9a")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = m
	mi.mesh = b
	mi.position = Vector3(0, y, medio + 0.02)
	en.add_child(mi)
	return mi


static func decir(signo: String, n: int) -> String:
	return "%s. Debajo, %s." % [NOMBRES[signo], ["ninguna muesca", "una muesca", "dos muescas", "tres muescas", "cuatro muescas", "cinco muescas"][n]]


class Estaca extends Interactivo:
	var signo := ""
	var sitio := ""
	var cuenta := 1
	var verdad := true
	var _superficie := 0.0

	static func nueva(que: String, donde: String, n: int, cierta: bool, superficie: float) -> Estaca:
		var e := Estaca.new()
		e.signo = que
		e.sitio = donde
		e.cuenta = n
		e.verdad = cierta
		e._superficie = superficie
		return e

	func _ready() -> void:
		accion = "Mirar la estaca"
		radio = 2.4
		add_to_group(&"cambia_en_cada_vida")
		Estacas._poste(self, 0.24, 1.75, signo)
		for i in cuenta:
			Estacas._muesca(self, 1.05 - i * 0.15, 0.24)
		if verdad:
			var r := Reflejo.nuevo(load("res://arte/objetos/estaca_reflejo.png"), 1.9, _superficie, 0.75)
			add_child(r)
			r.seguir(global_position + Vector3(0, 0, 0.26))
		Capas.quitar_reflejo(self) # todas: si no, el agua dibujaría también las que mienten

	func usar() -> void:
		Juego.conversar("Estaca " + sitio, [Estacas.decir(signo, cuenta)])


class Rueda extends Interactivo:
	var signo := ""
	var cuenta := 0
	var _m: Array[MeshInstance3D] = []

	func _ready() -> void:
		accion = "Añadir una muesca"
		radio = 1.0
		add_to_group(&"cambia_en_cada_vida")
		Estacas._poste(self, 0.3, 1.6, signo)
		add_child(Piezas.choque(Vector3(0.6, 2.0, 0.6)))
		for i in 5:
			_m.append(Estacas._muesca(self, 0.95 - i * 0.16, 0.3))
		poner(0)

	func disponible(quien: Node3D) -> bool:
		return super(quien) and not Partida.bandera("estacas")

	func poner(n: int) -> void:
		cuenta = n
		for i in 5:
			_m[i].visible = i < n

	func usar() -> void:
		poner((cuenta + 1) % 6)
		Sonido.tocar("madera", 0.6)


class Jaula extends Node3D:
	var dentro: Interactivo
	var _barras := MeshInstance3D.new()

	func _ready() -> void:
		var base := Malla.new()
		base.caja(Vector3(-0.6, 0, -0.6), Vector3(0.6, 0.7, 0.6), Vector2(1.5, 0.7))
		var mi := MeshInstance3D.new()
		mi.mesh = base.terminar(load("res://materiales/borde.tres"))
		add_child(mi)
		add_child(Piezas.choque(Vector3(1.2, 1.4, 1.2)))
		var m := Malla.new()
		for i in 5:
			for l: float in [-0.5, 0.5]:
				var a := -0.5 + i * 0.25
				m.caja(Vector3(a - 0.03, 0.7, l - 0.03), Vector3(a + 0.03, 1.9, l + 0.03), Vector2(1.5, 0.27))
				m.caja(Vector3(l - 0.03, 0.7, a - 0.03), Vector3(l + 0.03, 1.9, a + 0.03), Vector2(1.5, 0.27))
		m.caja(Vector3(-0.58, 1.9, -0.58), Vector3(0.58, 2.0, 0.58), Vector2(1.5, 0.27))
		_barras.mesh = m.terminar(load("res://materiales/tabla.tres"))
		add_child(_barras)

	func abrir(si: bool, ya := false) -> void:
		dentro.radio = 2.2 if si else 0.0
		if not si:
			return
		if ya:
			_barras.visible = false
			return
		Sonido.tocar("derrumbe", 0.4)
		Efectos.polvo(global_position + Vector3.UP, 24, 0.8, 0.8)
		var t := create_tween()
		t.tween_property(_barras, "position:y", -2.0, 1.2).set_trans(Tween.TRANS_SINE)
