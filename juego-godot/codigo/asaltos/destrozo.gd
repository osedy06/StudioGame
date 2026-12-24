class_name Destrozo
extends Node3D
## Lo que le queda a una casa después de un ataque: boquetes en la fachada y en el tejado, tablas partidas y cascotes.
## Es hijo de la casa y se quita solo cuando la arreglan.

const NEGRO := Color(0.075, 0.055, 0.06)

var _casa: Edificio
var _r := RandomNumberGenerator.new()


func _init(casa: Edificio) -> void:
	_casa = casa
	name = "Destrozo"


func _ready() -> void:
	_r.seed = String(_casa.id).hash()
	var s := _casa.escala / 64.0
	var ancho := _casa.frente.get_width() * s
	var alto := _casa.frente.get_height() * s
	_boquete(Transform3D(Basis(), Vector3(ancho * 0.6, alto * 0.42, 0.03)), Vector2(ancho * 0.3, alto * 0.36))
	# el tejado delantero sube hacia atrás
	var cae := atan(1.05)
	var en_tejado := Vector3(ancho * 0.52, alto + 1.05 * 1.25, -1.25) + Vector3(0, 0.7, 0.7).normalized() * 0.16
	_boquete(Transform3D(Basis(Vector3.RIGHT, -PI / 2 + cae), en_tejado), Vector2(0.95, 0.85))
	for i in 7: # tablas y cascotes al pie de la pared
		var tam := Vector3(_r.randf_range(0.5, 1.1), 0.06, _r.randf_range(0.12, 0.18))
		_tabla(tam, Transform3D(Basis.from_euler(Vector3(_r.randf_range(-0.2, 0.2), _r.randf_range(0, TAU), _r.randf_range(-0.25, 0.25))),
			Vector3(ancho * 0.6 + _r.randf_range(-1.3, 1.3), 0.08 + i * 0.015, _r.randf_range(0.3, 1.1))))
	var f := Figura.new()
	f.dibujo = load("res://arte/objetos/rocas.png")
	f.relieve = load("res://arte/objetos/rocas_relieve.png")
	f.alto = 0.8
	f.position = Vector3(ancho * 0.92, 0, 0.55)
	add_child(f)


func _process(_delta: float) -> void:
	if _casa.estado != Edificio.Estado.DANADO:
		queue_free()


## Agujero de borde roto, plano sobre la pared, con tablas partidas cruzadas.
func _boquete(donde: Transform3D, radio: Vector2) -> void:
	var m := Malla.new()
	var n := 15
	var borde := PackedVector3Array()
	for i in n:
		var a := TAU * i / n
		var k := _r.randf_range(0.62, 0.8) if i % 2 else _r.randf_range(0.92, 1.12)
		borde.append(Vector3(cos(a) * radio.x * k, sin(a) * radio.y * k, 0))
	for i in n:
		m.triangulo(Vector3.ZERO, borde[i], borde[(i + 1) % n], Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN)
	var negro := StandardMaterial3D.new()
	negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	negro.albedo_color = NEGRO
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(negro)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = donde
	add_child(mi)
	for i in 5:
		var a := TAU * (i + _r.randf_range(0.1, 0.6)) / 5.0
		var largo := _r.randf_range(0.45, 0.8) * maxf(radio.x, radio.y)
		var giro := Basis.from_euler(Vector3(0, _r.randf_range(-0.35, 0.35), a + _r.randf_range(-0.4, 0.4)))
		_tabla(Vector3(largo, 0.13, 0.05), donde * Transform3D(giro, Vector3(cos(a) * radio.x * 0.82, sin(a) * radio.y * 0.82, 0.05)))


func _tabla(tam: Vector3, donde: Transform3D) -> void:
	var m := Malla.new()
	m.caja(-tam / 2, tam / 2, Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	mi.transform = donde
	add_child(mi)
