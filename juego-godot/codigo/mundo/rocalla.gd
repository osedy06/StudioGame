class_name Rocalla
extends Node3D
## Piedras sueltas, estalagmitas y salientes que rompen las líneas rectas de una cueva. Hay pocas formas distintas y se
## repiten giradas y estiradas, pintadas juntas por parcelas. El dibujo no se repite: va pegado al mundo.

const PARCELA := 26.0
enum { PIEDRA, AGUJA, SALIENTE }
const VARIANTES := 3

static var _formas := {}
static var _material: ShaderMaterial
var _sitios := {}


## Peñas irregulares alrededor de un bloque, para que no se vea cuadrado. "alto" es lo que sobresale del suelo.
static func alrededor(b: Bloque, alto_total: float, tono := Color.WHITE, baja := Vector2(0.5, 1.3)) -> Rocalla:
	var r := Rocalla.new()
	var p := b.position
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(p.x, p.z))
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12)
		d /= maxf(absf(d.x), absf(d.y))
		var g := az.randf_range(0.3, 0.45)
		var alto := alto_total - az.randf_range(baja.x, baja.y)
		r.poner(SALIENTE, Vector3(p.x + d.x * (b.tamano.x / 2 - 0.16), p.y - alto_total, p.z + d.y * (b.tamano.z / 2 - 0.16)), Vector3(g, alto / 2.05, g), az.randf() * TAU, tono)
	r.terminar()
	return r


## Peña de una pieza en lugar del dibujo de un bloque: contorno irregular, costados en capas y la cima llana, con musgo.
## El choque sigue siendo el del bloque.
static func pena(b: Bloque, alto: float) -> MeshInstance3D:
	b._malla.visible = false
	var az := RandomNumberGenerator.new()
	az.seed = hash(Vector2(b.position.x, b.position.z))
	var n := 18
	var filas := []
	var gordo := PackedFloat32Array()
	for i in n:
		gordo.append(az.randf_range(0.97, 1.13))
	for q: Array in [[-0.25, 1.2, 0.1], [alto * 0.3, 1.12, 0.09], [alto * 0.62, 1.09, 0.08], [alto - 0.12, 1.05, 0.03], [alto + 0.01, 0.97, 0.02], [alto + 0.02, 0.5, 0.02]]:
		var fila := PackedVector3Array()
		for i in n:
			var g := TAU * (i + 0.3 * sin(i * 2.4)) / n
			var d := Vector2(cos(g), sin(g))
			var r := pow(pow(absf(d.x), 3.4) + pow(absf(d.y), 3.4), -1.0 / 3.4) # casi rectangular, sin esquinas
			var k: float = r * q[1] * lerpf(1.0, gordo[i], 1.0 if q[0] < alto else 0.7) * (1.0 + az.randf_range(-q[2], q[2]))
			fila.append(Vector3(d.x * k * b.tamano.x / 2, q[0] + (az.randf_range(-0.07, 0.07) if q[0] < alto - 0.2 else 0.0), d.y * k * b.tamano.z / 2))
		filas.append(fila)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var pon := func(v: Array) -> void:
		var arriba: bool = v.all(func(p: Vector3) -> bool: return p.y > alto - 0.02)
		st.set_color((Color(1.0, 1.22, 0.78) if az.randf() < 0.45 else Color(1.2, 1.2, 1.12)) if arriba else Color(1.3, 1.28, 1.2))
		for p: Vector3 in v:
			st.add_vertex(p)
	for j in filas.size() - 1:
		for i in n:
			var k := (i + 1) % n
			pon.call([filas[j][i], filas[j][k], filas[j + 1][k]])
			pon.call([filas[j][i], filas[j + 1][k], filas[j + 1][i]])
	for i in n:
		pon.call([filas[-1][i], filas[-1][(i + 1) % n], Vector3(0, alto + 0.02, 0)])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _piedra()
	m.position = b.position + Vector3.DOWN * alto
	m.rotation = b.rotation
	return m


static func _piedra() -> ShaderMaterial:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = load("res://sombreadores/rocalla.gdshader")
		_material.set_shader_parameter(&"dibujo", load("res://arte/suelo/acantilado_cueva.png"))
	return _material


## Coloca una pieza. "tam" son sus medias medidas; "tono" la oscurece o la tiñe.
func poner(que: int, p: Vector3, tam: Vector3, giro: float, tono := Color.WHITE, ladea := Vector2.ZERO) -> void:
	var forma := que * VARIANTES + absi(hash(p.snappedf(0.1))) % VARIANTES
	var clave := Vector3i(int(floor(p.x / PARCELA)), int(floor(p.z / PARCELA)), forma)
	if not _sitios.has(clave):
		_sitios[clave] = []
	_sitios[clave].append([Transform3D(Basis.from_euler(Vector3(ladea.x, giro, ladea.y)) * Basis.from_scale(tam), p), tono])


func terminar() -> void:
	_piedra()
	for clave: Vector3i in _sitios:
		if not _formas.has(clave.z):
			_formas[clave.z] = _forma(clave.z / VARIANTES, clave.z)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _formas[clave.z]
		mm.instance_count = _sitios[clave].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _sitios[clave][i][0])
			mm.set_instance_color(i, _sitios[clave][i][1])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = _material
		add_child(n)


## Medio metro de alto por unidad: todas caben en una caja de lado 2 apoyada en el suelo.
func _forma(que: int, semilla: int) -> ArrayMesh:
	var az := RandomNumberGenerator.new()
	az.seed = 100 + semilla
	var lados := 7
	# de abajo arriba: altura y radio de cada anillo
	var perfil: Array = {
		PIEDRA: [[-0.25, 0.95], [0.35, 1.0], [0.85, 0.72], [1.15, 0.3]],
		AGUJA: [[-0.1, 1.0], [0.18, 0.72], [0.6, 0.48], [1.1, 0.34], [1.6, 0.17], [2.0, 0.03]],
		SALIENTE: [[-0.1, 1.15], [0.25, 0.9], [0.7, 0.72], [1.2, 0.82], [1.65, 0.68], [2.05, 0.85]]}[que]
	var filas := []
	var dx := 0.0
	var dz := 0.0
	for q: Array in perfil:
		var fila := PackedVector3Array()
		dx += az.randf_range(-0.09, 0.09)
		dz += az.randf_range(-0.09, 0.09)
		for i in lados:
			var a := TAU * (i + az.randf_range(-0.25, 0.25)) / lados
			var r: float = q[1] * az.randf_range(0.74, 1.12)
			fila.append(Vector3(cos(a) * r + dx, q[0] + az.randf_range(-0.09, 0.09), sin(a) * r + dz))
		filas.append(fila)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1) # caras planas, como talladas
	st.set_color(Color.WHITE)
	for j in filas.size() - 1:
		for i in lados:
			var k := (i + 1) % lados
			for v: Vector3 in [filas[j][i], filas[j][k], filas[j + 1][k], filas[j][i], filas[j + 1][k], filas[j + 1][i]]:
				st.add_vertex(v)
	var cima := Vector3.ZERO
	for v: Vector3 in filas[-1]:
		cima += v / lados
	for i in lados:
		for v: Vector3 in [filas[-1][i], filas[-1][(i + 1) % lados], cima + Vector3.UP * 0.06]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
