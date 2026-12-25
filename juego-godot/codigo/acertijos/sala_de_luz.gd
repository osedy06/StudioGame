class_name SalaDeLuz
extends Node3D
## Un rayo entra por la pared del norte y hay que llevarlo, girando espejos, por todos los cristales a la vez.
## Una acanaladura de cobre en el suelo une los espejos: al girar uno gira también aquel hacia el que se estrecha.
## Uno de los espejos no es un espejo: la luz lo atraviesa. El nodo va en el centro de la primera celda (noroeste).

const LADO := 2.0
const ALTO := 1.0

var _d := {}
var _espejos := {}                 ## celda -> Espejo
var _cristales := {}               ## celda -> [figura, luz]
var _rayo := Node3D.new()
var _mat: StandardMaterial3D


class Espejo extends Interactivo:
	signal girado
	var como := 0
	var arrastra: Espejo             ## el que gira con él, si hay
	var _hoja := Node3D.new()
	var _t: Tween

	func _ready() -> void:
		accion = "Girar"
		radio = 1.5
		var pie := Malla.new()
		pie.caja(Vector3(-0.32, 0, -0.32), Vector3(0.32, 0.45, 0.32), Vector2(1.5, 0.7))
		var mi := MeshInstance3D.new()
		mi.mesh = pie.terminar(load("res://materiales/borde.tres"))
		add_child(mi)
		add_child(_hoja)
		var marco := Piezas.caja(Vector3(1.3, 1.2, 0.1), load("res://materiales/tabla.tres"))
		marco.position.y = 1.05
		_hoja.add_child(marco)
		var plata := StandardMaterial3D.new()
		plata.albedo_color = Color(0.72, 0.86, 1.0)
		plata.metallic = 0.4
		plata.roughness = 0.2
		plata.emission_enabled = true
		plata.emission = Color(0.3, 0.42, 0.6)
		var cara := Piezas.caja(Vector3(1.12, 1.02, 0.14), plata)
		cara.position.y = 1.05
		_hoja.add_child(cara)
		add_child(Piezas.choque(Vector3(0.8, 2.0, 0.8)))
		_hoja.rotation.y = _angulo()

	func _angulo() -> float:
		return -PI / 4 if como == 0 else PI / 4

	func disponible(quien: Node3D) -> bool:
		return super(quien) and not Enigmas.resuelto("luz")

	func usar() -> void:
		Sonido.tocar("piedra", 0.8)
		girar()
		if arrastra:
			arrastra.girar()
		girado.emit()

	func girar() -> void:
		como = 1 - como
		if _t:
			_t.kill()
		_t = create_tween()
		_t.tween_property(_hoja, "rotation:y", _angulo(), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ready() -> void:
	add_to_group(&"cambia_en_cada_vida")
	_d = Enigmas.luz(Partida.vida)
	_mat = Piezas.brillante(Color(0.75, 0.92, 1.0), 2.2)
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(_rayo)
	var hecho := Enigmas.resuelto("luz")
	for c: Vector2i in _d.espejos:
		var e := Espejo.new()
		e.como = _d.solucion[c] if hecho else _d.espejos[c]
		e.position = lugar(c)
		e.girado.connect(_mirar)
		add_child(e)
		_espejos[c] = e
	for c: Vector2i in _d.arrastra:
		_espejos[c].arrastra = _espejos[_d.arrastra[c]]
		_canal(lugar(c), lugar(_d.arrastra[c]))
	for c: Vector2i in _d.cristales:
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/cristal.png")
		f.relieve = load("res://arte/objetos/cristal_relieve.png")
		f.alto = 1.5
		f.radio_choque = 0.35
		f.position = lugar(c)
		add_child(f)
		var l := Piezas.foco(Color(0.55, 0.9, 1.0), 2.4, 5.0)
		l.position = lugar(c) + Vector3(0, 1.4, 0.4)
		add_child(l)
		_cristales[c] = [f, l]
	var ojo := Piezas.caja(Vector3(0.7, 0.7, 0.1), _mat)
	ojo.position = lugar(Vector2i(_d.entra, -1)) + Vector3(0, ALTO, 0.06)
	add_child(ojo)
	_mirar()


## La acanaladura de cobre: ancha en el espejo que manda y en punta en el que obedece.
func _canal(a: Vector3, b: Vector3) -> void:
	var v := (b - a).normalized()
	var lado := Vector3(-v.z, 0, v.x)
	var m := Malla.new()
	const TROZOS := 6
	for i in TROZOS:
		var p := a.lerp(b, float(i) / TROZOS) + v * 0.04
		var q := a.lerp(b, float(i + 1) / TROZOS) - v * 0.04
		var gp := lerpf(0.26, 0.05, float(i) / TROZOS)
		var gq := lerpf(0.26, 0.05, float(i + 1) / TROZOS)
		m.cara(p - lado * gp, p + lado * gp, q + lado * gq, q - lado * gq)
	var mi := MeshInstance3D.new()
	var cobre := StandardMaterial3D.new()
	cobre.albedo_color = Color(0.86, 0.5, 0.26)
	cobre.roughness = 0.6
	cobre.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.mesh = m.terminar(cobre)
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func lugar(c: Vector2i) -> Vector3:
	return Vector3(c.x * LADO, 0, c.y * LADO)


func espejo(c: Vector2i) -> Espejo:
	return _espejos[c]


func _mirar() -> void:
	for n in _rayo.get_children():
		n.queue_free()
	var como := {}
	for c: Vector2i in _espejos:
		como[c] = _espejos[c].como
	var t := Enigmas.trazar_luz(_d.entra, como, _d.mentiroso)
	for i in t.puntos.size() - 1:
		var a := lugar(t.puntos[i])
		var b := lugar(t.puntos[i + 1])
		var v := b - a
		var r := Piezas.caja(Vector3(absf(v.x) + 0.09, 0.09, absf(v.z) + 0.09), _mat)
		r.position = (a + b) / 2 + Vector3.UP * ALTO
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rayo.add_child(r)
	var cuantos := 0
	for c: Vector2i in _cristales:
		var si: bool = c in t.pasa
		cuantos += int(si)
		_cristales[c][1].visible = si
		_cristales[c][0]._malla.material_override.set_shader_parameter(&"fuerza_luz", 1.4 if si else 0.0)
	if cuantos == _cristales.size() and not Enigmas.resuelto("luz"):
		Piezas.resolver("luz")
		for c: Vector2i in _cristales:
			Efectos.chispas(to_global(lugar(c)) + Vector3.UP * 1.2, 20, Color(0.6, 0.9, 1.0), 5.0)
