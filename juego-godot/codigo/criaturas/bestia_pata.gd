class_name BestiaPata
extends Node3D
## Una pata: busca un sitio firme donde pisar y se dobla sola por la rodilla para llegar a él.

const ANILLOS := 24
const LADOS := 12

static var _tubo: ArrayMesh

var indice := 0
var lado := 1.0
var grupo := 0
var delantera := false
var talla := 1.0
var cadera := Vector3.ZERO     ## enganche en el cuerpo
var hogar := Vector3.ZERO      ## dónde le gusta pisar, relativo al cuerpo
var hueso_a := 1.0
var hueso_b := 1.0

var pie := Vector3.ZERO
var desde := Vector3.ZERO
var hasta := Vector3.ZERO
var avance := 1.0              ## 1 = apoyada
var dura := 0.2
var sube := 0.5
var rumbo := 0.0
var mando := Vector3.INF       ## la garra va a este punto del cuerpo (al atacar); INF = pisa el suelo
var peso_mando := 0.0
var en_aire := false
var _ultimo_mando := Vector3.ZERO

var _malla: MeshInstance3D
var _mano: MeshInstance3D
var _placa: MeshInstance3D
var _escala_mano := 1.0
var _piel: ShaderMaterial
var _contorno: ShaderMaterial


func montar(piel_cuerpo: Material, piezas: Dictionary) -> void:
	top_level = true
	if not _tubo:
		_tubo = _hacer_tubo()
	_piel = ShaderMaterial.new()
	_piel.shader = preload("res://sombreadores/bestia_pata_piel.gdshader")
	_contorno = ShaderMaterial.new()
	_contorno.shader = preload("res://sombreadores/bestia_pata_contorno.gdshader")
	_piel.next_pass = _contorno
	for m: ShaderMaterial in [_piel, _contorno]:
		m.set_shader_parameter(&"grueso", 1.25 if delantera else 0.92)
		m.set_shader_parameter(&"talla", talla)
	_malla = MeshInstance3D.new()
	_malla.mesh = _tubo
	_malla.material_override = _piel
	_malla.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	add_child(_malla)
	_escala_mano = talla * (1.3 if delantera else 1.02)
	_mano = _pieza(piezas.mano, piel_cuerpo, _escala_mano)
	if delantera:
		_placa = _pieza(piezas.placa, piel_cuerpo, talla)


func _pieza(malla: Mesh, mat: Material, escala: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.scale = Vector3.ONE * escala
	add_child(m)
	return m


func _hacer_tubo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ANILLOS:
		var t := r / float(ANILLOS - 1)
		for s in LADOS + 1:
			var q := s / float(LADOS)
			var oscuro := clampf(0.62 - t * 0.9, 0, 1) if t < 0.5 else clampf((t - 0.5) * 1.9 - 0.1, 0, 1)
			st.set_color(Color(0, oscuro, 0))
			st.set_uv(Vector2(q, t))
			st.set_normal(Vector3(sin(q * TAU), 0, cos(q * TAU)))
			st.add_vertex(Vector3(sin(q * TAU) * 0.2, t * 2.4, cos(q * TAU) * 0.2))
	for r in ANILLOS - 1:
		for s in LADOS:
			var k := r * (LADOS + 1) + s
			for n: int in [k, k + LADOS + 1, k + 1, k + 1, k + LADOS + 1, k + LADOS + 2]:
				st.add_index(n)
	return st.commit()


func ajustar(nombre: StringName, valor: Variant) -> void:
	_piel.set_shader_parameter(nombre, valor)


## La garra se pone al rojo: este golpe va en serio.
func encender(si: bool) -> void:
	if not si:
		_mano.material_overlay = null
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.6, 0.45, 0.1, 0.65)
	_mano.material_overlay = m


## Dónde está la garra ahora mismo.
func garra() -> Vector3:
	return _mano.global_position


## Coloca la pata entre la cadera y el pie (cinemática inversa de dos huesos).
func resolver(marco: Transform3D, rumbo_cuerpo: float) -> void:
	var c := marco * cadera
	var suelo := pie
	var arriba := Vector3.UP
	if mando != Vector3.INF:
		_ultimo_mando = marco * mando
	if peso_mando > 0.0:
		suelo = pie.lerp(_ultimo_mando, smoothstep(0.0, 1.0, peso_mando))
		var atras := -Vector3(sin(rumbo_cuerpo), 0, cos(rumbo_cuerpo)) + Vector3(0, 0.3, 0)
		arriba = Vector3.UP.lerp(atras, peso_mando).normalized()
	var fuerte := peso_mando > 0.5
	var polo := Basis(Vector3.UP, rumbo_cuerpo) * Vector3(lado * (0.9 if fuerte else 0.55), 0.1 if fuerte else 1.1, [0.1, -0.1, -0.35][indice / 2])
	var tobillo := suelo + arriba * 0.12 * talla
	var d := tobillo - c
	var L := maxf(0.01, d.length())
	d /= L
	var estira := maxf(1.0, L / ((hueso_a + hueso_b) * 0.985))
	var a := hueso_a * estira
	var b := hueso_b * estira
	L = maxf(L, absf(a - b) + 0.05)
	var ca := clampf((a * a + L * L - b * b) / (2 * a * L), -1, 1)
	var pl := (polo - d * polo.dot(d)).normalized()
	var rodilla := c + d * a * ca + pl * a * sqrt(1 - ca * ca)
	global_transform = Transform3D(Basis.IDENTITY, c)
	for m: ShaderMaterial in [_piel, _contorno]:
		m.set_shader_parameter(&"cadera", Vector3.ZERO)
		m.set_shader_parameter(&"rodilla", rodilla - c)
		m.set_shader_parameter(&"tobillo", tobillo - c)
		m.set_shader_parameter(&"polo", pl)
	var x := Vector3(cos(rumbo), 0, -sin(rumbo))
	x = (x - arriba * x.dot(arriba)).normalized()
	_mano.global_transform = Transform3D(Basis(x, arriba, x.cross(arriba)).scaled_local(Vector3.ONE * _escala_mano), suelo)
	if _placa:
		var f := (tobillo - rodilla).normalized()
		var o := (pl - f * pl.dot(f)).normalized()
		_placa.global_transform = Transform3D(Basis(o.cross(f), o, f).scaled_local(Vector3.ONE * talla), rodilla.lerp(tobillo, 0.5) + o * 0.07 * talla)
