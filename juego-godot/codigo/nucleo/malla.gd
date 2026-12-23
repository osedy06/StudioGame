class_name Malla
## Ayuda para construir mallas de cajas y paredes con el dibujo a su tamaño real en metros.

var _st := SurfaceTool.new()


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func triangulo(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, tono := Color.WHITE) -> void:
	# Los puntos llegan en sentido contrario a las agujas del reloj; Godot los quiere al revés.
	var normal := (b - a).cross(c - a).normalized()
	for v: Array in [[a, ua], [c, uc], [b, ub]]:
		_st.set_color(tono)
		_st.set_normal(normal)
		_st.set_uv(v[1])
		_st.add_vertex(v[0])


## Esquinas: abajo-izquierda, abajo-derecha, arriba-derecha, arriba-izquierda (vistas desde fuera).
func cara(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u0 := 0.0, v0 := 1.0, u1 := 1.0, v1 := 0.0, tono := Color.WHITE) -> void:
	triangulo(a, b, c, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), tono)
	triangulo(a, c, d, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), tono)


## Las cuatro paredes de una caja, con el dibujo contado desde arriba.
func paredes(p0: Vector3, p1: Vector3, tile: Vector2) -> void:
	var v := (p1.y - p0.y) / tile.y
	var esquinas := [Vector2(p0.x, p1.z), Vector2(p1.x, p1.z), Vector2(p1.x, p0.z), Vector2(p0.x, p0.z)]
	for i in 4:
		var a: Vector2 = esquinas[i]
		var b: Vector2 = esquinas[(i + 1) % 4]
		var u := fposmod(a.x + a.y, tile.x) / tile.x
		cara(Vector3(a.x, p0.y, a.y), Vector3(b.x, p0.y, b.y), Vector3(b.x, p1.y, b.y), Vector3(a.x, p1.y, a.y), u, v, u + a.distance_to(b) / tile.x, 0.0)


func tapa(p0: Vector3, p1: Vector3, y: float, tile: Vector2) -> void:
	cara(Vector3(p0.x, y, p1.z), Vector3(p1.x, y, p1.z), Vector3(p1.x, y, p0.z), Vector3(p0.x, y, p0.z), p0.x / tile.x, p1.z / tile.y, p1.x / tile.x, p0.z / tile.y)


func fondo(p0: Vector3, p1: Vector3, y: float, tile: Vector2) -> void:
	cara(Vector3(p0.x, y, p0.z), Vector3(p1.x, y, p0.z), Vector3(p1.x, y, p1.z), Vector3(p0.x, y, p1.z), p0.x / tile.x, p0.z / tile.y, p1.x / tile.x, p1.z / tile.y)


## Una caja entera, con el dibujo desplazado para que no todas parezcan iguales.
func caja(p0: Vector3, p1: Vector3, tile: Vector2) -> void:
	paredes(p0, p1, tile)
	tapa(p0, p1, p1.y, tile)
	fondo(p0, p1, p0.y, tile)


func terminar(material: Material, malla: ArrayMesh = null) -> ArrayMesh:
	_st.generate_tangents()
	var m := _st.commit(malla)
	m.surface_set_material(m.get_surface_count() - 1, material)
	return m
