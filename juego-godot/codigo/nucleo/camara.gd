extends Camera3D
## Cámara de la aventura: sigue al héroe y abre el plano para que quepa también la criatura.

@export var inclinacion := 0.61
@export var cerca := 15.0
@export var lejos := 21.5
@export var giro_inicial := 0.12

## Portada: dónde está la cámara y a dónde mira, contando desde el héroe.
const PORTADA_SITIO := Vector3(-2.1, 2.0, 9.9)
const PORTADA_MIRA := Vector3(-2.1, 2.55, -14.0)

var _foco := Vector3(0, 1, 6)
var _distancia := 20.0
var _giro_deseado := 0.12
var _t := 0.0
var _inclinacion := 0.61      ## la de siempre; en los miradores baja
var _alza := 0.0              ## cuánto se empina para mirar por encima de una pared que taparía al héroe
var _alza_deseada := 0.0
var _t_mira := 0.0
var _ensena := Vector3.ZERO
var _t_ensena := 0.0          ## lo que queda de mirar eso en vez de al héroe
var _base := 0.61             ## la inclinación sin contar lo que se empina
var _arriba := 0.0            ## 0, sigue al héroe; 1, mira desde arriba un sitio y no se puede girar
var _arriba_medio := 0.0      ## metros que tienen que caber a cada lado del centro; 0, no mira desde arriba
var _arriba_centro := Vector3.ZERO
var _arriba_lejos := 20.0
var _hueco := 0.0             ## metros que se abre el plano para no cortar los brazos en alto de la criatura


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_giro_deseado = giro_inicial
	_inclinacion = inclinacion
	_base = inclinacion
	Juego.ensenar.connect(func(donde: Vector3, segundos: float) -> void:
		_ensena = donde
		_t_ensena = segundos)
	Juego.mirar_desde_arriba.connect(func(centro: Vector3, medio: float) -> void:
		_arriba_medio = medio
		if medio > 0.0:
			_arriba_centro = centro
			_giro_deseado = roundf(Juego.giro / (PI / 2)) * PI / 2) # recta, y lo más parecida a como miraba


## Con `de_frente` vuelve a mirar al norte; sin él, sigue mirando hacia donde miraba.
func colocar_en_heroe(de_frente := true) -> void:
	_foco = Juego.heroe.global_position + Vector3.UP
	_t_ensena = 0.0
	_arriba = 0.0
	_arriba_medio = 0.0
	if de_frente:
		_giro_deseado = giro_inicial
		Juego.giro = giro_inicial
	_distancia = lejos


func _process(delta: float) -> void:
	var real := delta / maxf(0.001, Engine.time_scale)
	_t += real
	if Juego.modo == Juego.Modo.PORTADA:
		_portada()
		return
	if Juego.modo != Juego.Modo.PAUSA:
		_girar(Input.get_axis("girar_izquierda", "girar_derecha") * real * 1.9)
		if Input.is_action_just_pressed("centrar") and _arriba_medio <= 0.0:
			_giro_deseado = Juego.giro + angle_difference(Juego.giro, giro_inicial)
	Juego.giro = _suave(Juego.giro, _giro_deseado, 7.0, real)
	if absf(Juego.giro) > PI: # la vuelta entera: los dos números saltan juntos y no se nota
		var vuelta := TAU * signf(Juego.giro)
		Juego.giro -= vuelta
		_giro_deseado -= vuelta
	var h := Juego.heroe
	if not h:
		return
	var meta := h.global_position + Vector3.UP
	var d := 4.0
	var c := Juego.criatura
	if is_instance_valid(c):
		d = Vector2(c.global_position.x - meta.x, c.global_position.z - meta.z).length()
		var k := clampf(0.42 - maxf(0.0, d - 9.0) * 0.03, 0.1, 0.42) * c.peso_camara if c.enfocada() else 0.0
		meta = meta.lerp(c.pies() + Vector3.UP, k)
		d = lerpf(8.0, d, c.peso_camara) if c.enfocada() else 8.0
	var alto: bool = Juego.zona is ZonaMapa and Juego.zona.en_mirador(h.global_position)
	_t_ensena = 0.0 if Juego.en_pelea() else _t_ensena - real
	if _t_ensena > 0.0:
		meta = _ensena
		alto = false
	_t_mira -= real
	if _t_mira <= 0.0:
		_t_mira = 0.08
		_alza_deseada = _cuanto_empinar((_ensena if _t_ensena > 0.0 else h.global_position) + Vector3.UP * 1.2, 0.1 if alto else _inclinacion)
	_alza = _suave(_alza, _alza_deseada, 5.0 if _alza_deseada > _alza else 2.0, real)
	_base = _suave(_base, 0.1 if alto else _inclinacion, 1.6, real)
	inclinacion = _base + _alza
	if alto:
		meta.y += 1.6
	_foco = _foco.lerp(meta, 1.0 - exp(-5.0 * real))
	_distancia = _suave(_distancia, 12.0 if alto else clampf(cerca + (d - 4.0) * 0.75, cerca, lejos), 2.6, real)
	var falta := 0.0
	if is_instance_valid(c) and c.enfocada():
		falta = _se_sale(c.pies() + Vector3.UP * c.alto_brazos)
	_hueco = _suave(_hueco, falta, 6.0, real)
	var D := (_distancia + _hueco * 1.1) * (1.0 - Juego.acercar)
	var foco := _foco - Vector3(sin(Juego.giro), 0, cos(Juego.giro)) * _hueco * 0.7
	_arriba = move_toward(_arriba, 1.0 if _arriba_medio > 0.0 else 0.0, real / 0.7)
	var k_arriba := smoothstep(0.0, 1.0, _arriba)
	foco = foco.lerp(_arriba_centro, k_arriba)
	if _arriba_medio > 0.0:
		_arriba_lejos = _arriba_medio / tan(deg_to_rad(fov) / 2.0)
	D = lerpf(D, _arriba_lejos, k_arriba)
	var cae := lerpf(inclinacion, 1.5, k_arriba)
	global_position = foco + Vector3(sin(Juego.giro) * cos(cae), sin(cae), cos(Juego.giro) * cos(cae)) * D
	look_at(foco)
	if Juego.temblor > 0.001:
		var s := Juego.temblor * 0.3
		global_position += Vector3(sin(_t * 71.0), sin(_t * 93.0 + 1.0), 0) * s
		rotate_object_local(Vector3.BACK, sin(_t * 57.0) * s * 0.035)


func _girar(cuanto: float) -> void:
	if _arriba_medio > 0.0:
		return
	_giro_deseado += cuanto * Controles.velocidad_camara * (-1.0 if Controles.invertir_camara else 1.0)


## Con la rueda del ratón pulsada, arrastrar gira la vista.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_MIDDLE and Juego.modo == Juego.Modo.JUGANDO:
		_girar(-e.relative.x * 0.005)


## Lo que hay que subir la cámara para que una pared o una casa no se ponga delante del héroe. Lo estrecho (postes,
## barriles) no cuenta: solo lo que tapa tres líneas a la vez.
func _cuanto_empinar(p: Vector3, base: float) -> float:
	var fuera: Array[RID] = []
	for c: CollisionObject3D in get_tree().get_nodes_in_group(&"invisible"):
		fuera.append(c.get_rid())
	var lado := Vector3(cos(_giro_deseado), 0, -sin(_giro_deseado)) * 0.7
	var espacio := get_world_3d().direct_space_state
	for alza: float in [0.0, 0.15, 0.3, 0.45, 0.6]:
		var i := base + alza
		var atras := Vector3(sin(_giro_deseado) * cos(i), sin(i), cos(_giro_deseado) * cos(i)) * _distancia
		var tapa := true
		for k: float in [0.0, -1.0, 1.0]:
			var rayo := PhysicsRayQueryParameters3D.create(p + lado * k, p + lado * k + atras, Capas.SUELO | Capas.SOLIDO, fuera)
			if espacio.intersect_ray(rayo).is_empty():
				tapa = false
				break
		if not tapa:
			return alza
	return 0.75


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
