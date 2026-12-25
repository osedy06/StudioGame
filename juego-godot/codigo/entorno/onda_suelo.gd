class_name OndaSuelo
extends MeshInstance3D
## Onda de choque del pisotón: sube y baja por el terreno, empuja escombros y daña al héroe si está en el suelo.

const PASOS := 64

var alcance := 7.5
var velocidad := 9.0
var sube := 99.0                     ## a quien esté más alto que esto sobre el origen no le llega
var agua := false                     ## corre por el agua, sin mirar el fondo
var _t := 0.0
var _hecho := false
var _ultimo := 0.0
var _tope := PackedFloat32Array()   ## hasta dónde llega en cada dirección (un muro la corta)
var _malla := ImmediateMesh.new()


func _ready() -> void:
	add_to_group(&"temporales")
	mesh = _malla
	material_override = ShaderMaterial.new()
	material_override.shader = preload("res://sombreadores/onda.gdshader")
	material_override.set_shader_parameter(&"vueltas", roundf(alcance * 9.0))
	material_override.set_shader_parameter(&"agua", agua)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_medir.call_deferred()


func _medir() -> void:
	if agua:
		_tope.resize(PASOS)
		_tope.fill(alcance)
		return
	var espacio := get_world_3d().direct_space_state
	var o := global_position + Vector3.UP * 0.45
	for i in PASOS:
		var a := i * TAU / PASOS
		var r := PhysicsRayQueryParameters3D.create(o, o + Vector3(sin(a), 0, cos(a)) * alcance, Capas.ROMPIBLE | Capas.SOLIDO | Capas.SUELO)
		var q := espacio.intersect_ray(r)
		_tope.append(o.distance_to(q.position) if q else alcance)


func _physics_process(delta: float) -> void:
	if _tope.is_empty():
		return
	_t += delta
	var radio := 0.5 + _t * velocidad
	if radio > alcance:
		queue_free()
		return
	var h: Heroe = Juego.heroe
	if h and not _hecho:
		var d := h.global_position - global_position
		var lejos := Vector2(d.x, d.z).length()
		var i := posmod(roundi(atan2(d.x, d.z) / TAU * PASOS), PASOS)
		if absf(lejos - radio) < 0.5 and lejos > 2.0 and d.y > -1.2 and d.y < sube and h.global_position.y - Juego.suelo_en(h.global_position.x, h.global_position.z, h.global_position.y + 0.3) < 0.4 and _tope[i] > lejos - 0.3:
			_hecho = true
			h.recibir_golpe(global_position, 1.0)
	if radio - _ultimo > 0.6:
		_ultimo = radio
		for n in 6:
			var i := Juego.azar.randi_range(0, PASOS - 1)
			if _tope[i] > radio and not agua:
				var a := i * TAU / PASOS
				var p := global_position + Vector3(sin(a), 0, cos(a)) * radio
				p.y = Juego.suelo_en(p.x, p.z, p.y + 2.0)
				Efectos.grava(p, 3, 2.5)
		for e: Escombro in Escombro.activos:
			var d := e.global_position - global_position
			if absf(d.length() - radio) < 0.6:
				e.sleeping = false
				e.apply_central_impulse((d.normalized() * 2.0 + Vector3.UP * 3.0) * e.mass)


func _process(_delta: float) -> void:
	_malla.clear_surfaces()
	if _tope.is_empty():
		return
	var k := _t * velocidad / alcance
	var radio := 0.5 + _t * velocidad
	var alto := 0.75 * (1.0 - k * k)
	var perfil := [[-0.75, 0.03], [-0.2, 0.45], [0.0, 1.25], [0.12, 0.02]]
	var filas := []
	for i in PASOS:
		var a := i * TAU / PASOS
		var s := Vector3(sin(a), 0, cos(a))
		var y := 0.0 if agua else Juego.suelo_en(global_position.x + s.x * radio, global_position.z + s.z * radio, global_position.y + 2.0) - global_position.y
		var pico := 1.0 + 0.12 * sin(i * TAU * 5.0 / PASOS + k * 9.0)
		var fila := PackedVector3Array()
		for p: Array in perfil:
			fila.append(s * maxf(0.05, radio + p[0] * (1.0 - k * 0.7)) + Vector3.UP * (y + 0.04 + p[1] * alto * (pico if p[1] > 0.1 else 1.0)))
		filas.append([fila, _tope[i] > radio, y])
	_malla.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var alguno := false
	for i in PASOS:
		var A: Array = filas[i]
		var B: Array = filas[(i + 1) % PASOS]
		if not (A[1] and B[1]) or absf(A[2] - B[2]) > 0.5:
			continue
		alguno = true
		for j in 3:
			for v: Array in [[A, j], [B, j], [A, j + 1], [B, j], [B, j + 1], [A, j + 1]]:
				_malla.surface_set_uv(Vector2((i + (1 if is_same(v[0], B) else 0)) / float(PASOS), v[1] / 3.0))
				_malla.surface_add_vertex(v[0][0][v[1]])
	if not alguno:
		for n in 3:
			_malla.surface_add_vertex(Vector3.ZERO)
	_malla.surface_end()
