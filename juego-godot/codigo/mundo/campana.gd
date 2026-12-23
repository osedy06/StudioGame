class_name Campana
extends StaticBody3D
## Una de las cuatro campanas del claro. Suena al darle con la espada. Cada una tiene su voz.

var clase := "bronce"
var _f: Figura
var _t := 9.0
var _golpe_previo := 0.0


func _ready() -> void:
	add_to_group(&"campanas")
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	var m := Malla.new()
	for x: float in [-1.0, 1.0]:
		m.caja(Vector3(x - 0.13, 0, -0.13), Vector3(x + 0.13, 3.1, 0.13), Vector2(1.5, 0.27))
	m.caja(Vector3(-1.3, 2.9, -0.12), Vector3(1.3, 3.14, 0.12), Vector2(1.5, 0.27))
	var mi := MeshInstance3D.new()
	mi.mesh = m.terminar(load("res://materiales/tabla.tres"))
	add_child(mi)
	_f = Figura.new()
	_f.dibujo = load("res://arte/objetos/campana.png")
	_f.relieve = load("res://arte/objetos/campana_relieve.png")
	_f.alto = 1.35
	_f.position = Vector3(0, 1.45, 0)
	add_child(_f)
	_f._malla.material_override.set_shader_parameter(&"color_golpe", {"bronce": Color(0.5, 0.25, 0.05), "plata": Color(0.45, 0.55, 0.7), "hierro": Color(0.02, 0.02, 0.05), "hueso": Color(0.6, 0.55, 0.42)}[clase])
	_f._malla.material_override.set_shader_parameter(&"golpe", 0.45)
	for x: float in [-1.0, 1.0]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.3, 3, 0.3)
		c.shape = b
		c.position = Vector3(x, 1.5, 0)
		add_child(c)


func _process(delta: float) -> void:
	_t += delta
	_f.rotation.z = sin(_t * 9.0) * 0.4 * exp(-_t * 1.3)
	var h := Juego.heroe
	if is_instance_valid(h) and h._golpe and h._golpe.hecho and _t > 0.5:
		var d := global_position - h.global_position
		if Vector2(d.x, d.z).length() < 2.3 and absf(d.y) < 1.5 and h.adelante().dot((d * Vector3(1, 0, 1)).normalized()) > 0.1:
			sonar()


func sonar() -> void:
	_t = 0.0
	Sonido.tocar("campana_" + clase, 1.0, 0.0)
	Efectos.chispas(global_position + Vector3.UP * 1.9, 18, Color(1, 0.85, 0.5), 5.0)
	Efectos.destello(global_position + Vector3.UP * 2, Color(1, 0.8, 0.5), 2.0, 0.4)
	Juego.sacudir(0.1)
	Juego.campana_sonada.emit(clase, global_position)
