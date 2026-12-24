class_name CapaHeroe
extends MeshInstance3D
## Capa de tela: una red de puntos con peso que cuelga de los hombros, ondea al correr y no atraviesa el cuerpo.

@export var columnas := 8
@export var filas := 11
## Largo en el lado derecho y en el izquierdo: cuelga torcida, sobre el hombro de la hombrera.
@export var largo := 0.68
@export var largo_izquierdo := 0.98
@export var ancho_arriba := 0.36
@export var ancho_abajo := 0.66
## Por dónde se engancha, desde la articulación del pecho.
@export var enganche := Vector3(0.05, 0.28, -0.125)
## Lo rápido que la tela se separa del cuerpo: más bajo, más pesada.
@export var vuelo := 3.6
@export var grosor_cuerpo := 0.15
@export var piel: Material

var pecho: Callable
var cadera: Callable
var _p := PackedVector3Array()
var _antes := PackedVector3Array()
var _indices := PackedInt32Array()
var _uv := PackedVector2Array()
var _tela := ArrayMesh.new()
var _t := 0.0
var _aire := Vector3.ZERO
var _m_antes: Transform3D


func _ready() -> void:
	mesh = _tela
	material_override = piel
	extra_cull_margin = 3.0
	for j in filas:
		for i in columnas:
			_uv.append(Vector2(i / float(columnas - 1), j / float(filas - 1)))
	for j in filas - 1:
		for i in columnas - 1:
			var a := j * columnas + i
			_indices.append_array([a, a + 1, a + columnas, a + 1, a + columnas + 1, a + columnas])


func _sitio(i: int, j: int, m: Transform3D) -> Vector3:
	var u := i / float(columnas - 1) * 2.0 - 1.0
	var v := j / float(filas - 1)
	return m * (enganche + Vector3(u * lerpf(ancho_arriba, ancho_abajo, v) / 2.0, -v * lerpf(largo, largo_izquierdo, u * 0.5 + 0.5) - u * u * 0.03, u * u * 0.09 * (1.0 - v) - v * 0.06))


func recolocar() -> void:
	_p.clear()


func _process(delta: float) -> void:
	if not pecho.is_valid():
		return
	global_transform = Transform3D.IDENTITY
	var m: Transform3D = pecho.call()
	var c: Transform3D = cadera.call()
	if _p.is_empty() or _p[0].distance_to(_sitio(0, 0, m)) > 1.5:
		_p.resize(columnas * filas)
		for j in filas:
			for i in columnas:
				_p[j * columnas + i] = _sitio(i, j, m)
		_antes = _p.duplicate()
		_m_antes = m
	var dt := minf(delta, 1.0 / 30.0) / 2.0
	for paso in 2: # los hombros avanzan a medias en cada paso, para que la tela no dé tirones
		_t += dt
		_mover(_m_antes.interpolate_with(m, 0.5 + 0.5 * paso), c, dt)
	_m_antes = m
	_dibujar()


func _mover(m: Transform3D, c: Transform3D, dt: float) -> void:
	var viento := Vector3(sin(_t * 1.7) * 0.5 + 0.35, 0, sin(_t * 1.1 + 1.0) * 0.4)
	var lleva := (_sitio(columnas / 2, 0, m) - _p[columnas / 2]) # lo que se han movido los hombros en este paso
	lleva = lleva.limit_length(16.0 * dt)
	_aire = _aire.lerp((lleva / dt).limit_length(8.0), 0.08)
	viento -= _aire * Vector3(1, 0.2, 1) * 1.7 # al correr, el aire la levanta hacia atrás
	for n in range(columnas, _p.size()):
		var v := lleva + ((_p[n] - _antes[n]) * 0.96 - lleva).limit_length(vuelo * dt)
		_antes[n] = _p[n]
		_p[n] += v + (Vector3(0, -11.0, 0) + viento * (1.0 + 0.5 * sin(_t * 7.0 - n / columnas * 0.6 + n * 0.3))) * dt * dt
	for i in columnas:
		_antes[i] = _p[i]
		_p[i] = _sitio(i, 0, m)
	var atras := -m.basis.z
	var suelo: float = get_parent().global_position.y + 0.03
	for vez in 5:
		for j in filas:
			var w := lerpf(ancho_arriba, ancho_abajo, j / float(filas - 1)) / (columnas - 1)
			for i in columnas:
				var n := j * columnas + i
				if j > 0:
					_unir(n - columnas, n, lerpf(largo, largo_izquierdo, i / float(columnas - 1)) / (filas - 1), j == 1)
				if i > 0 and j > 0:
					_unir(n - 1, n, w, false)
		# el cuerpo empuja la tela hacia atrás; el suelo la para
		for n in range(columnas, _p.size()):
			var arriba := m.origin + m.basis.y * enganche.y
			var eje := Geometry3D.get_closest_point_to_segment(_p[n], arriba, c.origin - c.basis.y * 0.45)
			var d := _p[n] - eje
			var detras := d.dot(atras)
			var minimo := grosor_cuerpo * (1.2 if _p[n].y > c.origin.y + 0.12 else 1.0) # la espalda y su correa abultan más
			if detras < minimo:
				_p[n] += atras * (minimo - detras)
			_p[n].y = minf(_p[n].y, arriba.y - 0.02 * (n / columnas)) # no se le sube por encima de los hombros
			if _p[n].y < suelo:
				_p[n].y = suelo
				_antes[n] = _antes[n].lerp(_p[n], 0.5) # la tela roza el suelo y se frena


func _unir(a: int, b: int, largo_hilo: float, fijo: bool) -> void:
	var d := _p[b] - _p[a]
	var l := maxf(0.0001, d.length())
	var x := d * ((l - largo_hilo) / l)
	if fijo:
		_p[b] -= x
	else:
		_p[a] += x * 0.5
		_p[b] -= x * 0.5


func _dibujar() -> void:
	var normales := PackedVector3Array()
	normales.resize(_p.size())
	for j in filas:
		for i in columnas:
			var x := _p[j * columnas + mini(i + 1, columnas - 1)] - _p[j * columnas + maxi(i - 1, 0)]
			var y := _p[mini(j + 1, filas - 1) * columnas + i] - _p[maxi(j - 1, 0) * columnas + i]
			normales[j * columnas + i] = x.cross(y).normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _p
	a[Mesh.ARRAY_NORMAL] = normales
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_INDEX] = _indices
	_tela.clear_surfaces()
	_tela.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
