extends Camera3D
## Cámara de la aventura: sigue al héroe y abre el plano para que quepa también la criatura.

@export var inclinacion := 0.61
@export var cerca := 15.0
@export var lejos := 21.5
@export var giro_inicial := 0.12
@export var giro_maximo := 0.7

## Portada: dónde está la cámara y a dónde mira, contando desde el héroe.
const PORTADA_SITIO := Vector3(-2.1, 2.0, 9.9)
const PORTADA_MIRA := Vector3(-2.1, 2.55, -14.0)

var _foco := Vector3(0, 1, 6)
var _distancia := 20.0
var _giro_deseado := 0.12
var _t := 0.0
var _inclinacion := 0.61      ## la de siempre; en los miradores baja
var _hueco := 0.0             ## metros que se abre el plano para no cortar los brazos en alto de la criatura


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_giro_deseado = giro_inicial
	_inclinacion = inclinacion


func colocar_en_heroe() -> void:
	_foco = Juego.heroe.global_position + Vector3.UP
	_giro_deseado = giro_inicial
	_distancia = lejos


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_t += real
	if Juego.modo == Juego.Modo.PORTADA:
		_portada()
		return
	if Juego.modo != Juego.Modo.PAUSA:
		_giro_deseado = clampf(_giro_deseado + Input.get_axis("girar_izquierda", "girar_derecha") * real * 1.3, -giro_maximo, giro_maximo)
	Juego.giro = _suave(Juego.giro, _giro_deseado, 7.0, real)
	var h := Juego.heroe
	if not h:
		return
	var meta := h.global_position + Vector3.UP
	var d := 4.0
	var c := Juego.criatura
	if is_instance_valid(c):
		d = Vector2(c.global_position.x - meta.x, c.global_position.z - meta.z).length()
		var k := clampf(0.42 - maxf(0.0, d - 9.0) * 0.03, 0.1, 0.42) * c.peso_camara if c.despierta() else 0.0
		meta = meta.lerp(c.pies() + Vector3.UP, k)
		d = lerpf(8.0, d, c.peso_camara) if c.despierta() else 8.0
	var alto: bool = Juego.zona is ZonaMapa and Juego.zona.en_mirador(h.global_position)
	inclinacion = _suave(inclinacion, 0.1 if alto else _inclinacion, 1.6, real)
	if alto:
		meta.y += 1.6
	_foco = _foco.lerp(meta, 1.0 - exp(-5.0 * real))
	_distancia = _suave(_distancia, 12.0 if alto else clampf(cerca + (d - 4.0) * 0.75, cerca, lejos), 2.6, real)
	var falta := 0.0
	if is_instance_valid(c) and c.despierta():
		falta = _se_sale(c.pies() + Vector3.UP * c.alto_brazos)
	_hueco = _suave(_hueco, falta, 6.0, real)
	var D := (_distancia + _hueco * 1.1) * (1.0 - Juego.acercar)
	var foco := _foco - Vector3(sin(Juego.giro), 0, cos(Juego.giro)) * _hueco * 0.7
	global_position = foco + Vector3(sin(Juego.giro) * cos(inclinacion), sin(inclinacion), cos(Juego.giro) * cos(inclinacion)) * D
	look_at(foco)
	if Juego.temblor > 0.001:
		var s := Juego.temblor * 0.3
		global_position += Vector3(sin(_t * 71.0), sin(_t * 93.0 + 1.0), 0) * s
		rotate_object_local(Vector3.BACK, sin(_t * 57.0) * s * 0.035)


## Cuántos metros se sale un punto por arriba de la pantalla con el plano de siempre.
func _se_sale(punto: Vector3) -> float:
	var atras := Vector3(sin(Juego.giro) * cos(inclinacion), sin(inclinacion), cos(Juego.giro) * cos(inclinacion))
	var arriba := (Vector3.UP - atras * atras.y).normalized()
	var v := punto - _foco
	var hondo := _distancia - v.dot(atras)
	return clampf(v.dot(arriba) - hondo * tan(deg_to_rad(fov) / 2.0) * 0.94, 0.0, 6.0)


## El héroe de espaldas, a la derecha, mirando su pueblo; la cámara apenas se mece.
func _portada() -> void:
	if not is_instance_valid(Juego.heroe):
		return
	var p := Juego.heroe.global_position
	var mece := Vector3(sin(_t * 0.17) * 0.45, sin(_t * 0.23) * 0.12, 0)
	Juego.giro = 0.0
	global_position = p + PORTADA_SITIO + mece
	look_at(p + PORTADA_MIRA + mece * 0.4)


func _suave(a: float, b: float, k: float, delta: float) -> float:
	return lerpf(a, b, 1.0 - exp(-k * delta))
