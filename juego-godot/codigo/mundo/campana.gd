class_name Campana
extends StaticBody3D
## Una de las cuatro campanas del claro. Suena al darle con la espada. Cada una tiene su voz.

var clase := "bronce"
var _f: CuerpoCampana
var _t := 9.0
var _golpe_previo := 0.0
var _tiembla := 0.0


func _ready() -> void:
	add_to_group(&"campanas")
	collision_layer = Capas.SOLIDO
	collision_mask = 0
	add_child(CuerpoCampana.armazon(1.0, 3.0))
	_f = CuerpoCampana.nuevo(clase)
	_f.position = Vector3(0, 2.8, 0)
	add_child(_f)
	for x: float in [-1.0, 1.0]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.3, 3, 0.3)
		c.shape = b
		c.position = Vector3(x, 1.5, 0)
		add_child(c)


func _process(delta: float) -> void:
	_t += delta
	_f.mecer(sin(_t * 7.0) * 0.5 * exp(-_t * 1.0))
	var h := Juego.heroe
	if is_instance_valid(h) and h._golpe and h._golpe.hecho and _t > 0.5:
		var d := global_position - h.global_position
		if Vector2(d.x, d.z).length() < 2.3 and absf(d.y) < 1.5 and h.adelante().dot((d * Vector3(1, 0, 1)).normalized()) > 0.1:
			sonar()
	_diapason(delta)


## El hierro de dos puntas del jardín tiembla cerca de las campanas que le duelen a la bestia.
func _diapason(delta: float) -> void:
	_tiembla -= delta
	var h := Juego.heroe
	if _tiembla > 0.0 or not Partida.bandera("cofre_jardin") or not is_instance_valid(h) or Juego.modo != Juego.Modo.JUGANDO:
		return
	if h.global_position.distance_to(global_position) < 4.5 and Juego.zona.id == &"bosque" and clase in Mundo.actual.campanas_buenas:
		_tiembla = 0.9
		Sonido.en("nota_4", h.global_position, 0.35)
		Efectos.chispas(h.global_position + Vector3.UP * 1.0, 5, Color(0.7, 0.95, 1.0), 2.2)


func sonar() -> void:
	_t = 0.0
	Sonido.tocar("campana_" + clase, 1.0, 0.0)
	Efectos.chispas(global_position + Vector3.UP * 1.9, 18, Color(1, 0.85, 0.5), 5.0)
	Efectos.destello(global_position + Vector3.UP * 2, Color(1, 0.8, 0.5), 2.0, 0.4)
	Juego.sacudir(0.1)
	Juego.campana_sonada.emit(clase, global_position)
