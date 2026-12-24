class_name CuerpoJefe
extends Node3D
## Base del cuerpo de los jefes: arma el esqueleto, dobla brazos y piernas hacia sus objetivos y mueve lo que cuelga.
## Solo mueve el cuerpo; no sabe pelear. Mira hacia +z, con el origen en los pies.
## Uso: reproducir("nombre") y seguir(delta) en cada cuadro.

## Partes de una postura. Las que acaban en _R son giros (radianes); el resto, metros.
enum { RAIZ, RAIZ_R, CADERA, CADERA_R, VIENTRE_R, PECHO_R, CUELLO_R, CABEZA_R, BOCA, OREJA_D, OREJA_I, MANO_D, MANO_I, MANO_D_R, MANO_I_R,
	APOYA, DEDOS, PIE_D, PIE_I, PUNTAS, CODO_D, CODO_I,
	MANO2_D, MANO2_I, MANO2_D_R, MANO2_I_R, DEDOS2, TOTAL } ## los MANO2 son del segundo par de brazos, para quien lo tenga

@export var modelo: ModeloJefe
@export var automatico := false          ## se mueve solo, sin que nadie llame a seguir()

var pose := PackedVector3Array()
var movimiento := "reposo"
var t := 0.0                             ## tiempo en el movimiento actual
var fase := 0.0                          ## punto del paso, de 0 a 1
var velocidad := 0.0                     ## a la que avanza por el suelo, para que los pies no patinen
var malla: MeshInstance3D
var _reloj := 0.0
var _esqueleto := Skeleton3D.new()
var _j := PackedVector3Array()           ## articulaciones en reposo
var _id := {}
var _g: Array[Transform3D] = []
var _colgantes: Array[Dictionary] = []
var _y_pie := [0.0, 0.0]
var _suave: Array = []


func _ready() -> void:
	for i in modelo.piel.get_bind_count():
		var n := modelo.piel.get_bind_name(i)
		_id[String(n)] = i
		_j.append(-modelo.piel.get_bind_pose(i).origin)
		_esqueleto.add_bone(n)
		_esqueleto.set_bone_parent(i, modelo.padres[i])
		_esqueleto.set_bone_rest(i, Transform3D(Basis.IDENTITY, _resto(i)))
	add_child(_esqueleto)
	malla = MeshInstance3D.new()
	malla.mesh = modelo.malla
	malla.skin = modelo.piel
	malla.material_override = modelo.material
	malla.extra_cull_margin = 2.0
	_esqueleto.add_child(malla)
	malla.skeleton = NodePath("..")
	_g.resize(_j.size())
	pose = base()
	_montar_colgantes()
	seguir(0.0)


func _process(delta: float) -> void:
	if automatico:
		seguir(delta)


func _resto(i: int) -> Vector3:
	return _j[i] - (_j[modelo.padres[i]] if modelo.padres[i] >= 0 else Vector3.ZERO)


# ---------------------------------------------------------------------------------------------------------
# Lo que cambia cada jefe
# ---------------------------------------------------------------------------------------------------------

## Postura de pie, sin hacer nada.
func base() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(TOTAL)
	return p


## Postura que toca ahora según el movimiento y el tiempo.
func _postura() -> PackedVector3Array:
	return base()


func _montar_colgantes() -> void:
	pass


## Cuánto dura un movimiento; 0 si se repite sin fin.
func duracion(_nombre: String) -> float:
	return 0.0


func _rapidez() -> float:
	return 14.0


# ---------------------------------------------------------------------------------------------------------

## Empieza un movimiento y devuelve cuánto dura (0: no acaba solo).
func reproducir(nombre: String) -> float:
	movimiento = nombre
	t = 0.0
	return duracion(nombre)


func seguir(delta: float) -> void:
	_reloj += delta
	t += delta
	var quiere := _postura()
	var k := 1.0 - exp(-_rapidez() * delta) if delta > 0.0 else 1.0
	for i in TOTAL:
		pose[i] = pose[i].lerp(quiere[i], k)
	_doblar(delta)


## Lugar de un hueso en el mundo (para golpes, chispas o sonido).
func donde(hueso: String, desplazado := Vector3.ZERO) -> Vector3:
	return global_transform * (_g[_id[hueso]] * desplazado)


## Una postura nueva a partir de otra, cambiando solo algunas partes.
func con(p: PackedVector3Array, cambios: Dictionary) -> PackedVector3Array:
	var q := p.duplicate()
	for i: int in cambios:
		q[i] = cambios[i]
	return q


func mezcla(a: PackedVector3Array, b: PackedVector3Array, k: float) -> PackedVector3Array:
	var p := a.duplicate()
	for i in p.size():
		p[i] = a[i].lerp(b[i], k)
	return p


## Posturas clave en el tiempo: [[segundo, postura, curva], ...]. Curva: 0 suave, 1 arranca lento (golpe), -1 frena (llegada).
func claves(lista: Array, u: float) -> PackedVector3Array:
	var i := 0
	while i < lista.size() - 2 and u > lista[i + 1][0]:
		i += 1
	var a: Array = lista[i]
	var b: Array = lista[i + 1]
	var k := clampf((u - a[0]) / maxf(0.001, b[0] - a[0]), 0, 1)
	var c: int = b[2] if b.size() > 2 else 0
	k = k * k * k if c == 1 else 1.0 - pow(1.0 - k, 3) if c == -1 else smoothstep(0.0, 1.0, k)
	return mezcla(a[1], b[1], k)


func _girar(p: Vector3) -> Basis:
	return Basis.from_euler(p)


func _poner(hueso: String, giro := Basis.IDENTITY) -> void:
	var i: int = _id[hueso]
	var m := _g[modelo.padres[i]]
	_g[i] = Transform3D(m.basis * giro, m * _resto(i))


func _doblar(delta: float) -> void:
	var raiz := Transform3D(_girar(pose[RAIZ_R]), pose[RAIZ])
	var de_pie := clampf(1.0 - absf(pose[RAIZ_R].x) * 2.5 - absf(pose[RAIZ_R].z) * 2.5, 0, 1)
	_g[0] = raiz * Transform3D(_girar(pose[CADERA_R]), _j[0] + pose[CADERA])
	_poner("vientre", _girar(pose[VIENTRE_R]))
	_poner("pecho", _girar(pose[PECHO_R]))
	_poner("cuello", _girar(pose[CUELLO_R]))
	_poner("cabeza", _girar(pose[CABEZA_R]))
	_extras()
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		_brazo(l, lado, pose[MANO_D + s], pose[MANO_D_R + s], pose[CODO_D + s], pose[DEDOS][s], clampf(pose[APOYA][s], 0, 1), raiz)
		if not _id.has("muslo" + l): # hay jefes que flotan
			continue
		# pierna
		var pie := _j[_id["pie" + l]]
		var p := pie + pose[PIE_D + s]
		var pide := 0.0
		if de_pie > 0.0 and is_inside_tree() and Juego.zona:
			var w := global_transform * Vector3(p.x, 0, p.z)
			pide = clampf(Juego.suelo_en(w.x, w.z, global_position.y + 0.9) - global_position.y, -0.5, 0.5) * de_pie
		_y_pie[s] = lerpf(_y_pie[s], pide, 1.0 - exp(-18.0 * delta))
		var punta: float = pose[PUNTAS][s]
		p.y += _y_pie[s] + sin(maxf(0.0, punta)) * 0.22
		_poner("muslo" + l)
		_miembro("muslo" + l, "pierna" + l, "pie" + l, raiz * p, _g[0].basis * Vector3(lado * 0.22, 0.1, 1))
		_g[_id["pie" + l]].basis = raiz.basis * Basis.from_euler(Vector3(punta, 0, 0))
		_poner("dedos_pie" + l, Basis.from_euler(Vector3(-maxf(0.0, punta) * 0.9, 0, 0)))
	_colgar(delta)
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])


func _brazo(l: String, lado: float, mueve: Vector3, giro: Vector3, dobla: Vector3, dedos: float, apoya: float, raiz: Transform3D) -> void:
	# brazo: la mano va a un punto medido desde el pecho o, si apoya, desde el suelo
	var pecho := _g[_id["pecho"]]
	var hombro0 := pecho * (_j[_id["brazo" + l]] - _j[_id["pecho"]])
	var libre := pecho * (_j[_id["mano" + l]] - _j[_id["pecho"]] + mueve)
	var fijo := raiz * (Vector3(_j[_id["mano" + l]].x, 0, _j[_id["mano" + l]].z) + mueve)
	var meta := libre.lerp(fijo, apoya)
	var sube := pecho.basis.inverse() * (meta - hombro0)
	var alza := clampf(sube.y * 0.42 + 0.42, 0.0, 0.75)
	_poner("clavicula" + l, Basis.from_euler(Vector3(0, -lado * clampf(sube.z * 0.28 - 0.08, -0.3, 0.4), lado * alza)))
	_poner("brazo" + l)
	# el codo sigue el giro natural del hombro, pasando siempre por el costado: así el brazo no se retuerce
	var rh: Vector3 = (_j[_id["mano" + l]] - _j[_id["brazo" + l]]).normalized()
	var rc: Vector3 = _j[_id["antebrazo" + l]] - _j[_id["brazo" + l]]
	rc = (rc - rh * rc.dot(rh)).normalized()
	var paso := Vector3(lado * 0.8, -0.35, 0.45).normalized()
	var hacia := (pecho.basis.inverse() * (meta - _g[_id["brazo" + l]].origin)).normalized()
	var codo := pecho.basis * (Quaternion(paso, hacia) * (Quaternion(rh, paso) * rc) + dobla)
	_miembro("brazo" + l, "antebrazo" + l, "mano" + l, meta, codo)
	var mano: int = _id["mano" + l]
	var g := _g[mano]
	if apoya > 0.01: # la palma se asienta en el suelo en vez de seguir al antebrazo
		g.basis = Basis(Quaternion(g.basis.orthonormalized()).slerp(Quaternion(raiz.basis.orthonormalized()), apoya))
	g.basis = g.basis * _girar(giro)
	_g[mano] = g
	_poner("dedos" + l, Basis(Vector3(0, 0, 1), -lado * dedos))
	_poner("puntas" + l, Basis(Vector3(0, 0, 1), -lado * dedos * 0.9))
	_poner("pulgar" + l, Basis(Vector3(0, 0, 1), lado * dedos * 0.6))


func _extras() -> void:
	pass


func _marco(a: Vector3, b: Vector3) -> Basis:
	return Basis(a, b, a.cross(b))


## Dos huesos que llegan a un punto. "polo": hacia dónde apunta el codo o la rodilla.
func _miembro(ha: String, hb: String, hc: String, hasta: Vector3, polo: Vector3) -> void:
	var i: int = _id[ha]
	var k: int = _id[hb]
	var m: int = _id[hc]
	var desde := _g[i].origin
	var a := _j[i].distance_to(_j[k])
	var b := _j[k].distance_to(_j[m])
	var d := hasta - desde
	var largo := clampf(d.length(), (a + b) * 0.42, (a + b) * 0.995)
	d = d.normalized()
	var ca := clampf((a * a + largo * largo - b * b) / (2.0 * a * largo), -1, 1)
	var pl := (polo - d * polo.dot(d)).normalized()
	var medio := desde + d * a * ca + pl * a * sqrt(1.0 - ca * ca)
	var fin := desde + d * largo
	# hacia dónde dobla en reposo
	var r := (_j[m] - _j[i]).normalized()
	var pr := _j[k] - _j[i]
	pr = (pr - r * pr.dot(r)).normalized()
	for n in 2:
		var u0 := (_j[k] - _j[i]).normalized() if n == 0 else (_j[m] - _j[k]).normalized()
		var v0 := (pr - u0 * pr.dot(u0)).normalized()
		var u := (medio - desde).normalized() if n == 0 else (fin - medio).normalized()
		var v := (pl - u * pl.dot(u)).normalized()
		_g[i if n == 0 else k] = Transform3D(_marco(u, v) * _marco(u0, v0).transposed(), desde if n == 0 else medio)
	_g[m] = Transform3D(_g[k].basis, fin)


# ---------------------------------------------------------------------------------------------------------
# Campanas, telas y cadenas: cuelgan de su hueso y se balancean solas
# ---------------------------------------------------------------------------------------------------------

## largo: del péndulo, en metros. sujeta: 0 cuelga libre, 1 no se mueve. freno: lo rápido que se calma.
func _colgante(hueso: String, largo: float, sujeta := 0.0, freno := 2.5, abre := 1.3) -> void:
	_colgantes.append({"i": _id[hueso], "largo": largo, "sujeta": sujeta, "freno": freno, "abre": abre, "p": Vector3.INF, "v": Vector3.ZERO})


func _colgar(delta: float) -> void:
	var mundo := global_transform if is_inside_tree() else Transform3D.IDENTITY
	var inv := mundo.affine_inverse()
	for c in _colgantes:
		var i: int = c.i
		var m := _g[modelo.padres[i]]
		var o := m * _resto(i)
		var ancla := mundo * o
		var quieta := (mundo.basis * m.basis * Vector3.DOWN).normalized()
		var p: Vector3 = c.p
		if p == Vector3.INF or p.distance_to(ancla) > 2.0 or delta <= 0.0:
			p = ancla + Vector3.DOWN * c.largo
			c.v = Vector3.ZERO
		else:
			var dt := minf(delta, 0.05)
			var v: Vector3 = (c.v + Vector3.DOWN * 14.0 * dt) * exp(-c.freno * dt)
			var antes := p
			p += v * dt
			var dir := (p - ancla).normalized()
			dir = dir.slerp(quieta, 1.0 - exp(-c.sujeta * 60.0 * dt)) if dir.dot(quieta) > -0.95 else quieta
			var a := dir.angle_to(quieta) # no atraviesa el cuerpo: no se aparta más de "abre"
			if a > c.abre:
				dir = quieta.slerp(dir, c.abre / a)
			p = ancla + dir * c.largo
			c.v = (p - antes) / dt
		c.p = p
		var hacia := (inv.basis * (p - ancla)).normalized()
		var abajo := (m.basis * Vector3.DOWN).normalized()
		_g[i] = Transform3D(Basis(Quaternion(abajo, hacia)) * m.basis if abajo.dot(hacia) > -0.99 else m.basis, o)
