class_name Ambiente
extends Node3D
## Cielo, sol, luna y ciclo de día y noche de una zona al aire libre. Con "fijo" se queda en una sola luz (cuevas, cripta).

## hora, color del sol o la luna, fuerza, color del aire, fuerza del aire, cielo bajo, cielo alto, noche (0 a 1)
const MOMENTOS := [
	[0.00, Color(1.0, 0.70, 0.55), 0.85, Color(0.66, 0.62, 0.92), 0.60, Color(0.62, 0.34, 0.30), Color(0.14, 0.16, 0.38), 0.6],
	[0.08, Color(1.0, 0.90, 0.74), 1.20, Color(0.74, 0.76, 0.98), 0.68, Color(0.66, 0.66, 0.74), Color(0.22, 0.40, 0.72), 0.0],
	[0.25, Color(1.0, 0.97, 0.88), 1.32, Color(0.76, 0.82, 1.00), 0.74, Color(0.58, 0.76, 0.92), Color(0.20, 0.44, 0.80), 0.0],
	[0.40, Color(1.0, 0.90, 0.72), 1.30, Color(0.72, 0.72, 0.98), 0.68, Color(0.74, 0.58, 0.48), Color(0.20, 0.28, 0.60), 0.15],
	[0.48, Color(1.0, 0.80, 0.58), 1.25, Color(0.62, 0.60, 0.95), 0.62, Color(0.40, 0.16, 0.17), Color(0.04, 0.035, 0.12), 1.0],
	[0.56, Color(0.95, 0.50, 0.42), 0.55, Color(0.50, 0.48, 0.92), 0.60, Color(0.22, 0.10, 0.20), Color(0.022, 0.02, 0.075), 1.0],
	[0.60, Color(0.50, 0.62, 1.00), 0.35, Color(0.42, 0.46, 0.95), 0.60, Color(0.09, 0.08, 0.20), Color(0.015, 0.018, 0.07), 1.0],
	[0.68, Color(0.56, 0.70, 1.00), 0.80, Color(0.40, 0.46, 0.98), 0.56, Color(0.06, 0.08, 0.20), Color(0.012, 0.018, 0.07), 1.0],
	[0.90, Color(0.56, 0.70, 1.00), 0.75, Color(0.42, 0.46, 0.98), 0.56, Color(0.08, 0.09, 0.22), Color(0.015, 0.02, 0.08), 1.0],
	[0.96, Color(0.70, 0.60, 0.80), 0.35, Color(0.54, 0.52, 0.94), 0.58, Color(0.30, 0.18, 0.28), Color(0.05, 0.06, 0.18), 0.9],
	[1.00, Color(1.0, 0.70, 0.55), 0.85, Color(0.66, 0.62, 0.92), 0.60, Color(0.62, 0.34, 0.30), Color(0.14, 0.16, 0.38), 0.6]]

const MINUTOS := 14.0
const EXPONE := Vector2(0.75, 1.1)      ## de día y de noche
const SOMBRAS := 1.4                    ## luz de más para lo oscuro, que ACES hunde
const DENSA := 2.2                      ## cuánta bruma con volumen sale de "niebla"

## Minutos reales que dura un día entero.
@export var minutos := MINUTOS
@export var tinte := Color.WHITE       ## matiz de la zona
@export var niebla := 0.006
@export var luciernagas := Vector2(30, 20)

## La pantalla de título tiene su propia hora: siempre atardece. Con -1 manda la de la partida.
static var hora_titulo := -1.0

var fijo := []                          ## una línea como las de MOMENTOS, o vacío
var noche := 0.0
var _sol := DirectionalLight3D.new()
var _relleno := DirectionalLight3D.new()
var _aire := Environment.new()
var aire_espejo := Environment.new()    ## el mismo aire, sin efectos caros, para el reflejo del agua
var _bruma := FogVolume.new()
var _cielo := ShaderMaterial.new()
var _bichos := CPUParticles3D.new()
var _dicho := -1.0
var _alto_bruma := 0.0
var _espera := 0.0


func _ready() -> void:
	_cielo.shader = load("res://sombreadores/cielo.gdshader")
	if fijo.is_empty():
		_cielo.set_shader_parameter(&"horizonte", true)
		for n: String in ["dia", "atardecer", "noche", "alba"]:
			_cielo.set_shader_parameter(n, load("res://arte/cielo/%s.png" % n))
	var s := Sky.new()
	s.sky_material = _cielo
	s.radiance_size = Sky.RADIANCE_SIZE_32
	_aire.background_mode = Environment.BG_SKY
	_aire.sky = s
	_aire.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_aire.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_aire.tonemap_mode = Environment.TONE_MAPPER_ACES
	_aire.tonemap_white = 2.0
	_aire.glow_enabled = true
	_aire.glow_intensity = 0.55
	_aire.glow_strength = 0.9
	_aire.glow_bloom = 0.0
	_aire.glow_hdr_threshold = 1.0
	_aire.ssao_enabled = true
	_aire.ssao_radius = 1.0
	_aire.ssao_intensity = 2.0
	_aire.ssao_light_affect = 0.15
	_aire.fog_enabled = true
	_aire.fog_density = niebla
	_aire.fog_sky_affect = 0.0
	_aire.volumetric_fog_density = 0.0   # toda la pone la bruma, pegada al suelo
	_aire.volumetric_fog_length = 45.0
	_aire.volumetric_fog_ambient_inject = 0.35
	_aire.volumetric_fog_sky_affect = 0.0
	aire_espejo.background_mode = Environment.BG_SKY if fijo.is_empty() else Environment.BG_COLOR # bajo tierra no hay estrellas que reflejar
	aire_espejo.background_color = Color(0.02, 0.03, 0.04)
	aire_espejo.sky = s
	aire_espejo.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire_espejo.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var b := ShaderMaterial.new()
	b.shader = load("res://sombreadores/bruma.gdshader")
	b.set_shader_parameter(&"densidad", niebla * DENSA)
	_bruma.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	_bruma.material = b
	add_child(_bruma)
	var w := WorldEnvironment.new()
	w.environment = _aire
	w.add_to_group(&"ambiente")
	add_child(w)
	_sol.shadow_enabled = true
	_sol.shadow_blur = 0.7
	_sol.shadow_bias = 0.05           # con los de fábrica, la sombra se despega de los pies al mirar desde el norte
	_sol.shadow_normal_bias = 0.8
	_sol.light_specular = 0.5
	_sol.add_to_group(&"sol")
	_sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sol.directional_shadow_max_distance = 52.0
	_sol.directional_shadow_split_1 = 0.45
	add_child(_sol)
	_relleno.light_color = Color(0.45, 0.5, 1.0)
	_relleno.light_energy = 0.22
	_relleno.light_specular = 0.0
	_relleno.rotation = Vector3(-0.44, 1.83, 0)
	add_child(_relleno)
	_poner_bichos()
	_aplicar(true)


static func hora() -> float:
	return hora_titulo if hora_titulo >= 0.0 else Partida.hora


func _poner_bichos() -> void:
	var punto := BoxMesh.new()
	punto.size = Vector3.ONE * 0.05
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.3, 2.0, 0.4)
	punto.material = m
	var curva := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.5, 0.1), Vector2(0.75, 1), Vector2(1, 0)]:
		curva.add_point(p)
	_bichos.mesh = punto
	_bichos.amount = 40
	_bichos.lifetime = 5.0
	_bichos.local_coords = false
	_bichos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bichos.emission_box_extents = Vector3(16, 1.6, 11)
	_bichos.gravity = Vector3.ZERO
	_bichos.spread = 180.0
	_bichos.initial_velocity_min = 0.1
	_bichos.initial_velocity_max = 0.5
	_bichos.scale_amount_curve = curva
	_bichos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bichos)


func _process(delta: float) -> void:
	if fijo.is_empty() and Juego.modo == Juego.Modo.JUGANDO:
		Partida.hora = fposmod(Partida.hora + delta / (minutos * 60.0), 1.0)
	if is_instance_valid(Juego.heroe):
		_bichos.global_position = Juego.heroe.global_position + Vector3(0, 1.8, -1)
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.25
		_aplicar(false)


## Vuelve a encender o apagar todo lo que cambia de noche. La zona lo llama cuando ya está todo puesto.
func refrescar() -> void:
	_aplicar(true)
	Calidad.aplicar()


func _aplicar(todo: bool) -> void:
	var m := fijo if not fijo.is_empty() else mezcla(hora())
	var h := hora()
	_sol.light_color = m[1]
	_sol.light_energy = m[2]
	noche = m[7]
	for a: Environment in [_aire, aire_espejo]:
		a.ambient_light_color = m[3] * tinte
		a.ambient_light_energy = m[4] * lerpf(1.0, SOMBRAS, noche)
	_aire.fog_light_energy = lerpf(0.55, 1.0, m[7])
	_aire.fog_light_color = (m[5] as Color).lerp(m[6], 0.5)
	_bruma.material.set_shader_parameter(&"color", _aire.fog_light_color.lerp(Color.WHITE, 0.35))
	if is_instance_valid(Juego.heroe):
		_alto_bruma = lerpf(_alto_bruma, Juego.heroe.global_position.y, 1.0 if todo else 0.15)
		_bruma.material.set_shader_parameter(&"suelo", _alto_bruma)
	_cielo.set_shader_parameter(&"bajo", Vector3(m[5].r, m[5].g, m[5].b))
	_cielo.set_shader_parameter(&"alto", Vector3(m[6].r, m[6].g, m[6].b))
	_cielo.set_shader_parameter(&"estrellas", m[7])
	var n := smoothstep(0.53, 0.62, h) * (1.0 - smoothstep(0.90, 0.99, h))
	var t := smoothstep(0.36, 0.46, h) * (1.0 - n) if h < 0.75 else (1.0 - n)
	if h < 0.09:
		t = 1.0 - smoothstep(0.0, 0.09, h)
	_cielo.set_shader_parameter(&"peso", Vector3(1.0 - n - t, t, n))
	_cielo.set_shader_parameter(&"es_alba", 0.0 if h > 0.3 and h < 0.75 else 1.0)
	_aire.tonemap_exposure = lerpf(EXPONE.x, EXPONE.y, noche) # ACES aclara el día y hunde lo oscuro: se compensa
	# El sol cruza de lado a lado; la luna repite el viaje. Las sombras nunca caen hacia la cámara.
	var u := h / 0.6 if h < 0.6 else (h - 0.6) / 0.4
	_sol.rotation = Vector3(-lerpf(0.62, 0.95, sin(u * PI)), lerpf(0.95, -0.95, u), 0)
	if not fijo.is_empty():
		_sol.rotation = Vector3(-1.1, 0.35, 0)
	_bichos.emitting = noche > 0.4 and fijo.is_empty()
	if todo or absf(noche - _dicho) > 0.04:
		_dicho = noche
		get_tree().call_group(&"de_noche", &"de_noche", noche)


static func mezcla(h: float) -> Array:
	for i in MOMENTOS.size() - 1:
		var a: Array = MOMENTOS[i]
		var b: Array = MOMENTOS[i + 1]
		if h <= b[0]:
			var k := inverse_lerp(a[0], b[0], h)
			var r := [h]
			for n in range(1, 8):
				r.append(lerp(a[n], b[n], k))
			return r
	return MOMENTOS[0]


static func es_de_noche() -> bool:
	return hora() > 0.58 and hora() < 0.97
