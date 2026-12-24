class_name CuerpoCaballero
extends CuerpoJefe
## El cuerpo del Caballero del Espejo: una armadura sin nadie dentro. Se mueve recto y medido, y siempre lleva la espada en la derecha.
## Movimientos: reposo, imita, andar, correr, guardia, aviso_tajo, tajo, aviso_estocada, estocada, choque, aturdido, levanta, herido, derrota.

const FILO := OREJA_D            ## hacia dónde apunta la espada, visto desde el cuerpo
const CANTO := OREJA_I           ## hacia dónde mira el filo
const LUZ := BOCA                ## x: cuánto alumbran las grietas
const DURA := {"aviso_tajo": 0.7, "tajo": 0.7, "aviso_estocada": 0.95, "estocada": 0.8, "choque": 0.6, "levanta": 1.1, "herido": 0.5, "derrota": 3.6}
## Segundo exacto en que cada ataque pega.
const PEGA := {"tajo": 0.14, "estocada": 0.12}
const CAE := 1.5                 ## segundo de la derrota en que la armadura se desarma

const ESPADA := 255              ## su número de pieza; al caer él, se queda clavada en el suelo

var izquierda := false           ## el tajo empieza desde el otro lado (revés)
var _trozos: Array[Dictionary] = []
var _piel: ShaderMaterial


func _ready() -> void:
	super()
	_piel = modelo.material.duplicate() # las grietas de cada uno alumbran por su cuenta
	malla.material_override = _piel


func duracion(nombre: String) -> float:
	return DURA.get(nombre, 0.0)


func _rapidez() -> float:
	match movimiento:
		"tajo", "estocada", "choque": return 42.0
		"herido", "correr": return 26.0
		"andar", "guardia", "derrota": return 18.0
		"reposo", "aturdido", "levanta": return 7.0
	return 11.0


func reproducir(nombre: String) -> float:
	_recoger()
	return super(nombre)


# ---------------------------------------------------------------------------------------------------------
# Posturas
# ---------------------------------------------------------------------------------------------------------

func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.5)
	p[CADERA] = Vector3(0, -0.035 + r * 0.004, 0)
	p[VIENTRE_R] = Vector3(0.01, 0.03, 0)
	p[PECHO_R] = Vector3(-0.02 - r * 0.018, 0.05, 0)
	p[CUELLO_R] = Vector3(0.02 + r * 0.01, -0.04, 0)
	p[CABEZA_R] = Vector3(0.03, -0.04, 0)
	p[MANO_D] = Vector3(-0.02, 0.05 + r * 0.008, 0.10)
	p[MANO_I] = Vector3(0.0, 0.03 + r * 0.008, 0.02)
	p[DEDOS] = Vector3(0.75, 0.25, 0)
	p[PIE_D] = Vector3(-0.03, 0, -0.10)
	p[PIE_I] = Vector3(0.03, 0, 0.08)
	p[FILO] = Vector3(-0.30, -0.60, 0.74)
	p[CANTO] = Vector3(0, 0.7, 0.8)
	p[LUZ] = Vector3(0.75 + r * 0.12, 0, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"imita": return _imita()
		"andar": return _anda(0.40, 0.62, 0.15, 0.0)
		"correr": return _anda(0.62, 0.46, 0.30, 1.0)
		"guardia": return _guardia()
		"aviso_tajo": return _aviso_tajo()
		"tajo": return _tajo()
		"aviso_estocada": return _aviso_estocada()
		"estocada": return _estocada()
		"choque": return _choque()
		"aturdido": return _aturdido()
		"levanta": return claves([[0.0, _aturdido()], [0.7, con(base(), {CADERA: Vector3(0, -0.2, 0.05), PECHO_R: Vector3(0.12, 0, 0)})], [1.1, base()]], t)
		"herido": return _herido()
		"derrota": return _derrota()
	return base()


## Quieto como un reflejo: recto, los pies juntos y el pecho subiendo y bajando.
func _imita() -> PackedVector3Array:
	var r := sin(_reloj * 2.6)
	return con(base(), {CADERA: Vector3(0, -0.02, 0), PECHO_R: Vector3(-0.05 - r * 0.045, 0, 0), VIENTRE_R: Vector3(r * 0.02, 0, 0), CUELLO_R: Vector3(0.05 + r * 0.03, 0, 0), CABEZA_R: Vector3(0.05, 0, sin(_reloj * 0.6) * 0.10),
		MANO_D: Vector3(-0.04, 0.04 + r * 0.018, 0.08), MANO_I: Vector3(0.04, 0.04 + r * 0.018, 0.04), LUZ: Vector3(0.7 + r * 0.3, 0, 0)})


func _pisada(u: float, apoyo: float, zancada: float, alto: float) -> Array:
	u = fposmod(u, 1.0)
	if u < apoyo:
		var k := u / apoyo
		return [Vector3(0, 0, lerpf(zancada, -zancada, k)), lerpf(-0.2, 0.0, minf(1.0, k * 6.0)) + maxf(0.0, k - 0.72) * 1.8]
	var j := (u - apoyo) / (1.0 - apoyo)
	return [Vector3(0, sin(j * PI) * alto, lerpf(-zancada, zancada, smoothstep(0.0, 1.0, j))), lerpf(0.5, -0.2, j)]


func _anda(zancada: float, apoyo: float, alto: float, corre: float) -> PackedVector3Array:
	var d := _pisada(fase, apoyo, zancada, alto)
	var i := _pisada(fase + 0.5, apoyo, zancada, alto)
	var s := sin(fase * TAU + PI / 2)
	var carga := sin(fase * TAU)
	var bote := cos(fase * 2.0 * TAU)
	return con(base(), {CADERA: Vector3(-carga * 0.04, lerpf(-0.10, -0.17, corre) - bote * 0.03, 0.02), CADERA_R: Vector3(0.04 + corre * 0.16, s * 0.10, carga * 0.03),
		VIENTRE_R: Vector3(0.03 + corre * 0.08, -s * 0.08, -carga * 0.02), PECHO_R: Vector3(0.03 + corre * 0.08 + bote * 0.02, -s * 0.14, -carga * 0.03), CUELLO_R: Vector3(-corre * 0.12, s * 0.06, 0), CABEZA_R: Vector3(-corre * 0.10, s * 0.06, 0),
		MANO_D: Vector3(-0.05, 0.08 + corre * 0.16, 0.10 - s * (0.12 + corre * 0.12) - corre * 0.15), MANO_I: Vector3(0.02, 0.06 + corre * 0.22, 0.04 + s * (0.20 + corre * 0.12)), DEDOS: Vector3(0.75, 0.3 + corre * 0.4, 0),
		PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0), FILO: Vector3(-0.25, lerpf(-0.56, -0.28, corre), lerpf(0.80, -0.95, corre)), CANTO: Vector3(0.3, 0.9, 0.4)})


func seguir(delta: float) -> void:
	if movimiento == "andar":
		fase = fposmod(fase + absf(velocidad) * delta / (2.0 * 0.40 / 0.62), 1.0)
	elif movimiento == "correr":
		fase = fposmod(fase + absf(velocidad) * delta / (2.0 * 0.62 / 0.46), 1.0)
	super(delta)
	if _piel:
		_piel.set_shader_parameter(&"grietas", pose[LUZ].x)
	if movimiento == "derrota":
		if t >= CAE and _trozos.is_empty():
			_desarmar()
		_caer(delta)


## La espada cruzada delante del pecho, la otra mano contra la hoja.
func _guardia() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(0, -0.16, -0.03), CADERA_R: Vector3(0.04, 0.25, 0), PECHO_R: Vector3(0.08, 0.10, 0), CUELLO_R: Vector3(0.04, -0.15, 0), CABEZA_R: Vector3(0.08, -0.15, 0),
		MANO_D: Vector3(0.10, 0.50, 0.42), MANO_I: Vector3(-0.10, 0.80, 0.36), DEDOS: Vector3(0.75, -0.2, 0), FILO: Vector3(0.72, 0.70, 0.12), CANTO: Vector3(0.1, 0.0, 1.0),
		PIE_D: Vector3(-0.08, 0, -0.26), PIE_I: Vector3(0.05, 0, 0.18), LUZ: Vector3(1.0, 0, 0)})


func _armada() -> PackedVector3Array:
	if izquierda: # revés: la espada recogida junto al costado izquierdo
		return con(base(), {CADERA: Vector3(0.04, -0.18, -0.06), CADERA_R: Vector3(0.04, 0.30, 0), VIENTRE_R: Vector3(0.04, 0.20, 0), PECHO_R: Vector3(0.06, 0.42, 0), CUELLO_R: Vector3(0, -0.40, 0), CABEZA_R: Vector3(0.05, -0.45, 0.06),
			MANO_D: Vector3(0.62, 0.62, 0.40), MANO_I: Vector3(0.10, 0.35, -0.10), FILO: Vector3(0.75, 0.25, -0.62), CANTO: Vector3(0.6, 0, 0.8), PIE_D: Vector3(-0.04, 0, 0.24), PIE_I: Vector3(0.06, 0, -0.26), LUZ: Vector3(1.1, 0, 0)})
	return con(base(), {CADERA: Vector3(-0.04, -0.14, -0.08), CADERA_R: Vector3(0, -0.30, 0), VIENTRE_R: Vector3(0, -0.18, 0), PECHO_R: Vector3(-0.08, -0.38, 0.06), CUELLO_R: Vector3(0, 0.38, 0), CABEZA_R: Vector3(0.05, 0.42, -0.05),
		MANO_D: Vector3(-0.10, 1.05, -0.16), MANO_I: Vector3(-0.02, 0.55, 0.45), DEDOS: Vector3(0.75, -0.15, 0), FILO: Vector3(-0.30, 0.80, -0.62), CANTO: Vector3(0.3, 0.6, 0.7), PIE_D: Vector3(-0.08, 0, -0.32), PIE_I: Vector3(0.05, 0, 0.22), LUZ: Vector3(1.1, 0, 0)})


func _aviso_tajo() -> PackedVector3Array:
	var p := _armada()
	p[MANO_D].y += sin(t * 46.0) * 0.012 * smoothstep(0.35, 0.6, t)
	return p


func _tajo() -> PackedVector3Array:
	var cruza := con(base(), {CADERA: Vector3(0.02, -0.26, 0.20), CADERA_R: Vector3(0.12, 0.22, 0), VIENTRE_R: Vector3(0.10, 0.16, 0), PECHO_R: Vector3(0.14, 0.30, -0.05), CUELLO_R: Vector3(-0.1, -0.25, 0), CABEZA_R: Vector3(-0.1, -0.3, 0),
		MANO_D: Vector3(0.28, 0.42, 0.62), MANO_I: Vector3(0.12, 0.25, -0.30), FILO: Vector3(0.12, -0.10, 1.0), CANTO: Vector3(1, 0.45, 0), PIE_D: Vector3(-0.06, 0, -0.38), PIE_I: Vector3(0.05, 0, 0.44), PUNTAS: Vector3(0.45, 0, 0), LUZ: Vector3(1.3, 0, 0)})
	var pasa := con(cruza, {PECHO_R: Vector3(0.18, 0.50, -0.08), MANO_D: Vector3(0.66, 0.16, 0.34), FILO: Vector3(0.95, -0.35, 0.05), CANTO: Vector3(0.2, 0.3, -1)})
	if izquierda:
		cruza = con(cruza, {CADERA_R: Vector3(0.10, -0.12, 0), VIENTRE_R: Vector3(0.08, -0.08, 0), PECHO_R: Vector3(0.08, -0.12, 0), CUELLO_R: Vector3(0, 0.12, 0), CABEZA_R: Vector3(-0.05, 0.12, 0), MANO_D: Vector3(-0.05, 0.55, 0.60), FILO: Vector3(-0.05, 0.0, 1.0), CANTO: Vector3(-1, 0.3, 0),
			PIE_D: Vector3(-0.05, 0, 0.44), PIE_I: Vector3(0.06, 0, -0.36), PUNTAS: Vector3(0, 0.45, 0)})
		pasa = con(cruza, {PECHO_R: Vector3(0.02, -0.40, 0.05), CABEZA_R: Vector3(-0.02, 0.30, 0), MANO_D: Vector3(-0.50, 0.72, 0.16), FILO: Vector3(-1.0, 0.25, -0.10), CANTO: Vector3(0, 0.3, -1)})
	return claves([[0.0, _armada()], [0.14, cruza, 1], [0.24, pasa, -1], [0.42, pasa], [0.7, base()]], t)


## Recoge la espada a la altura del hombro, apuntando, y tiembla.
func _aviso_estocada() -> PackedVector3Array:
	var k := smoothstep(0.35, 0.8, t)
	var s := sin(t * 62.0) * 0.014 * k
	return con(base(), {CADERA: Vector3(-0.02 + s * 0.4, -0.24, -0.22), CADERA_R: Vector3(0.08, -0.45, 0), VIENTRE_R: Vector3(0.05, -0.20, 0), PECHO_R: Vector3(0.05, -0.35 + s, 0), CUELLO_R: Vector3(-0.02, 0.45, 0), CABEZA_R: Vector3(0.05, 0.50, 0.05 + s),
		MANO_D: Vector3(0.02, 0.62 + s, -0.38), MANO_I: Vector3(-0.10, 0.70 - s, 0.52), DEDOS: Vector3(0.75, -0.3, 0), FILO: Vector3(0.02, 0.02, 1.0), CANTO: Vector3(0, 1, 0),
		PIE_D: Vector3(-0.06, 0, -0.46), PIE_I: Vector3(0.04, 0, 0.26), PUNTAS: Vector3(0.15, 0, 0), LUZ: Vector3(0.6 + 1.1 * k + s * 12.0, 0, 0)})


func _clava() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(0, -0.34, 0.34), CADERA_R: Vector3(0.20, 0.35, 0), VIENTRE_R: Vector3(0.12, 0.18, 0), PECHO_R: Vector3(0.12, 0.35, 0), CUELLO_R: Vector3(-0.18, -0.40, 0), CABEZA_R: Vector3(-0.15, -0.42, 0),
		MANO_D: Vector3(0.24, 0.62, 0.72), MANO_I: Vector3(0.14, 0.35, -0.42), FILO: Vector3(0.0, -0.04, 1.0), CANTO: Vector3(0, 1, 0), PIE_D: Vector3(-0.04, 0, -0.42), PIE_I: Vector3(0.03, 0, 0.62), PUNTAS: Vector3(0.75, 0, 0), LUZ: Vector3(1.8, 0, 0)})


func _estocada() -> PackedVector3Array:
	return claves([[0.0, _aviso_estocada()], [0.12, _clava(), 1], [0.45, _clava()], [0.8, base()]], t)


## El suelo cede bajo sus pies: se hunde de golpe y pierde el equilibrio.
func _choque() -> PackedVector3Array:
	var a := con(base(), {CADERA: Vector3(0.05, -0.30, -0.05), CADERA_R: Vector3(-0.10, 0.1, 0.10), VIENTRE_R: Vector3(-0.12, 0, 0.08), PECHO_R: Vector3(-0.15, 0.1, 0.10), CUELLO_R: Vector3(-0.15, 0, 0), CABEZA_R: Vector3(-0.25, 0.1, 0.15),
		MANO_D: Vector3(-0.42, 0.75, 0.10), MANO_I: Vector3(0.42, 0.80, 0.15), DEDOS: Vector3(0.75, -0.5, 0), FILO: Vector3(-0.8, 0.6, 0.2), CANTO: Vector3(0, 0.3, 1), PIE_D: Vector3(-0.05, 0, -0.25), PIE_I: Vector3(0.08, 0, 0.25), LUZ: Vector3(2.0, 0, 0)})
	return claves([[0.0, a], [0.22, a], [0.6, _aturdido()]], t)


## Una rodilla en tierra, sostenido por la espada clavada; la luz le falla.
func _aturdido() -> PackedVector3Array:
	var v := _reloj * 2.6
	var falla := 0.35 + 0.25 * signf(sin(_reloj * 17.0) + sin(_reloj * 11.3))
	return con(base(), {CADERA: Vector3(0.0, -0.50, -0.05), CADERA_R: Vector3(0.18, 0.05, 0), VIENTRE_R: Vector3(0.18, 0, 0), PECHO_R: Vector3(0.24 + sin(v) * 0.035, 0, sin(v * 0.7) * 0.03), CUELLO_R: Vector3(0.22 + sin(v) * 0.03, 0, 0), CABEZA_R: Vector3(0.28, sin(v * 0.5) * 0.08, 0.10),
		MANO_D: Vector3(0.12, 0.74, 0.50), MANO_I: Vector3(-0.04, 0.16, 0.30), FILO: Vector3(0.0, -1.0, 0.10), CANTO: Vector3(1, 0, 0), PIE_D: Vector3(0.0, 0.02, -0.52), PIE_I: Vector3(0.05, 0, 0.34), PUNTAS: Vector3(1.05, 0, 0), LUZ: Vector3(falla, 0, 0)})


func _herido() -> PackedVector3Array:
	var a := con(base(), {CADERA: Vector3(-0.04, -0.14, -0.16), CADERA_R: Vector3(-0.08, 0.15, 0), VIENTRE_R: Vector3(-0.10, 0.10, 0.05), PECHO_R: Vector3(-0.12, 0.28, 0.08), CUELLO_R: Vector3(-0.08, 0.15, 0), CABEZA_R: Vector3(-0.15, 0.25, 0.20),
		MANO_D: Vector3(-0.22, 0.40, 0.05), MANO_I: Vector3(0.10, 0.50, 0.30), DEDOS: Vector3(0.75, -0.3, 0), FILO: Vector3(-0.7, -0.2, 0.7), PIE_D: Vector3(-0.06, 0, -0.36), PIE_I: Vector3(0.04, 0, 0.06), LUZ: Vector3(2.0, 0, 0)})
	return claves([[0.0, a], [0.14, a], [0.5, base()]], t)


## Se arrodilla, levanta la cara hacia quien lo venció, se apaga y la armadura cae vacía.
func _derrota() -> PackedVector3Array:
	var mira := con(_aturdido(), {CUELLO_R: Vector3(-0.15, 0, 0), CABEZA_R: Vector3(-0.22, 0, 0.12), PECHO_R: Vector3(0.05, 0, 0), LUZ: Vector3(1.2, 0, 0)})
	var apagado := con(_aturdido(), {CABEZA_R: Vector3(0.35, 0, 0.12), LUZ: Vector3(0.0, 0, 0)})
	return claves([[0.0, _herido()], [0.5, _aturdido()], [0.9, mira], [1.15, mira], [CAE, apagado], [3.6, apagado]], t)


# ---------------------------------------------------------------------------------------------------------
# La espada, los faldares y la caída a pedazos
# ---------------------------------------------------------------------------------------------------------

func _montar_colgantes() -> void:
	for l: String in ["faldar_f", "faldar_e"]:
		_colgante(l, 0.30, 0.05, 6.0, 0.9)


func _colgar(delta: float) -> void:
	super(delta)
	for s in 2: # los faldares de los lados se apartan cuando sube el muslo
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		var i: int = _id["muslo" + l]
		var d := _g[0].basis.inverse() * (_g[_id["pierna" + l]].origin - _g[i].origin).normalized()
		_poner("faldar" + l, Basis.from_euler(Vector3(-clampf(atan2(d.z, -d.y), -0.7, 1.3) * 0.6, 0, clampf(d.x * lado, 0.0, 0.7) * lado * 0.6 + lado * 0.03)))
	for l: String in ["faldar_f", "faldar_e"]: # el de delante no atraviesa los muslos
		var hacia := 1.0 if l == "faldar_f" else -1.0
		var tope := 0.0
		for m: String in ["_d", "_i"]:
			var d := _g[0].basis.inverse() * (_g[_id["pierna" + m]].origin - _g[_id["muslo" + m]].origin).normalized()
			tope = maxf(tope, atan2(d.z * hacia, -d.y))
		var g := _g[_id[l]]
		var a := _g[0].basis.inverse() * (g.basis * Vector3.DOWN)
		var falta := clampf(tope, 0.0, 1.3) * 0.75 - atan2(a.z * hacia, -a.y)
		if falta > 0.0:
			g.basis = _g[0].basis * Basis(Vector3.RIGHT, -falta * hacia) * _g[0].basis.inverse() * g.basis
			_g[_id[l]] = g
	var raiz := _girar(pose[RAIZ_R])
	var z := pose[FILO].normalized()
	var x := pose[CANTO].cross(z)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT.slide(z).normalized()
	var quiere := raiz * Basis(x, z.cross(x), z)
	# la muñeca acompaña hasta donde puede; el puño hace el resto
	var mano: int = _id["mano_d"]
	var g := _g[mano]
	var q := Quaternion(g.basis.orthonormalized())
	var gira := Quaternion((q * Vector3.BACK).normalized(), (quiere * Vector3.BACK).normalized())
	var ang := gira.get_angle()
	g.basis = Basis(Quaternion.IDENTITY.slerp(gira, minf(0.7, 0.9 / maxf(ang, 0.01))) * q)
	_g[mano] = g
	for h: String in ["dedos_d", "puntas_d"]:
		_poner(h, Basis(Vector3(0, 0, 1), pose[DEDOS].x * (1.0 if h == "dedos_d" else 0.9)))
	_poner("pulgar_d", Basis(Vector3(0, 0, 1), -pose[DEDOS].x * 0.6))
	_g[_id["espada"]] = Transform3D(quiere, _g[mano] * _resto(_id["espada"]))


## La armadura está hecha de piezas sueltas: al caer, cada una sigue su camino.
func _desarmar() -> void:
	var a := modelo.malla.surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var r: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var h: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var m: Array[Transform3D] = []
	for i in _g.size():
		m.append(_g[i] * Transform3D(Basis.IDENTITY, -_j[i]))
	var partes := {}
	var nuevo := PackedInt32Array()
	nuevo.resize(p.size())
	for i in p.size():
		var k := roundi(c[i].g * 255.0)
		if not partes.has(k):
			partes[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedFloat32Array(), PackedInt32Array()]
		var q: Array = partes[k]
		var v := Vector3.ZERO
		var u := Vector3.ZERO
		for j in 4:
			if w[i * 4 + j] > 0.001:
				v += m[h[i * 4 + j]] * p[i] * w[i * 4 + j]
				u += m[h[i * 4 + j]].basis * n[i] * w[i * 4 + j]
		nuevo[i] = q[0].size()
		q[0].append(v)
		q[1].append(u.normalized())
		q[2].append(c[i])
		for j in 3:
			q[3].append(r[i * 3 + j])
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in tri.size():
		partes[roundi(c[tri[i]].g * 255.0)][4].append(nuevo[tri[i]])
	var azar := RandomNumberGenerator.new()
	azar.seed = 7
	for k: int in partes:
		var q: Array = partes[k]
		var centro := Vector3.ZERO
		for v: Vector3 in q[0]:
			centro += v / q[0].size()
		var caja := AABB()
		for i in q[0].size():
			q[0][i] -= centro
			caja = caja.expand(q[0][i])
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = q[0]
		b[Mesh.ARRAY_NORMAL] = q[1]
		b[Mesh.ARRAY_COLOR] = q[2]
		b[Mesh.ARRAY_CUSTOM0] = q[3]
		b[Mesh.ARRAY_INDEX] = q[4]
		var nueva := ArrayMesh.new()
		nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var pieza := MeshInstance3D.new()
		pieza.mesh = nueva
		pieza.material_override = _piel
		add_child(pieza)
		pieza.position = centro
		var fuera := Vector3(centro.x, 0, centro.z).normalized() * azar.randf_range(0.2, 1.1)
		_trozos.append({"nodo": pieza, "v": fuera + Vector3(0, azar.randf_range(-0.2, 0.7), 0), "eje": Vector3(azar.randf_range(-1, 1), azar.randf_range(-0.4, 0.4), azar.randf_range(-1, 1)).normalized(),
			"w": azar.randf_range(1.5, 5.0), "espera": INF if k == ESPADA else centro.y * 0.05 + azar.randf_range(0.0, 0.12), "caja": caja, "botes": 0})
	malla.visible = false


func _caer(delta: float) -> void:
	for q in _trozos:
		q.espera -= delta
		if q.espera > 0.0 or q.botes > 3:
			continue
		var n: MeshInstance3D = q.nodo
		q.v.y -= 11.0 * delta
		n.position += q.v * delta
		n.basis = Basis(q.eje, q.w * delta) * n.basis
		var abajo := 1e9 # la esquina más baja de la pieza
		for i in 8:
			abajo = minf(abajo, (n.basis * q.caja.get_endpoint(i)).y)
		var suelo := -abajo * 0.72 # las cajas exageran un poco el tamaño
		if n.position.y < suelo:
			n.position.y = suelo
			if q.v.y < 0.0:
				q.botes += 1
				q.v = Vector3(q.v.x * 0.5, -q.v.y * 0.28, q.v.z * 0.5)
				q.w *= 0.45


func _recoger() -> void:
	for q in _trozos:
		q.nodo.queue_free()
	_trozos.clear()
	if malla:
		malla.visible = true
