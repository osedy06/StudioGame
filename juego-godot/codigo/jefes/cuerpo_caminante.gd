class_name CuerpoCaminante
extends CuerpoBicho
## Cuerpo de El Que Camina: un sapo enorme con un islote en el lomo (herramientas/jefes/caminante.py). Solo mueve el cuerpo; no
## sabe pelear. Mira hacia +z, con el origen en el agua.
## Se le dice cómo está con las variables de abajo, y seguir(delta) en cada cuadro. Los pies se quedan donde pisan.

const RADIO := Vector2(2.3, 2.55)        ## del lomo que asoma cuando está echado, a los lados y a lo largo
const LOMO := Vector3(0, 4.31, 0.5)      ## su centro en el modelo, a ras de agua cuando está echado
const DE_PIE := -0.75                    ## a qué altura quedan los pies: vadea
const RABADILLA := Vector3(0, 0.6, -2.3) ## se levanta girando por aquí
const PATAS := ["mano_d", "mano_i", "pie_d", "pie_i"]
const CARNE := Color(0.72, 0.33, 0.32)

var alza := 1.0                          ## 0, echado con el lomo a ras de agua · 1, de pie
var hunde := 0.0                         ## 1, bajo el agua del todo
var ladea := 0.0                         ## se levanta de delante (radianes)
var cabecea := 0.0                       ## baja la cabeza (radianes)
var ojos := 1.0                          ## 0 cerrados, 1 abiertos
var boca := 0.0                          ## lo que la abre (radianes)
var papada := 0.0                        ## 1, hinchada
var saca := 0.0                          ## 1, la lengua llega a "blanco"
var blanco := Vector3.ZERO               ## dónde da la lengua, en el mundo
var tiembla := 0.0
var lomo := Node3D.new()                 ## lo que va encima del islote cuelga de aquí
var forma := CollisionShape3D.new()      ## para pisarlo cuando está echado

var _y := DE_PIE
var _v := PackedFloat32Array([0, 0, 1, 0, 0, 0]) ## por dónde van ladea, cabecea, ojos, boca, papada y saca
var _pies: Array[Dictionary] = []
var _lengua := ImmediateMesh.new()


func _init() -> void:
	modelo = load("res://modelos/jefes/caminante.tres")


func _ready() -> void:
	for i in 4:
		_pies.append({"p": Vector3.ZERO, "de": Vector3.ZERO, "t": 1.0})
	add_child(lomo)
	var suelo := AnimatableBody3D.new()
	suelo.collision_layer = Capas.SUELO
	suelo.collision_mask = 0
	suelo.sync_to_physics = false
	var c := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for r: float in [0.0, 0.35, 0.65, 0.85, 1.0]:
		for i in 16:
			var q := Vector2.from_angle(TAU * i / 16.0) * RADIO * r
			pts.append(Vector3(q.x, altura(q.x, q.y), q.y))
			if r == 1.0:
				pts.append(Vector3(q.x * 0.8, -1.0, q.y * 0.8))
	c.points = pts
	forma.shape = c
	suelo.add_child(forma)
	lomo.add_child(suelo)
	var m := MeshInstance3D.new()
	m.mesh = _lengua
	m.material_override = _mate(CARNE)
	m.material_override.roughness = 0.35
	m.top_level = true
	m.extra_cull_margin = 8.0
	add_child(m)
	super()
	plantar()


## Alto del lomo en un punto, medido desde su centro.
static func altura(x: float, z: float) -> float:
	var k := Vector2(x / RADIO.x, z / RADIO.y).length()
	return 0.95 - 0.95 * k * k


func _quiere() -> PackedFloat32Array:
	return PackedFloat32Array([ladea, cabecea, ojos, boca, papada, saca])


func _alto() -> float:
	return lerpf(-0.45 - LOMO.y, DE_PIE, alza) - hunde * 4.0


## Todo a su sitio de golpe, sin venir de donde estaba.
func plantar() -> void:
	_y = _alto()
	_v = _quiere()
	for i in 4:
		_pies[i].p = _sitio_pie(i)
		_pies[i].t = 1.0
	seguir(0.0)


func _sitio_pie(i: int) -> Vector3:
	var p := global_transform * (_j[_id[PATAS[i]]] as Vector3)
	p.y += DE_PIE
	return p


func seguir(delta: float) -> void:
	_y = lerpf(_y, _alto(), 1.0 - exp(-(5.0 if hunde > 0.0 else 3.2) * delta))
	var quiere := _quiere()
	var rapidez: Array[float] = [7.0, 5.0, 9.0, 14.0, 5.0, 26.0 if saca > 0.0 else 12.0]
	for i in 6:
		_v[i] = lerpf(_v[i], quiere[i], 1.0 - exp(-rapidez[i] * delta))
	super(delta)
	_dibujar_lengua()


func _doblar(delta: float) -> void:
	if _pies.is_empty():
		return
	var respira := sin(_reloj * (0.9 if ojos < 0.7 else 1.7))
	var tirita := Vector3(sin(_reloj * 53.0), sin(_reloj * 61.0), 0) * 0.05 * tiembla
	var gira := Transform3D(Basis(Vector3.RIGHT, -_v[0]), RABADILLA) * Transform3D(Basis.IDENTITY, -RABADILLA)
	_g[0] = Transform3D(Basis.IDENTITY, tirita + Vector3.UP * (_y + respira * 0.05)) * gira * Transform3D(Basis.IDENTITY, _j[0])
	lomo.transform = _g[0] * Transform3D(Basis.IDENTITY, LOMO - _j[0])
	_poner("cabeza", Basis.from_euler(Vector3(_v[1] - _v[3] * 0.3 + respira * 0.015, 0, 0)))
	_poner("boca", Basis(Vector3.RIGHT, _v[3] * 0.75))
	_poner("papada", Basis.from_scale(Vector3.ONE * (1.0 + respira * 0.03) + Vector3(0.22, 0.16, 0.3) * _v[4]))
	var parpadea := 1.0 - smoothstep(0.0, 0.09, absf(fmod(_reloj, 4.3) - 0.2))
	var cierra := maxf(1.0 - _v[2], parpadea)
	for l: String in ["_d", "_i"]:
		_poner("parpado" + l, Basis.from_scale(Vector3.ONE * lerpf(1.0, 2.35, cierra)))
	for i in 3:
		_poner("cola%d" % (i + 1), Basis.from_euler(Vector3(0, sin(_reloj * 1.3 - i * 0.8) * 0.12 * (0.4 + i * 0.4), 0)))
	_poner("arbol", Basis.from_euler(Vector3(sin(_reloj * 0.9) * 0.015 + _v[0] * 0.15, 0, sin(_reloj * 1.1) * 0.02)))
	for i in 8:
		_poner("juncos%d" % i, Basis.from_euler(Vector3(sin(_reloj * 1.4 + i) * 0.06 + _v[0] * 0.3, 0, sin(_reloj * 1.7 + i * 2.0) * 0.06)))
	_andar(delta)
	var inv := global_transform.affine_inverse()
	for i in 4:
		var l := "_d" if i % 2 == 0 else "_i"
		var lado := -1.0 if i % 2 == 0 else 1.0
		var de: Array = ["brazo" + l, "antebrazo" + l, "mano" + l] if i < 2 else ["muslo" + l, "pierna" + l, "pie" + l]
		_poner(de[0])
		_miembro(de[0], de[1], de[2], inv * (_pies[i].p as Vector3), Vector3(lado * 0.8, 0.5, -0.4) if i < 2 else Vector3(lado * 0.7, 0.4, 0.8))
		var cae := clampf((_v[0] - 0.12) * 2.0, 0.0, 0.7) if i < 2 else 0.0
		_g[_id[de[2]]].basis = Basis(Vector3.RIGHT, cae)
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])


## Los pies se quedan clavados hasta que el cuerpo tira de ellos; entonces dan una zancada. Al levantarse de delante, las manos van con él.
func _andar(delta: float) -> void:
	for i in 4:
		var f := _pies[i]
		var suelta := alza < 0.3 or hunde > 0.2
		if suelta or (i < 2 and ladea > 0.25):
			var va := global_transform * (_g[0] * (_j[_id[PATAS[i]]] - _j[0] + (Vector3.ZERO if suelta else Vector3(0, 0.5, 0.5))))
			f.p = va if suelta or delta <= 0.0 else (f.p as Vector3).lerp(va, 1.0 - exp(-12.0 * delta))
			f.t = 1.0
			f.sube = not suelta
			continue
		var meta := _sitio_pie(i)
		if f.get("sube", false): # baja las manos de golpe
			f.p = (f.p as Vector3).lerp(meta, 1.0 - exp(-24.0 * delta))
			f.sube = (f.p as Vector3).distance_to(meta) > 0.1
			continue
		if f.t < 1.0:
			f.t = minf(1.0, f.t + delta / 0.34)
			f.p = (f.de as Vector3).lerp(meta, smoothstep(0.0, 1.0, f.t)) + Vector3.UP * sin(f.t * PI) * 0.7
			if f.t >= 1.0 and is_inside_tree():
				var agua := Vector3(f.p.x, -0.32, f.p.z)
				Efectos.chispas(agua, 7, Color(0.6, 0.82, 0.78), 2.6)
				Efectos.anillo(agua, Color(0.55, 0.8, 0.78), 1.4)
				Sonido.en("salpicar", agua, 0.35)
			continue
		if (f.p as Vector3).distance_to(meta) > 0.9 and _pies[[1, 0, 3, 2][i]].t >= 1.0:
			f.de = f.p
			f.t = 0.0


## Sale del fondo de la boca, cae un poco por su peso y acaba en una punta gorda.
func _dibujar_lengua() -> void:
	_lengua.clear_surfaces()
	if _v[5] < 0.03:
		return
	var raiz := donde("boca", Vector3(0, 0.36, 0.4))
	var labio := donde("boca", Vector3(0, 0.46, 2.3))
	var punta := labio.lerp(blanco, _v[5])
	var alto := (1.0 - _v[5]) * 0.6
	var p := PackedVector3Array([raiz, raiz.lerp(labio, 0.6)])
	var r := PackedFloat32Array([0.5, 0.46])
	for i in 11:
		var u := i / 10.0
		p.append(labio.lerp(punta, u) + Vector3.UP * sin(u * PI) * alto)
		r.append(lerpf(0.36, 0.17, u))
	var va := (punta - labio).normalized()
	for q: Array in [[0.12, 0.34], [0.3, 0.42], [0.48, 0.3], [0.56, 0.02]]:
		p.append(punta + va * (q[0] - 0.3))
		r.append(q[1])
	_lengua.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var aros := []
	for i in p.size():
		var t_ := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var x := t_.cross(Vector3.UP if absf(t_.y) < 0.95 else Vector3.BACK).normalized()
		var y := x.cross(t_)
		var aro := []
		for j in 11: # más ancha que alta
			var g := TAU * j / 10.0
			aro.append([p[i] + x * cos(g) * r[i] + y * sin(g) * r[i] * 0.55, (x * cos(g) * 0.55 + y * sin(g)).normalized()])
		aros.append(aro)
	for i in aros.size() - 1:
		for j in 10:
			for v: Array in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				_lengua.surface_set_normal(aros[v[0]][v[1]][1])
				_lengua.surface_add_vertex(aros[v[0]][v[1]][0])
	_lengua.surface_end()


static func _mate(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
