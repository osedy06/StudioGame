class_name Rampa
extends StaticBody3D
## Cuesta del campo o de cueva. El nodo va en el pie; sube hacia -Z (hacia el fondo) y entra un poco en el terreno de arriba.
## El camino se funde con el suelo por abajo y por arriba, los lados caen en talud y unos troncos cruzados hacen de peldaños.

const TALUD := 0.38      ## metros que se abre cada lado por cada metro que baja
const REBASA := 0.02     ## lo que asoma sobre el suelo donde se funden
const TROZO := 0.25      ## metros entre filas de la malla
const ANTES := 0.9       ## metros que el camino sigue por abajo...
const DESPUES := 1.7     ## ...y por arriba

var ancho := 3.0
var alto := 1.2
var largo := 3.0
var cueva := false
var _ruido := FastNoiseLite.new()


func _ready() -> void:
	collision_layer = Capas.SUELO
	collision_mask = 0
	_ruido.seed = hash(global_position.round())
	_ruido.frequency = 0.55
	var mi := MeshInstance3D.new()
	mi.mesh = _suelo()
	add_child(mi)
	_troncos()
	_adornos()
	var forma := CollisionShape3D.new()
	var c := ConvexPolygonShape3D.new()
	var p := PackedVector3Array()
	var w := ancho / 2
	var pie := w + alto * TALUD
	var y := alto - 0.01
	var fin := -largo - 0.9
	for s: float in [-1.0, 1.0]:
		p.append_array([Vector3(s * w, 0, 0), Vector3(s * w, -0.5, 0), Vector3(s * w, y, -_corona()), Vector3(s * w, y, fin),
			Vector3(s * pie, 0, -_corona()), Vector3(s * pie, -0.5, fin), Vector3(s * pie, 0, fin)])
	c.points = p
	forma.shape = c
	add_child(forma)


## Dónde acaba de subir: un poco antes del borde del terreno, para taparlo.
func _corona() -> float:
	return largo - minf(0.5, largo * 0.15)


func _altura(s: float) -> float:
	return alto * clampf(s / _corona(), 0.0, 1.0)


## La malla: por cada fila, talud izquierdo, camino y talud derecho. UV = metros desde el eje y metros cuesta arriba.
## COLOR.r = metros por debajo del borde (entre 4); COLOR.g = 1 donde el camino se deshilacha sobre el suelo.
func _suelo() -> ArrayMesh:
	var filas: Array = []
	var n := ceili((ANTES + largo + DESPUES) / TROZO)
	for i in n + 1:
		var s := -ANTES + (ANTES + largo + DESPUES) * i / n
		var y := _altura(s)
		var cuesta := clampf(minf(s, _corona() - s) / 0.6, 0.0, 1.0) * alto / _corona()
		var arriba := Vector3(0, 1, cuesta * 0.6).normalized()
		var suelto := 1.0 if s < 0.0 or s > largo + 0.5 else 0.0
		var fila: Array = []
		for lado: float in [-1.0, 1.0]:
			var borde := lado * (ancho / 2 + _ruido.get_noise_2d(s, lado * 40.0) * 0.12)
			var cae := y if s < largo + 0.9 else 0.0
			var abre := cae * TALUD + minf(cae, 0.12)
			var tramo: Array = []
			for k: float in [1.0, 0.72, 0.45, 0.2, 0.06]:
				var bulto := _ruido.get_noise_3d(s * 1.7, k * 3.0, lado * 20.0) * 0.22 * minf(1.0, cae)
				tramo.append([Vector3(borde + lado * (abre * pow(k, 0.7) + bulto), y + REBASA - (cae + 0.1) * k if cae > 0.0 else y + REBASA, -s),
					Vector3(lado, 0.45, cuesta * 0.4).normalized(), cae * k, suelto])
			for k: float in [1.0, 0.7]:
				tramo.append([Vector3(borde * k, y + REBASA, -s), arriba, 0.0, suelto])
			if lado > 0.0:
				tramo.reverse()
			fila.append_array(tramo)
		filas.append(fila)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		for j in filas[i].size() - 1:
			var a: Array = filas[i][j]
			var b: Array = filas[i][j + 1]
			var c: Array = filas[i + 1][j + 1]
			var d: Array = filas[i + 1][j]
			for v: Array in [a, c, b, a, d, c]:
				st.set_normal(v[1])
				st.set_uv(Vector2(v[0].x, -v[0].z))
				st.set_color(Color(v[2] / 4.0, v[3], 0))
				st.add_vertex(v[0])
	st.generate_tangents()
	var malla := st.commit()
	malla.surface_set_material(0, _material())
	return malla


func _material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://sombreadores/cuesta.gdshader")
	var dibujos := {"camino": "roca" if cueva else "tierra", "orilla": "roca" if cueva else "hierba_campo", "talud": "acantilado_cueva" if cueva else "acantilado"}
	for u: String in dibujos:
		m.set_shader_parameter(u, load("res://arte/suelo/%s.png" % dibujos[u]))
		m.set_shader_parameter(u + "_relieve", load("res://arte/suelo/%s_relieve.png" % dibujos[u]))
	m.set_shader_parameter(&"metros_talud", Vector2(5.12, 5.12) if cueva else Vector2(1.5, 1.35))
	m.set_shader_parameter(&"corrido", 0.0 if cueva else 0.37)
	m.set_shader_parameter(&"medio", ancho / 2)
	m.set_shader_parameter(&"cueva", cueva)
	return m


## Troncos medio enterrados, sujetos con dos estacas. Son dibujo: se pisa la cuesta, no el tronco.
func _troncos() -> void:
	var cuantos := roundi(_corona() / 0.85) - 1
	if cuantos < 1:
		return
	var tabla: ShaderMaterial = load("res://materiales/tabla.tres").duplicate()
	tabla.set_shader_parameter(&"tinte", Color(0.86, 0.72, 0.62) if cueva else Color(0.74, 0.55, 0.45)) # más oscuro que la tierra, para que se vea
	for i in cuantos:
		var s := _corona() * (i + 1.0) / (cuantos + 1.0)
		var mitad := ancho / 2 - 0.42 + _ruido.get_noise_2d(i * 9.0, 7.0) * 0.3
		var m := Malla.new()
		_rollo(m, mitad, 0.14)
		for lado: float in [-1.0, 1.0]:
			var x := lado * (mitad - 0.22)
			m.caja(Vector3(x - 0.06, -0.2, 0.12), Vector3(x + 0.06, 0.24, 0.24), Vector2(1.5, 0.27))
		var mi := MeshInstance3D.new()
		mi.mesh = m.terminar(tabla)
		mi.position = Vector3(_ruido.get_noise_2d(i * 13.0, 60.0) * 0.25, _altura(s) + 0.04, -s)
		mi.rotation = Vector3(0, _ruido.get_noise_2d(i * 17.0, 90.0) * 0.16, 0)
		add_child(mi)


## Un tronco de ocho caras tumbado a lo largo de X.
func _rollo(m: Malla, mitad: float, radio: float) -> void:
	for k in 8:
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		var p := Vector2(cos(a), sin(a)) * radio
		var q := Vector2(cos(b), sin(b)) * radio
		m.cara(Vector3(-mitad, p.x, p.y), Vector3(-mitad, q.x, q.y), Vector3(mitad, q.x, q.y), Vector3(mitad, p.x, p.y), 0, k * 0.29, 0, (k + 1) * 0.29)
		m.triangulo(Vector3(mitad, 0, 0), Vector3(mitad, p.x, p.y), Vector3(mitad, q.x, q.y), Vector2.ZERO, Vector2(0.06, 0), Vector2(0.06, 0.3))
		m.triangulo(Vector3(-mitad, 0, 0), Vector3(-mitad, q.x, q.y), Vector3(-mitad, p.x, p.y), Vector2.ZERO, Vector2(0.06, 0.3), Vector2(0.06, 0))


## Piedras al pie y a media cuesta, y matas de flores en el campo.
func _adornos() -> void:
	var sitios := [[-1.0, 0.25, "rocas", 0.55], [1.0, 0.7, "rocas", 0.42]]
	if not cueva:
		sitios.append_array([[1.0, 0.12, "flores", 0.6], [-1.0, 0.62, "flores", 0.5]])
	for q: Array in sitios:
		var s: float = _corona() * q[1]
		var f := Figura.new()
		f.dibujo = load("res://arte/objetos/%s.png" % q[2])
		f.relieve = load("res://arte/objetos/%s_relieve.png" % q[2])
		f.alto = q[3]
		f.position = Vector3(q[0] * (ancho / 2 - 0.12), _altura(s) - 0.03, -s)
		f.rotation.y = -global_rotation.y
		add_child(f)
