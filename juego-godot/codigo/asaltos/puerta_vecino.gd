class_name PuertaVecino
extends Interactivo
## La puerta de la casa de un vecino, con su campanilla. Se puede llamar: de noche contesta desde dentro según el trato.

const SITIO := Vector3(-1.95, 0, 1.9)     ## el pie de la puerta, desde el punto de la casa
const TIRA := Vector3(-3.25, 0, 2.3)      ## dónde se pone quien toca la campanilla
const CUELGA := Vector3(-3.25, 2.35, 1.62)

var vecino := ""
var como := ""
var se_llama := true                  ## falso si esa puerta ya sirve para entrar
var _campana := CuerpoCampana.nuevo("bronce")
var _t := 99.0


static func nueva(ident: String, nombre: String, llama: bool) -> PuertaVecino:
	var p := PuertaVecino.new()
	p.vecino = ident
	p.como = nombre
	p.se_llama = llama
	p.radio = 1.3
	p.accion = "Llamar a casa de " + nombre
	return p


func _ready() -> void:
	add_to_group(&"campanillas")
	_campana.scale = Vector3.ONE * 0.36
	_campana.position = CUELGA - SITIO
	add_child(_campana)
	var m := Malla.new()
	m.caja(Vector3(-0.04, -0.04, -0.36), Vector3(0.04, 0.04, 0.06), Vector2(1.5, 0.27))
	var brazo := MeshInstance3D.new()
	brazo.mesh = m.terminar(load("res://materiales/tabla.tres"))
	brazo.position = CUELGA - SITIO + Vector3.UP * 0.04
	add_child(brazo)


func _process(delta: float) -> void:
	if _t > 3.0:
		return
	_t += delta
	_campana.mecer(sin(_t * 17.0) * 0.6 * clampf((2.4 - _t) / 1.0, 0.0, 1.0))


func repicar() -> void:
	_t = 0.0
	Sonido.en("campana_bronce", global_position + Vector3.UP * 2.0, 0.5, 34.0, 0.02)


func repicar_si(quien: Vector3) -> void:
	if quien.distance_to(global_position) < 2.2:
		repicar()


func disponible(quien: Node3D) -> bool:
	return se_llama and super(quien)


func usar() -> void:
	Sonido.tocar("madera", 0.4)
	Juego.conversar("", [_contesta()], null, Callable(), false)


func _contesta() -> String:
	if not Asaltos.al_dia().activo.is_empty():
		return "Dentro alguien arrastra un mueble contra la puerta."
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		if v.id == vecino:
			return "No contesta nadie. Estará por el pueblo." if v.visible else Voces.PUERTA[Trato.de(vecino)]
	return "No contesta nadie."
