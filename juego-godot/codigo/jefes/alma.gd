class_name Alma
extends Node3D
## Fuego fatuo que persigue despacio al héroe. Un espadazo lo deshace; si llega a tocarlo, hace daño.

var velocidad := 2.3
var _t := 0.0
var _v := Vector3.ZERO
var _fuera := false


func _ready() -> void:
	add_to_group(&"almas")
	_t = Juego.uno_de(0.0, 6.0)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 1.1)
	q.center_offset.y = 0.3
	q.material = ShaderMaterial.new()
	q.material.shader = load("res://sombreadores/fuego.gdshader")
	q.material.set_shader_parameter(&"frio", 1.0)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.4, 0.65, 1.0)
	l.light_energy = 1.3
	l.omni_range = 4.0
	l.light_specular = 0.0
	add_child(l)
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK)


func _physics_process(delta: float) -> void:
	var h := Juego.heroe
	if _fuera or not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO:
		return
	_t += delta
	var d := h.global_position + Vector3.UP * (1.0 + sin(_t * 2.6) * 0.18) - global_position
	var plano := d * Vector3(1, 0, 1)
	# no viene en línea recta: se mece de lado a lado
	var quiere := (plano.normalized() + Vector3(plano.z, 0, -plano.x).normalized() * sin(_t * 1.7) * 0.55) * velocidad
	_v = _v.lerp(quiere, 1.0 - exp(-3.0 * delta))
	global_position += (_v + Vector3.UP * d.y * 2.0) * delta
	if h._golpe and h._golpe.hecho and plano.length() < 2.2 and h.adelante().dot(-plano.normalized()) > 0.2:
		deshacer()
	elif plano.length() < 0.6 and h.vivo and h.recibir_golpe(global_position, 1.0) != &"nada":
		deshacer()


func deshacer() -> void:
	if _fuera:
		return
	_fuera = true
	Sonido.tocar("alma_muere")
	Efectos.chispas(global_position, 22, Color(0.45, 0.7, 1), 5.0)
	Efectos.destello(global_position, Color(0.5, 0.7, 1), 2.5, 0.3)
	queue_free()
