class_name Carpintero
## Ayuda para hacer objetos con volumen a base de cajas, vigas, piezas torneadas y tablas recortadas, para mueble.gdshader.

enum {TELA, PIEDRA, MADERA, METAL, CRISTAL, LLAMA}

const SIN_BORDE := Color(9, 9, 9, 9)

var t := Transform3D.IDENTITY   ## dónde cae lo que se añade
var _st := SurfaceTool.new()
var _color := Color.WHITE
var _n := 0


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)


## Color y materia de lo que venga después.
func de(color: Color, materia: int) -> Carpintero:
	_color = Color(color, materia / 5.0)
	return self


## Esquinas en sentido contrario a las agujas del reloj, vistas desde fuera. La veta corre por el lado más largo.
func cara(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normales: Array = [], borde := true) -> void:
	var w := maxf(a.distance_to(b), d.distance_to(c))
	var h := maxf(a.distance_to(d), b.distance_to(c))
	_n += 1
	var corre := Vector2(_n * 0.37, _n * 0.61)
	var uv := [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]
	var p := [a, b, c, d]
	var normal := (c - a).cross(d - b).normalized()
	for i: int in [0, 2, 1, 0, 3, 2]:
		var u: Vector2 = uv[i]
		_vertice(p[i], normales[i] if normales else normal, (u if w >= h else Vector2(u.y, u.x)) + corre, Color(u.x, u.y, w - u.x, h - u.y) if borde else SIN_BORDE)


func _vertice(p: Vector3, normal: Vector3, uv: Vector2, canto: Color) -> void:
	_st.set_color(_color)
	_st.set_custom(0, canto)
	_st.set_uv(Vector2(p.x, p.y) if _color.a > 0.9 else uv)
	_st.set_normal((t.basis * normal).normalized())
	_st.add_vertex(t * p)


func caja(p0: Vector3, p1: Vector3) -> void:
	viga(Vector3((p0.x + p1.x) / 2, p0.y, (p0.z + p1.z) / 2), Vector3((p0.x + p1.x) / 2, p1.y, (p0.z + p1.z) / 2), p1.x - p0.x, p1.z - p0.z)


## Un palo de sección rectangular de a hasta b. "punta" es lo que mide el final respecto al principio.
func viga(a: Vector3, b: Vector3, ancho: float, fondo: float, punta := 1.0) -> void:
	var eje := (b - a).normalized()
	var z := Vector3.BACK if absf(eje.z) < 0.9 else Vector3.DOWN
	var x := eje.cross(z).normalized() * ancho / 2
	z = x.normalized().cross(eje) * fondo / 2
	var e := [-x + z, x + z, x - z, -x - z]
	for i in 4:
		var p: Vector3 = e[i]
		var q: Vector3 = e[(i + 1) % 4]
		cara(a + p, a + q, b + q * punta, b + p * punta)
	cara(b + e[0] * punta, b + e[1] * punta, b + e[2] * punta, b + e[3] * punta)
	cara(a + e[3], a + e[2], a + e[1], a + e[0])


## Da la vuelta a un perfil de [radio, altura], de abajo arriba. "chata" aplasta el fondo; de "desde" a "hasta", en vueltas.
func torno(perfil: Array, lados := 12, chata := 1.0, desde := 0.0, hasta := 1.0) -> void:
	for i in perfil.size() - 1:
		var p := Vector2(perfil[i][0], perfil[i][1])
		var q := Vector2(perfil[i + 1][0], perfil[i + 1][1])
		var n := Vector2(q.y - p.y, p.x - q.x).normalized()
		for k in lados:
			var g := [lerpf(desde, hasta, float(k) / lados) * TAU, lerpf(desde, hasta, float(k + 1) / lados) * TAU]
			var v := []
			var w := []
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var r: Vector2 = p if e.y == 0 else q
				v.append(Vector3(sin(g[e.x]) * r.x, r.y, cos(g[e.x]) * r.x * chata))
				w.append(Vector3(sin(g[e.x]) * n.x, n.y, cos(g[e.x]) * n.x / chata).normalized())
			cara(v[0], v[1], v[2], v[3], w, false)


## Un miembro redondo de a hasta b.
func tubo(a: Vector3, b: Vector3, ra: float, rb: float, lados := 8) -> void:
	var antes := t
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	t = t * Transform3D(Basis(x, y, x.cross(y)), a)
	torno([[0.0, 0.0], [ra, 0.0], [rb, a.distance_to(b)], [0.0, a.distance_to(b)]], lados)
	t = antes


func bola(donde: Vector3, radio: Vector3, lados := 8) -> void:
	var antes := t
	t = t * Transform3D(Basis.from_scale(radio), donde)
	var perfil := []
	for i in 6:
		perfil.append([maxf(0.001, sin(PI * i / 5.0)), -cos(PI * i / 5.0)])
	torno(perfil, lados)
	t = antes


## Pedrusco de caras planas.
func pedrusco(donde: Vector3, radio: Vector3, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var capas := []
	for c: Vector2 in [Vector2(1.0, 0.0), Vector2(0.98, 0.45), Vector2(0.66, 0.88), Vector2(0.0, 1.0)]:
		var aro := []
		for k in 7:
			var g := (k + r.randf_range(-0.25, 0.25)) * TAU / 7
			var m := c.x * r.randf_range(0.82, 1.12)
			aro.append(donde + Vector3(sin(g) * m, c.y + (r.randf_range(-0.09, 0.09) if c.x > 0.0 and c.y > 0.0 else 0.0), cos(g) * m) * radio)
		capas.append(aro)
	for i in 3:
		for k in 7:
			var s := (k + 1) % 7
			cara(capas[i][k], capas[i][s], capas[i + 1][s], capas[i + 1][k])


## Una tabla recortada: el contorno (visto de frente, contra las agujas del reloj) con grueso entre z0 y z1.
func recorte(contorno: PackedVector2Array, z0: float, z1: float) -> void:
	var k := contorno.size()
	for i in k:
		var p := contorno[i]
		var q := contorno[(i + 1) % k]
		cara(Vector3(p.x, p.y, z1), Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z1), [], false)
	var tri := Geometry2D.triangulate_polygon(contorno)
	for i in range(0, tri.size(), 3):
		var v := [contorno[tri[i]], contorno[tri[i + 1]], contorno[tri[i + 2]]]
		if (v[1] - v[0]).cross(v[2] - v[0]) < 0.0:
			v.reverse()
		for lado: Array in [[z1, Vector3.BACK, [0, 2, 1]], [z0, Vector3.FORWARD, [0, 1, 2]]]:
			for j: int in lado[2]:
				_vertice(Vector3(v[j].x, v[j].y, lado[0]), lado[1], v[j] + Vector2(3, 3), SIN_BORDE)


func terminar(material: Material) -> ArrayMesh:
	var m := _st.commit()
	m.surface_set_material(0, material)
	return m
