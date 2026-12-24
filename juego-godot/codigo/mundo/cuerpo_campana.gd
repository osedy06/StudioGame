class_name CuerpoCampana
extends Node3D
## Campana de verdad, en 3D y torneada, con su armazón de madera. El nodo de la campana cuelga del punto de giro.
## clase: bronce, plata, hierro o hueso. Cada una tiene su color, su desgaste y su grabado.

const LADOS := 28
## Radio y altura (metros, hacia abajo desde la corona) del perfil de fuera y del de dentro.
const FUERA := [[0.0, 0.0], [0.13, 0.0], [0.22, -0.035], [0.275, -0.1], [0.3, -0.19], [0.315, -0.21], [0.315, -0.235], [0.302, -0.25], [0.315, -0.4],
	[0.345, -0.55], [0.385, -0.68], [0.405, -0.695], [0.415, -0.73], [0.41, -0.745], [0.46, -0.84], [0.535, -0.94], [0.555, -0.975], [0.55, -1.01], [0.51, -1.02]]
const DENTRO := [[0.51, -1.02], [0.42, -0.86], [0.34, -0.66], [0.28, -0.35], [0.2, -0.12], [0.0, -0.08]]
const TONOS := {
	"bronce": [Color("3a1a0c"), Color("8a4a16"), Color("d9932b"), Color("ffe08a"), Color("4f8a6a")],
	"plata": [Color("232b45"), Color("5f7196"), Color("a9bcd6"), Color("f4fbff"), Color("3b4668")],
	"hierro": [Color("14141c"), Color("33353f"), Color("5a5e6b"), Color("a3a9b5"), Color("8a3f1c")],
	"hueso": [Color("4a3524"), Color("a08a62"), Color("dccba0"), Color("fff8dc"), Color("5c4430")]}

var clase := "bronce"
var _badajo := Node3D.new()


static func nuevo(que: String) -> CuerpoCampana:
	var c := CuerpoCampana.new()
	c.clase = que
	return c


func _ready() -> void:
	var metal := ShaderMaterial.new()
	metal.shader = load("res://sombreadores/campana.gdshader")
	for i in 5:
		metal.set_shader_parameter(["hondo", "sombra", "medio", "brillo", "gasto"][i], TONOS[clase][i])
	metal.set_shader_parameter(&"grietas", clase == "hueso")
	metal.set_shader_parameter(&"cuanto_gasto", {"bronce": 0.42, "plata": 0.3, "hierro": 0.5, "hueso": 0.35}[clase])
	var linea := ShaderMaterial.new()
	linea.shader = load("res://sombreadores/heroe_contorno.gdshader")
	linea.set_shader_parameter(&"grosor", 0.018)
	metal.next_pass = linea
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tornear(st, FUERA, 0.0, Vector3(0, -0.1, 0))
	_tornear(st, DENTRO, 1.0, Vector3(0, -0.1, 0))
	_asa(st)
	_pieza(self, st, metal)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tornear(st, [[0.0, 0.0], [0.028, 0.0], [0.03, -0.62], [0.075, -0.68], [0.1, -0.76], [0.075, -0.84], [0.0, -0.87]], 0.0, Vector3.ZERO, 10)
	_badajo.position.y = -0.3
	add_child(_badajo)
	_pieza(_badajo, st, metal)


func mecer(giro: float) -> void:
	rotation.z = giro
	_badajo.rotation.z = -giro * 1.5


func _pieza(padre: Node3D, st: SurfaceTool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, m)
	padre.add_child(mi)


## COLOR.r = 1 por dentro de la campana. UV: vuelta (metros) y altura.
func _tornear(st: SurfaceTool, perfil: Array, interior: float, mueve: Vector3, lados := LADOS) -> void:
	var normales: Array[Vector2] = []
	for i in perfil.size():
		var a: Array = perfil[maxi(0, i - 1)]
		var b: Array = perfil[mini(perfil.size() - 1, i + 1)]
		normales.append(Vector2(a[1] - b[1], b[0] - a[0]).normalized())
	st.set_color(Color(interior, 0, 0))
	for i in perfil.size() - 1:
		for k in lados:
			var q: Array = []
			for e: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var g := TAU * e.y / lados
				var r: float = perfil[e.x][0]
				q.append([Vector3(sin(g) * r, perfil[e.x][1], cos(g) * r) + mueve, Vector3(sin(g) * normales[e.x].x, normales[e.x].y, cos(g) * normales[e.x].x), Vector2(g * 0.4, perfil[e.x][1])])
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[v][1])
				st.set_uv(q[v][2])
				st.add_vertex(q[v][0])


## El asa con la que cuelga: un aro grueso.
func _asa(st: SurfaceTool) -> void:
	st.set_color(Color(0, 1, 0))
	for i in 12:
		for k in 8:
			var q: Array = []
			for e: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var a := TAU * e.x / 12.0
				var b := TAU * e.y / 8.0
				var fuera := Vector3(cos(a), sin(a), 0)
				var n := fuera * cos(b) + Vector3.BACK * sin(b)
				q.append([Vector3(0, -0.04, 0) + fuera * 0.1 + n * 0.036, n, Vector2(a * 0.1, b * 0.03)])
			for v: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(q[v][1])
				st.set_uv(q[v][2])
				st.add_vertex(q[v][0])


# ---- El armazón ---------------------------------------------------------------------------------------

## Dos postes con la veta a lo largo, travesaño que sobresale, tornapuntas, herrajes y piedras en la base.
static func armazon(medio: float, alto: float) -> MeshInstance3D:
	var m := Malla.new()
	for s: float in [-1.0, 1.0]:
		_viga(m, Vector3(s * medio, -0.1, 0), Vector3(s * medio, alto, 0), 0.26)
		_viga(m, Vector3(s * medio, alto - 0.75, 0), Vector3(s * (medio - 0.62), alto - 0.06, 0), 0.13)
	_viga(m, Vector3(-medio - 0.42, alto + 0.04, 0), Vector3(medio + 0.42, alto + 0.04, 0), 0.3)
	var malla := m.terminar(load("res://materiales/tabla.tres"))
	m = Malla.new()
	for x: float in [-medio, -0.13, 0.13, medio]:
		m.caja(Vector3(x - 0.045, alto - 0.13, -0.17), Vector3(x + 0.045, alto + 0.21, 0.17), Vector2(1, 1))
	for s: float in [-1.0, 1.0]:
		m.caja(Vector3(s * medio - 0.15, 0.42, -0.15), Vector3(s * medio + 0.15, 0.5, 0.15), Vector2(1, 1))
	m.caja(Vector3(-0.05, alto - 0.2, -0.03), Vector3(0.05, alto - 0.08, 0.03), Vector2(1, 1))
	var hierro := StandardMaterial3D.new()
	hierro.albedo_color = Color("3a3d4a")
	hierro.roughness = 0.6
	m.terminar(hierro, malla)
	m = Malla.new()
	for s: float in [-1.0, 1.0]:
		m.caja(Vector3(s * medio - 0.27, -0.1, -0.25), Vector3(s * medio + 0.27, 0.2, 0.25), Vector2(2.818, 1.523))
	m.terminar(load("res://materiales/muro.tres"), malla)
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	return mi


static func _viga(m: Malla, a: Vector3, b: Vector3, grueso: float) -> void:
	var eje := (b - a).normalized()
	var z := Vector3.BACK * grueso / 2
	var x := eje.cross(Vector3.BACK) * grueso / 2
	var L := a.distance_to(b) / 1.5
	var esquinas := [x + z, z - x, -x - z, x - z]
	for i in 4:
		var p: Vector3 = esquinas[i]
		var q: Vector3 = esquinas[(i + 1) % 4]
		var u := i * 0.31 + a.x * 0.17
		_larga(m, a + q, a + p, b + p, b + q, u, L)
	m.cara(b + esquinas[1], b + esquinas[0], b + esquinas[3], b + esquinas[2], 0, 0.9, 0.12, 0.1)
	m.cara(a + esquinas[2], a + esquinas[3], a + esquinas[0], a + esquinas[1], 0, 0.9, 0.12, 0.1)


## Una cara con la veta corriendo de a hacia b.
static func _larga(m: Malla, a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float, L: float) -> void:
	m.triangulo(a, b, c, Vector2(u, 0.96), Vector2(u, 0.04), Vector2(u + L, 0.04))
	m.triangulo(a, c, d, Vector2(u, 0.96), Vector2(u + L, 0.04), Vector2(u + L, 0.96))
