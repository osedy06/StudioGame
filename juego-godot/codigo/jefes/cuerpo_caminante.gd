class_name CuerpoCaminante
extends Node3D
## Cuerpo PROVISIONAL de El Que Camina: un islote con cuatro patas de zancuda y cuello de garza, hecho por código. Cuando lleguen
## las láminas se cambia este archivo y nada más. Solo mueve el cuerpo; no sabe pelear. Mira hacia +z, con el origen en el agua.
## Se le dice cómo está con alza, hunde, ladea, cabeza y pico, y seguir(delta) en cada cuadro.

const PIEL := Color(0.4, 0.45, 0.4)
const RADIO := Vector2(3.1, 2.7)         ## del islote, a los lados y a lo largo
const PATAS: Array[Vector3] = [Vector3(-1.7, 0, 1.5), Vector3(1.7, 0, 1.5), Vector3(-1.7, 0, -1.5), Vector3(1.7, 0, -1.5)]
const LARGO_PICO := 1.5

var alza := 0.0                          ## 0, echado con el lomo a ras de agua · 1, de pie
var hunde := 0.0                         ## 1, bajo el agua del todo
var ladea := 0.0                         ## se levanta de delante (radianes)
var cabeza := Vector3.ZERO               ## dónde quiere la punta del pico
var baja_pico := 0.0                     ## 0 mira al frente, 1 apunta al suelo
var rapidez := 5.0                       ## lo deprisa que va la cabeza a su sitio
var lomo := Node3D.new()                 ## lo que va encima del islote cuelga de aquí
var forma := CollisionShape3D.new()      ## para pisarlo cuando está echado
var tiembla := 0.0
var duerme := true

var _y := -0.55
var _ladeo := 0.0
var _punta := Vector3.ZERO
var _cae := 0.0
var _reloj := 0.0
var _carne := ImmediateMesh.new()
var _cara := Node3D.new()
var _pies: Array[Dictionary] = []
var _ojos := StandardMaterial3D.new()


func _ready() -> void:
	add_child(lomo)
	var isla := MeshInstance3D.new()
	isla.mesh = _isla()
	lomo.add_child(isla)
	var suelo := AnimatableBody3D.new()
	suelo.collision_layer = Capas.SUELO
	suelo.collision_mask = 0
	suelo.sync_to_physics = false
	var c := ConvexPolygonShape3D.new()
	c.points = (isla.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	forma.shape = c
	suelo.add_child(forma)
	lomo.add_child(suelo)
	for p: Array in [["arbol_seco", 3.0, -0.9, -1.1], ["juncos", 1.3, 1.9, -1.0], ["juncos", 1.0, -2.2, 0.2], ["setas", 0.5, 0.6, -1.8]]:
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/%s.png" % p[0])
		f.relieve = load("res://arte/objetos/%s_relieve.png" % p[0])
		f.alto = p[1]
		f.position = Vector3(p[2], altura(p[2], p[3]) - 0.05, p[3])
		lomo.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = _carne
	m.material_override = _mate(PIEL)
	m.material_override.vertex_color_use_as_albedo = true
	m.material_override.albedo_color = Color.WHITE
	m.top_level = true
	m.extra_cull_margin = 8.0
	add_child(m)
	_hacer_cara()
	for i in 4:
		_pies.append({"p": Vector3.ZERO, "de": Vector3.ZERO, "a": Vector3.ZERO, "t": 1.0})
	plantar()


## Alto del lomo en un punto, medido desde su centro.
static func altura(x: float, z: float) -> float:
	var k := Vector2(x / RADIO.x, z / RADIO.y).length()
	return 0.95 - 0.95 * k * k


## Todo a su sitio de golpe, sin venir de donde estaba.
func plantar() -> void:
	_y = _alto()
	_ladeo = ladea
	_punta = cabeza
	_cae = baja_pico
	for i in 4:
		_pies[i].p = _sitio_pie(i)
		_pies[i].t = 1.0


func _alto() -> float:
	return lerpf(-0.45, 2.7, alza) - hunde * 3.4


func punta() -> Vector3:
	return _punta


func _sitio_pie(i: int) -> Vector3:
	var q := PATAS[i] * Vector3(1.35, 0, 1.35)
	var p := global_transform * q
	p.y = -0.32
	return p


func seguir(delta: float) -> void:
	_reloj += delta
	var k := 1.0 - exp(-4.0 * delta)
	_y = lerpf(_y, _alto(), 1.0 - exp(-(5.0 if hunde > 0.0 else 3.2) * delta))
	_ladeo = lerpf(_ladeo, ladea, 1.0 - exp(-7.0 * delta))
	_punta = _punta.lerp(cabeza, 1.0 - exp(-rapidez * delta))
	_cae = lerpf(_cae, baja_pico, 1.0 - exp(-maxf(6.0, rapidez) * delta))
	var respira := sin(_reloj * (0.9 if duerme else 1.7)) * (0.05 if alza < 0.5 else 0.07)
	lomo.position = Vector3(sin(_reloj * 53.0), sin(_reloj * 61.0), 0) * 0.05 * tiembla + Vector3.UP * (_y + respira)
	lomo.rotation = Vector3(-_ladeo, 0, 0)
	_andar(delta)
	_dibujar()
	_ojos.emission_energy_multiplier = lerpf(_ojos.emission_energy_multiplier, 0.0 if duerme else 1.6, k)


## Los pies se quedan clavados en el agua hasta que el cuerpo tira de ellos; entonces dan una zancada.
func _andar(delta: float) -> void:
	for i in 4:
		var f := _pies[i]
		var meta := _sitio_pie(i)
		if alza < 0.3 or hunde > 0.2:
			f.p = meta + Vector3.DOWN * 1.2
			f.t = 1.0
			continue
		if f.t < 1.0:
			f.t = minf(1.0, f.t + delta / 0.3)
			f.p = (f.de as Vector3).lerp(meta, smoothstep(0.0, 1.0, f.t)) + Vector3.UP * sin(f.t * PI) * 0.9
			if f.t >= 1.0 and is_inside_tree():
				Efectos.chispas(f.p, 7, Color(0.6, 0.82, 0.78), 2.6)
				Efectos.anillo(f.p + Vector3.UP * 0.03, Color(0.55, 0.8, 0.78), 1.1)
				Sonido.en("salpicar", f.p, 0.35)
			continue
		var otra: Dictionary = _pies[[1, 0, 3, 2][i]]
		var quieta: bool = otra.t >= 1.0
		if (f.p as Vector3).distance_to(meta) > 1.0 and quieta:
			f.de = f.p
			f.t = 0.0


func _dibujar() -> void:
	_carne.clear_surfaces()
	_carne.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var marco := lomo.global_transform
	# cuello: sale de debajo del islote y llega por arriba a la cabeza
	var frente := (global_basis * Vector3.BACK).normalized()
	var base := marco * Vector3(0, -0.3, RADIO.y - 0.35)
	var hacia := (_punta - base) * Vector3(1, 0, 1)
	hacia = hacia.normalized() if hacia.length() > 0.4 else frente
	var mira := (hacia * (1.0 - _cae) + Vector3.DOWN * (_cae * 1.25 + 0.18)).normalized()
	var nuca := _punta - mira * (LARGO_PICO + 0.45)
	var arco := clampf(base.distance_to(nuca) * 0.3, 0.6, 1.8)
	var a := base + frente * arco + Vector3.UP * arco * 0.7
	var b := nuca - mira * arco * 0.8 + Vector3.UP * arco * 0.5
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 17:
		var u := i / 16.0
		pts.append(base.bezier_interpolate(a, b, nuca, u))
		rs.append(lerpf(0.5, 0.2, pow(u, 0.6)))
	_tubo(pts, rs, PIEL.darkened(0.15), PIEL.lightened(0.12))
	for i in 4:
		var q := marco * (PATAS[i] * Vector3(1, 0, 1) + Vector3.DOWN * 0.45)
		var p: Vector3 = _pies[i].p
		var fuera := (global_basis * Vector3(signf(PATAS[i].x), 0, signf(PATAS[i].z) * 0.6)).normalized()
		var medio := (q + p) / 2
		var dobla := sqrt(maxf(0.05, 2.05 * 2.05 - q.distance_squared_to(p) / 4.0))
		var rodilla := medio + (fuera * 0.8 + Vector3.UP * 0.6).normalized() * minf(1.7, dobla)
		_tubo(PackedVector3Array([q, q.lerp(rodilla, 0.5), rodilla, rodilla.lerp(p, 0.5), p]), PackedFloat32Array([0.3, 0.19, 0.17, 0.11, 0.1]), PIEL.darkened(0.1), PIEL.darkened(0.3))
		for d: float in [-0.7, 0.0, 0.7]: # dedos largos, que se apoyan en el agua
			var dedo := p + (global_basis * Vector3(sin(d), 0, cos(d))) * 0.75
			_tubo(PackedVector3Array([p + Vector3.UP * 0.05, dedo]), PackedFloat32Array([0.09, 0.03]), PIEL.darkened(0.3), PIEL.darkened(0.4))
	_carne.surface_end()
	_cara.global_transform = Transform3D(Basis.looking_at(-mira, Vector3.UP if absf(mira.y) < 0.98 else frente), nuca)


func _tubo(p: PackedVector3Array, r: PackedFloat32Array, desde: Color, hasta: Color) -> void:
	var lados := 8
	var aros := []
	var x := Vector3.ZERO
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		x = (x - t * x.dot(t)) if x != Vector3.ZERO else t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.UP)
		x = x.normalized()
		var y := t.cross(x)
		var aro := []
		for j in lados + 1:
			var g := TAU * j / lados
			var n := x * cos(g) + y * sin(g)
			aro.append([p[i] + n * r[i], n])
		aros.append(aro)
	for i in p.size() - 1:
		for j in lados:
			for v: Array in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var q: Array = aros[v[0]][v[1]]
				_carne.surface_set_color(desde.lerp(hasta, v[0] / float(p.size() - 1)))
				_carne.surface_set_normal(q[1])
				_carne.surface_add_vertex(q[0])


static func _mate(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Mira hacia +z, con la nuca en el origen y la punta del pico a LARGO_PICO + 0.45.
func _hacer_cara() -> void:
	_cara.top_level = true
	add_child(_cara)
	var craneo := SphereMesh.new()
	craneo.radius = 0.34
	craneo.height = 0.62
	_pieza(craneo, Vector3(0, 0, 0.15), Vector3(0.95, 1, 1.35), PIEL.lightened(0.1))
	for y: float in [0.05, -0.08]:
		var pico := CylinderMesh.new()
		pico.top_radius = 0.015
		pico.bottom_radius = 0.17 if y > 0.0 else 0.12
		pico.height = LARGO_PICO
		pico.radial_segments = 8
		var n := _pieza(pico, Vector3(0, y, 0.45 + LARGO_PICO / 2), Vector3.ONE, Color(0.62, 0.52, 0.3).darkened(0.0 if y > 0.0 else 0.25))
		n.rotation.x = PI / 2 + (0.03 if y > 0.0 else -0.02)
	_ojos.albedo_color = Color(0.9, 0.95, 0.6)
	_ojos.emission_enabled = true
	_ojos.emission = Color(0.9, 0.95, 0.5)
	_ojos.emission_energy_multiplier = 0.0
	for l: float in [-1.0, 1.0]:
		var o := SphereMesh.new()
		o.radius = 0.08
		o.height = 0.16
		_pieza(o, Vector3(l * 0.27, 0.1, 0.36), Vector3.ONE, Color.WHITE).material_override = _ojos
		for i in 3: # musgo que le cuelga de la nuca
			var c := CylinderMesh.new()
			c.top_radius = 0.07
			c.bottom_radius = 0.0
			c.height = 0.9 - i * 0.18
			c.radial_segments = 5
			var n := _pieza(c, Vector3(l * (0.1 + i * 0.09), -0.05 - c.height * 0.4, -0.15 + i * 0.12), Vector3.ONE, Color(0.3, 0.42, 0.22))
			n.rotation.x = 0.5


func _pieza(malla: Mesh, p: Vector3, escala: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.position = p
	m.scale = escala
	m.material_override = _mate(c)
	_cara.add_child(m)
	return m


## Tierra con hierba por arriba y raíces por debajo.
func _isla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var az := RandomNumberGenerator.new()
	az.seed = 7
	var n := 22
	var filas := []
	for q: Array in [[0.02, 0.0, 0], [0.3, 0.0, 0], [0.6, 0.0, 0], [0.85, 0.0, 0], [1.0, 0.0, 1], [1.02, -0.28, 2], [0.8, -0.75, 2], [0.45, -1.05, 2], [0.02, -1.1, 2]]:
		var fila := []
		for i in n:
			var g := TAU * i / n
			var r: float = q[0] * (1.0 if q[0] < 0.1 else az.randf_range(0.94, 1.05))
			var x := sin(g) * r * RADIO.x
			var z := cos(g) * r * RADIO.y
			var y: float = altura(x, z) + az.randf_range(-0.03, 0.03) if q[2] == 0 else q[1]
			var c: Color = [Color(0.36, 0.5, 0.24), Color(0.4, 0.42, 0.24), Color(0.27, 0.22, 0.16)][q[2]]
			fila.append([Vector3(x, y, z), c.lightened(az.randf_range(0.0, 0.1))])
		filas.append(fila)
	for j in filas.size() - 1:
		for i in n:
			var k := (i + 1) % n
			for v: Array in [filas[j][i], filas[j + 1][k], filas[j + 1][i], filas[j][i], filas[j][k], filas[j + 1][k]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	st.generate_normals()
	var m := st.commit()
	var mat := _mate(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	m.surface_set_material(0, mat)
	return m
