class_name Terreno
extends Node3D
## El suelo de una zona grande, hecho a partir de una cuadrícula de 1 metro: altura, tipo de suelo y qué es espesura.
## Los bordes de cada altura se redondean solos y salen acantilados o muros. Lo usa zona_mapa.gd.

enum { HIERBA, TIERRA, EMPEDRADO, ROCA, LOSA, BOSQUE, SOMBRA }
enum Pared { NATURAL, MURO, CUEVA }

var ancho := 0
var fondo := 0
var origen := Vector2.ZERO       ## esquina noroeste, en metros
var altura := PackedFloat32Array()
var tipo := PackedByteArray()
var solido := PackedByteArray()  ## 1 = espesura, roca maciza: no se puede entrar
var pared := PackedByteArray()
var suave := true                ## bordes redondeados (campo) o rectos (ciudad)
var suelo_minimo := -3.0
var margen := 0                  ## metros de adorno alrededor de lo que se puede andar
var _niveles: Array[float] = []
var solo := PackedByteArray()    ## si no está vacío, solo se dibujan las celdas marcadas, y sin choque: es una tapa
var malla: MeshInstance3D


func preparar(o: Vector2, w: int, f: int, h := 0.0, t := HIERBA) -> void:
	origen = o
	ancho = w
	fondo = f
	var n := w * f
	altura.resize(n)
	altura.fill(h)
	tipo.resize(n)
	tipo.fill(t)
	solido.resize(n)
	solido.fill(0)
	pared.resize(n)
	pared.fill(0)


func indice(x: float, z: float) -> int:
	return clampi(int(floor(x - origen.x)), 0, ancho - 1) + ancho * clampi(int(floor(z - origen.y)), 0, fondo - 1)


func h(x: float, z: float) -> float:
	return altura[indice(x, z)]


func t(x: float, z: float) -> int:
	return tipo[indice(x, z)]


func cerrado(x: float, z: float) -> bool:
	return solido[indice(x, z)] == 1


## Aplica cambios a cada celda cuyo centro cumple "dentro". cambios: h, t, s, p (los que falten se dejan igual).
func pintar(caja: Rect2, dentro: Callable, cambios: Dictionary) -> void:
	var x0 := maxi(0, int(floor(caja.position.x - origen.x)))
	var z0 := maxi(0, int(floor(caja.position.y - origen.y)))
	var x1 := mini(ancho, int(ceil(caja.end.x - origen.x)))
	var z1 := mini(fondo, int(ceil(caja.end.y - origen.y)))
	for j in range(z0, z1):
		for i in range(x0, x1):
			if dentro.is_valid() and not dentro.call(Vector2(origen.x + i + 0.5, origen.y + j + 0.5)):
				continue
			var n := i + j * ancho
			if cambios.has("h"): altura[n] = cambios.h
			if cambios.has("t"): tipo[n] = cambios.t
			if cambios.has("s"): solido[n] = cambios.s
			if cambios.has("p"): pared[n] = cambios.p


## Alarga la zona por los cuatro lados repitiendo su borde, para que desde dentro nunca se vea dónde acaba el mundo.
func ampliar(m: int) -> void:
	var w := ancho + m * 2
	var f := fondo + m * 2
	var a := PackedFloat32Array()
	var ti := PackedByteArray()
	var pa := PackedByteArray()
	var so := PackedByteArray()
	a.resize(w * f)
	ti.resize(w * f)
	pa.resize(w * f)
	so.resize(w * f)
	for j in f:
		for i in w:
			var n := clampi(i - m, 0, ancho - 1) + ancho * clampi(j - m, 0, fondo - 1)
			var q := i + j * w
			a[q] = altura[n]
			ti[q] = tipo[n]
			pa[q] = pared[n]
			so[q] = solido[n] if i >= m and j >= m and i < w - m and j < f - m else 1
	altura = a
	tipo = ti
	pared = pa
	solido = so
	origen -= Vector2(m, m)
	ancho = w
	fondo = f
	margen = m


## La zona de verdad, sin el adorno de alrededor.
func util() -> Rect2i:
	return Rect2i(int(origen.x) + margen, int(origen.y) + margen, ancho - margen * 2, fondo - margen * 2)


# ---- Construcción ----------------------------------------------------------------------------------

func construir(materiales: Dictionary) -> void:
	var vistos := {}
	for v in _niveles: # los de otro terreno, para que las franjas de pared coincidan
		vistos[v] = true
	for v in altura:
		vistos[v] = true
	_niveles.assign(vistos.keys())
	_niveles.sort()
	var arriba := SurfaceTool.new()
	arriba.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: Array[SurfaceTool] = []
	for i in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		lados.append(st)
	var hay := [0, 0, 0]
	var choque := PackedVector3Array()
	var campos: Array[PackedFloat32Array] = []
	for L in _niveles:
		campos.append(_campo(func(n: int) -> bool: return altura[n] >= L - 0.001))
	for k in _niveles.size():
		var L := _niveles[k]
		var baja := _niveles[k - 1] if k > 0 else suelo_minimo
		var campo := campos[k]
		var encima := campos[k + 1] if k + 1 < campos.size() else PackedFloat32Array()
		var W := ancho + 2
		for j in fondo + 1:
			for i in ancho + 1:
				if not solo.is_empty() and not _marcada(i, j):
					continue
				var q := i + j * W
				var a := campo[q]
				var b := campo[q + 1]
				var c := campo[q + W + 1]
				var d := campo[q + W]
				if a < 0.5 and b < 0.5 and c < 0.5 and d < 0.5:
					continue
				if not encima.is_empty() and encima[q] >= 0.5 and encima[q + 1] >= 0.5 and encima[q + W + 1] >= 0.5 and encima[q + W] >= 0.5:
					continue
				var x := origen.x + i - 0.5
				var z := origen.y + j - 0.5
				var poli := _poligono(x, z, a, b, c, d)
				for s: Array in poli.caras:
					for m in range(1, s.size() - 1):
						for p: Vector2 in [s[0], s[m], s[m + 1]]:
							var v := Vector3(p.x, L, p.y)
							arriba.set_normal(Vector3.UP)
							arriba.add_vertex(v)
							choque.append(v)
				for s: Array in poli.bordes:
					_lado(s[0], s[1], L, baja, lados, hay, choque)
	var m := arriba.commit()
	m.surface_set_material(0, materiales.suelo)
	for i in 3:
		if hay[i]:
			lados[i].commit(m)
			m.surface_set_material(m.get_surface_count() - 1, materiales.paredes[i])
	malla = MeshInstance3D.new()
	malla.mesh = m
	add_child(malla)
	if not solo.is_empty():
		return
	_cuerpo(choque, Capas.SUELO)
	_espesura()


## Un cuadro de la malla toca cuatro celdas: se dibuja si alguna está marcada.
func _marcada(i: int, j: int) -> bool:
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		var x := i + d.x
		var z := j + d.y
		if x >= 0 and z >= 0 and x < ancho and z < fondo and solo[x + z * ancho]:
			return true
	return false


## Campo suavizado (con una celda de margen) cuyo contorno a 0,5 es el borde de la zona.
func _campo(dentro: Callable) -> PackedFloat32Array:
	var W := ancho + 2
	var F := fondo + 2
	var m := PackedFloat32Array()
	m.resize(W * F)
	for j in F:
		for i in W:
			var n := clampi(i - 1, 0, ancho - 1) + ancho * clampi(j - 1, 0, fondo - 1)
			m[i + j * W] = 1.0 if dentro.call(n) else 0.0
	if not suave:
		return m
	for eje in 2:
		var s := m.duplicate()
		var paso := 1 if eje == 0 else W
		for j in range(0 if eje == 0 else 1, F if eje == 0 else F - 1):
			for i in range(1 if eje == 0 else 0, W - 1 if eje == 0 else W):
				var q := i + j * W
				var v := m[q - paso] + m[q] * 2.0 + m[q + paso]
				if v != m[q] * 4.0:
					s[q] = v * 0.25
		m = s
	return m


## Trozo de celda que queda dentro del contorno y sus bordes (con el interior a la izquierda).
func _poligono(x: float, z: float, a: float, b: float, c: float, d: float) -> Dictionary:
	var v := [a, b, c, d]
	var e := [Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]
	var caso := int(a >= 0.5) + int(b >= 0.5) * 2 + int(c >= 0.5) * 4 + int(d >= 0.5) * 8
	if caso == 15:
		return {"caras": [e], "bordes": []}
	var corte := func(i: int) -> Vector2:
		var i2 := (i + 1) % 4
		return (e[i] as Vector2).lerp(e[i2], clampf((0.5 - v[i]) / (v[i2] - v[i]), 0.02, 0.98))
	if caso == 5 or caso == 10: # dos esquinas opuestas: dos picos separados
		var r := {"caras": [], "bordes": []}
		for i in ([0, 2] if caso == 5 else [1, 3]):
			var p0: Vector2 = corte.call((i + 3) % 4)
			var p1: Vector2 = corte.call(i)
			r.caras.append([e[i], p1, p0])
			r.bordes.append([p1, p0])
		return r
	var cara := []
	var borde := [Vector2.ZERO, Vector2.ZERO]
	for i in 4:
		var dentro: bool = v[i] >= 0.5
		var luego: bool = v[(i + 1) % 4] >= 0.5
		if dentro:
			cara.append(e[i])
		if dentro != luego:
			var p: Vector2 = corte.call(i)
			cara.append(p)
			borde[0 if dentro else 1] = p
	return {"caras": [cara], "bordes": [borde]}


func _lado(p: Vector2, q: Vector2, L: float, baja: float, lados: Array[SurfaceTool], hay: Array, choque: PackedVector3Array) -> void:
	var d := q - p
	if d.length_squared() < 1e-6:
		return
	# El interior queda a la derecha de p->q en el plano xz: la normal mira hacia fuera.
	var n := Vector3(d.y, 0, -d.x).normalized()
	var medio := (p + q) / 2
	var dentro := medio - Vector2(n.x, n.z) * 0.75
	var clase := pared[indice(dentro.x, dentro.y)]
	var tapado := h(dentro.x, dentro.y) > L + 0.01  # hay más pared encima: aquí no va el remate
	var fuera := medio + Vector2(n.x, n.z) * 0.75
	var maciza := t(dentro.x, dentro.y) == SOMBRA and t(fuera.x, fuera.y) == SOMBRA  # roca contra roca: a oscuras
	var a := Vector3(p.x, L, p.y)
	var b := Vector3(q.x, L, q.y)
	var a2 := Vector3(p.x, baja, p.y)
	var b2 := Vector3(q.x, baja, q.y)
	var st := lados[clase]
	hay[clase] += 1
	for v: Vector3 in [a, a2, b2, a, b2, b]:
		st.set_normal(n)
		st.set_uv(Vector2((v.x if absf(n.z) >= absf(n.x) else -v.z) , L - v.y))
		st.set_color(Color(0 if maciza else 1, 0 if tapado else 1, 1))
		st.add_vertex(v)
		choque.append(v)


## La espesura tiene su propia pared invisible, que sigue el mismo contorno que se ve.
func _espesura() -> void:
	if not solido.has(1):
		return
	var campo := _campo(func(n: int) -> bool: return solido[n] == 1)
	var choque := PackedVector3Array()
	var W := ancho + 2
	for j in fondo + 1:
		for i in ancho + 1:
			var q := i + j * W
			for s: Array in _poligono(origen.x + i - 0.5, origen.y + j - 0.5, campo[q], campo[q + 1], campo[q + W + 1], campo[q + W]).bordes if _mezcla(campo, q, W) else []:
				var p: Vector2 = s[0]
				var r: Vector2 = s[1]
				var y0 := minf(h(p.x, p.y), h(r.x, r.y)) - 3.0
				var a := Vector3(p.x, y0 + 12.0, p.y)
				var b := Vector3(r.x, y0 + 12.0, r.y)
				for v: Vector3 in [a, Vector3(r.x, y0, r.y), Vector3(p.x, y0, p.y), a, b, Vector3(r.x, y0, r.y)]:
					choque.append(v)
	_cuerpo(choque, Capas.SOLIDO).add_to_group(&"invisible")


func _mezcla(m: PackedFloat32Array, q: int, W: int) -> bool:
	var n := int(m[q] >= 0.5) + int(m[q + 1] >= 0.5) + int(m[q + W] >= 0.5) + int(m[q + W + 1] >= 0.5)
	return n > 0 and n < 4


func _cuerpo(caras: PackedVector3Array, capa: int) -> StaticBody3D:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var malla := ConcavePolygonShape3D.new()
	malla.backface_collision = true
	malla.set_faces(caras)
	forma.shape = malla
	cuerpo.add_child(forma)
	add_child(cuerpo)
	return cuerpo


## Imagen de un pixel por metro con el tipo de suelo, que el sombreador agranda con bordes irregulares.
func plano() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(ancho, fondo, false, Image.FORMAT_R8, tipo))


## Plano de la zona a colores planos, con los desniveles marcados. Lo usan las pruebas.
func dibujo_mapa() -> Image:
	const E := 4
	var img := Image.create(ancho * E, fondo * E, false, Image.FORMAT_RGB8)
	var tonos := [Color("a9b06a"), Color("d2ae74"), Color("cfc0a4"), Color("8a7c78"), Color("b9aea0"), Color("93a05c"), Color("4a3a34")]
	for j in fondo:
		for i in ancho:
			var n := i + j * ancho
			var c: Color = tonos[tipo[n]]
			c = c.lightened(clampf(altura[n] * 0.045, 0.0, 0.3)) if altura[n] >= 0.0 else c.darkened(0.2)
			if altura[n] <= -1.0:
				c = Color("7fa3a8")
			img.fill_rect(Rect2i(i * E, j * E, E, E), c)
	var tinta := Color("6b4526")
	for j in fondo:
		for i in ancho:
			var n := i + j * ancho
			if tipo[n] == SOMBRA:
				continue
			if j + 1 < fondo and altura[n] > altura[n + ancho] + 0.5:
				img.fill_rect(Rect2i(i * E, j * E + 3, E, 1), tinta)
				if i % 2 == 0:
					img.fill_rect(Rect2i(i * E + 1, j * E + 4, 1, 3), tinta)
			elif j > 0 and altura[n] > altura[n - ancho] + 0.5:
				img.fill_rect(Rect2i(i * E, j * E, E, 1), tinta)
			if i + 1 < ancho and absf(altura[n] - altura[n + 1]) > 0.5:
				img.fill_rect(Rect2i(i * E + 3, j * E, 1, E), tinta)
			if solido[n] and pared[n] == Pared.NATURAL and (i * 7 + j * 5) % 9 == 0:
				img.fill_rect(Rect2i(i * E, j * E, 5, 3), Color("5f7440"))
				img.fill_rect(Rect2i(i * E + 1, j * E - 1, 3, 1), Color("5f7440"))
				img.fill_rect(Rect2i(i * E + 2, j * E + 3, 1, 2), tinta)
	return img.get_region(Rect2i(margen * E, margen * E, (ancho - margen * 2) * E, (fondo - margen * 2) * E))
