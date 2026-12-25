class_name CuerpoEscucha
extends CuerpoJefe
## El cuerpo de El Que Escucha: encorvado, sin ojos, siempre con las orejas en marcha. Camina a dos patas y carga a cuatro.
## Movimientos: dormido, reposo, escuchar, andar, aviso_zarpazo, zarpazo, aviso_golpe, golpe, aviso_carga, carga, rugido, aviso_salto, salto, choque, aturdido, herido, derrota.

const DURA := {"aviso_zarpazo": 0.75, "zarpazo": 0.75, "aviso_golpe": 0.95, "golpe": 1.0, "aviso_carga": 1.0, "rugido": 1.7, "aviso_salto": 0.8, "salto": 0.9, "herido": 0.5, "choque": 0.6, "derrota": 2.6}
## Segundo exacto en que cada ataque pega.
const PEGA := {"zarpazo": 0.16, "golpe": 0.17}

var oye := 0.0                   ## hacia dónde suena algo, en radianes; 0 es justo delante
var izquierda := false           ## el zarpazo se da con la otra mano
var _d := Vector2.ZERO           ## hacia dónde miran ahora las orejas
var _tic := 0.0


func duracion(nombre: String) -> float:
	return DURA.get(nombre, 0.0)


func _rapidez() -> float:
	match movimiento:
		"zarpazo", "golpe", "carga", "choque", "salto": return 40.0
		"herido": return 30.0
		"andar", "derrota": return 18.0
		"dormido": return 3.0
		"reposo", "escuchar", "aturdido": return 7.0
	return 11.0


func _montar_colgantes() -> void:
	for n: String in _id:
		if n.begins_with("campana"):
			_colgante(n, 0.16, 0.02, 2.2, 1.15)
	_colgante("cadena", 0.24, 0.0, 1.5, 2.2)
	for l: String in ["f", "e"]: # al cargar a cuatro patas la de atrás cuelga mucho más
		_colgante("tela_%s1" % l, 0.42, 0.015, 6.0, 1.1 if l == "f" else 1.5)
		_colgante("tela_%s2" % l, 0.42, 0.01, 5.0, 0.7)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.7)
	p[CADERA] = Vector3(sin(_reloj * 0.6) * 0.03, -0.05 + r * 0.012, 0)
	p[VIENTRE_R] = Vector3(0.02 + r * 0.015, 0, 0)
	p[PECHO_R] = Vector3(0.03 - r * 0.035, 0, sin(_reloj * 0.6) * 0.015)
	p[CUELLO_R] = Vector3(-0.07 + r * 0.03, sin(_reloj * 0.43) * 0.12, 0)
	p[CABEZA_R] = Vector3(0.02, sin(_reloj * 0.43 + 0.4) * 0.16, sin(_reloj * 0.31) * 0.07)
	p[OREJA_D] = Vector3(0.06, 0, 0.04)
	p[OREJA_I] = Vector3(0.06, 0, -0.04)
	p[BOCA] = Vector3(-0.14 + r * 0.05, 0, 0)
	p[MANO_D] = Vector3(-0.04, 0.02 + r * 0.02, 0.04)
	p[MANO_I] = Vector3(0.04, 0.02 + r * 0.02, 0.04)
	p[DEDOS] = Vector3(r * 0.06, -r * 0.05, 0)
	return p


## Simétrico: lo que hace el lado derecho pasa al izquierdo y al revés.
func espejo(p: PackedVector3Array) -> PackedVector3Array:
	var q := p.duplicate()
	for i: int in [RAIZ, CADERA]:
		q[i] = p[i] * Vector3(-1, 1, 1)
	for i: int in [RAIZ_R, CADERA_R, VIENTRE_R, PECHO_R, CUELLO_R, CABEZA_R]:
		q[i] = p[i] * Vector3(1, -1, -1)
	for i: int in [MANO_D, PIE_D, CODO_D, OREJA_D]:
		var m := Vector3(1, -1, -1) if i == OREJA_D else Vector3(-1, 1, 1)
		q[i] = p[i + 1] * m
		q[i + 1] = p[i] * m
	q[MANO_D_R] = p[MANO_I_R] * Vector3(1, -1, -1)
	q[MANO_I_R] = p[MANO_D_R] * Vector3(1, -1, -1)
	for i: int in [APOYA, DEDOS, PUNTAS]:
		q[i] = Vector3(p[i].y, p[i].x, p[i].z)
	return q


func _extras() -> void:
	_poner("mandibula", Basis.from_euler(Vector3(pose[BOCA].x, 0, 0)))
	_poner("oreja_d", _girar(pose[OREJA_D]))
	_poner("oreja_i", _girar(pose[OREJA_I]))


# ---------------------------------------------------------------------------------------------------------
# Posturas
# ---------------------------------------------------------------------------------------------------------

func _postura() -> PackedVector3Array:
	var p: PackedVector3Array
	match movimiento:
		"dormido": p = _dormido()
		"escuchar": p = _escuchar()
		"andar": p = _andar()
		"aviso_zarpazo": p = _aviso_zarpazo()
		"zarpazo": p = _zarpazo()
		"aviso_golpe": p = _aviso_golpe()
		"golpe": p = _golpe()
		"aviso_carga": p = _aviso_carga()
		"carga": p = _carga()
		"aviso_salto": p = _aviso_salto()
		"salto": p = _salto()
		"rugido": p = _rugido()
		"choque": p = _choque()
		"aturdido": p = _aturdido()
		"herido": p = _herido()
		"derrota": p = _derrota()
		_: p = base()
	if izquierda and movimiento in ["aviso_zarpazo", "zarpazo"]:
		p = espejo(p)
	_orejas(p)
	return p


## Las orejas nunca paran: cada una busca por su lado y da pequeños tirones.
func _orejas(p: PackedVector3Array) -> void:
	if movimiento in ["dormido", "derrota", "aviso_carga", "carga", "aviso_salto", "salto", "herido", "aturdido"]:
		return
	var n := floorf(_reloj * 1.3)
	var a := sin(n * 12.9898) * 43758.5
	var b := sin(n * 78.233) * 12543.2
	a -= floorf(a)
	b -= floorf(b)
	var atento := 1.0 if movimiento == "escuchar" else 0.55
	p[OREJA_D] += Vector3((a - 0.5) * 0.35, (b - 0.5) * 0.7 * atento, 0)
	p[OREJA_I] += Vector3((b - 0.5) * 0.35, (0.5 - a) * 0.7 * atento, 0)


## Sentado sobre los talones, con las manos en el suelo y la cabeza colgando. Respira hondo.
func _dormido() -> PackedVector3Array:
	var r := sin(_reloj * 1.75)
	return con(base(), {CADERA: Vector3(0, -0.80 + r * 0.012, -0.12), CADERA_R: Vector3(0.30, 0, 0), VIENTRE_R: Vector3(0.34 - r * 0.03, 0, 0), PECHO_R: Vector3(0.34 - r * 0.05, 0, 0), CUELLO_R: Vector3(0.10 + r * 0.03, 0.05, 0),
		CABEZA_R: Vector3(0.20 + r * 0.02, 0.08, 0.10), BOCA: Vector3(-0.10 + r * 0.04, 0, 0), OREJA_D: Vector3(-0.45, 0.2, 0.45), OREJA_I: Vector3(-0.45, -0.2, -0.45), APOYA: Vector3(1, 1, 0),
		MANO_D: Vector3(0.10, 0.30, 0.55), MANO_I: Vector3(-0.10, 0.30, 0.62), MANO_D_R: Vector3(-1.1, 0, 0), MANO_I_R: Vector3(-1.1, 0, 0), DEDOS: Vector3(0.2, 0.2, 0),
		PIE_D: Vector3(-0.08, 0.06, -0.62), PIE_I: Vector3(0.08, 0.06, -0.55), PUNTAS: Vector3(1.3, 1.3, 0)})


## Se queda clavado y gira la cabeza hacia el ruido, ladeándola.
func _escuchar() -> PackedVector3Array:
	var o := clampf(oye, -1.6, 1.6)
	var k := smoothstep(0.0, 0.25, t)
	var tiembla := sin(_reloj * 23.0) * 0.006
	return con(base(), {CADERA: Vector3(0, -0.13, 0.03), CADERA_R: Vector3(0.05, o * 0.12, 0), VIENTRE_R: Vector3(0.06, o * 0.15, 0), PECHO_R: Vector3(0.08, o * 0.2, 0),
		CUELLO_R: Vector3(-0.08, o * 0.3 * k, 0), CABEZA_R: Vector3(-0.05 + tiembla, o * 0.38 * k, signf(o + 0.01) * -0.42 * k), BOCA: Vector3(-0.32, 0, 0),
		OREJA_D: Vector3(-0.1, o * 0.35 + 0.35, 0.1), OREJA_I: Vector3(-0.1, o * 0.35 - 0.35, -0.1),
		MANO_D: Vector3(-0.12, 0.28, 0.16), MANO_I: Vector3(0.12, 0.14, 0.10), DEDOS: Vector3(-0.35, -0.3, 0), PIE_D: Vector3(-0.06, 0, -0.16), PIE_I: Vector3(0.06, 0, 0.16)})


func _pisada(u: float, apoyo: float, zancada: float, alto: float) -> Array:
	u = fposmod(u, 1.0)
	if u < apoyo:
		var k := u / apoyo
		return [Vector3(0, 0, lerpf(zancada, -zancada, k)), lerpf(-0.2, 0.0, minf(1.0, k * 6.0)) + maxf(0.0, k - 0.72) * 1.8]
	var j := (u - apoyo) / (1.0 - apoyo)
	return [Vector3(0, sin(j * PI) * alto, lerpf(-zancada, zancada, smoothstep(0.0, 1.0, j))), lerpf(0.5, -0.2, j)]


const ZANCADA := 0.46
const APOYO := 0.62


func _andar() -> PackedVector3Array:
	var d := _pisada(fase, APOYO, ZANCADA, 0.26)
	var i := _pisada(fase + 0.5, APOYO, ZANCADA, 0.26)
	var s := sin(fase * TAU + PI / 2)       # +1 con el pie derecho delante
	var carga := sin(fase * TAU)            # peso sobre la derecha
	var bote := cos(fase * 2.0 * TAU)
	var o := clampf(oye, -1.0, 1.0)
	return con(base(), {CADERA: Vector3(-carga * 0.10, -0.12 - bote * 0.045, 0.02), CADERA_R: Vector3(0.10, s * 0.12, carga * 0.07),
		VIENTRE_R: Vector3(0.05, -s * 0.10, -carga * 0.05), PECHO_R: Vector3(0.10 + bote * 0.03, -s * 0.20, -carga * 0.09),
		CUELLO_R: Vector3(-0.10, s * 0.10 + o * 0.3, 0), CABEZA_R: Vector3(-0.06 - bote * 0.04, s * 0.10 + o * 0.3, carga * 0.10),
		MANO_D: Vector3(-0.05, 0.05 + absf(s) * 0.05, 0.05 - s * 0.36), MANO_I: Vector3(0.05, 0.05 + absf(s) * 0.05, 0.05 + s * 0.36), DEDOS: Vector3(-s * 0.15, s * 0.15, 0),
		PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0)})


func seguir(delta: float) -> void:
	if movimiento == "andar":
		fase = fposmod(fase + absf(velocidad) * delta / (2.0 * ZANCADA / APOYO), 1.0)
	elif movimiento == "carga":
		fase = fposmod(fase + maxf(velocidad, 6.0) * delta / GALOPE, 1.0)
	super(delta)


## Echa el brazo derecho atrás y arriba, abre la mano y se queda un instante temblando.
func _armada() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(-0.10, -0.22, -0.08), CADERA_R: Vector3(0.02, -0.35, 0), VIENTRE_R: Vector3(0.06, 0, -0.04), PECHO_R: Vector3(-0.05, -0.38, 0.12),
		CUELLO_R: Vector3(0, 0.40, 0), CABEZA_R: Vector3(-0.02, 0.45, 0.15), BOCA: Vector3(0.14, 0, 0), OREJA_D: Vector3(0.2, -0.3, 0), OREJA_I: Vector3(0.2, 0.3, 0),
		MANO_D: Vector3(-0.62, 1.72, -0.55), MANO_I: Vector3(0.05, 0.45, 0.55), DEDOS: Vector3(-0.75, 0.3, 0), MANO_D_R: Vector3(-0.3, 0, 0),
		PIE_D: Vector3(-0.12, 0, -0.42), PIE_I: Vector3(0.05, 0, 0.30), PUNTAS: Vector3(0.2, 0, 0)})


func _aviso_zarpazo() -> PackedVector3Array:
	var p := _armada()
	p[MANO_D] += Vector3(0, sin(t * 48.0) * 0.02, 0) * smoothstep(0.3, 0.6, t)
	return p


func _zarpazo() -> PackedVector3Array:
	var cruza := con(base(), {CADERA: Vector3(0.05, -0.34, 0.24), CADERA_R: Vector3(0.18, 0.30, 0), VIENTRE_R: Vector3(0.12, 0.22, 0), PECHO_R: Vector3(0.18, 0.42, -0.10),
		CUELLO_R: Vector3(-0.2, -0.3, 0), CABEZA_R: Vector3(-0.2, -0.3, 0), BOCA: Vector3(0.22, 0, 0), MANO_D: Vector3(0.62, 0.55, 0.95), MANO_I: Vector3(0.35, 0.35, -0.35),
		DEDOS: Vector3(-0.3, 0.2, 0), PIE_D: Vector3(-0.08, 0, -0.34), PIE_I: Vector3(0.06, 0, 0.48), PUNTAS: Vector3(0.5, 0, 0)})
	var pasa := con(cruza, {CADERA_R: Vector3(0.2, 0.42, 0), PECHO_R: Vector3(0.25, 0.62, -0.18), MANO_D: Vector3(1.10, 0.18, 0.55), CADERA: Vector3(0.08, -0.38, 0.22)})
	return claves([[0.0, _armada()], [0.16, cruza, 1], [0.27, pasa, -1], [0.45, pasa], [0.75, base()]], t)


## Los dos brazos por encima de la cabeza, el pecho abierto.
func _en_alto() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(0, 0.02, -0.12), CADERA_R: Vector3(-0.18, 0, 0), VIENTRE_R: Vector3(-0.22, 0, 0), PECHO_R: Vector3(-0.30, 0, 0), CUELLO_R: Vector3(0.15, 0, 0), CABEZA_R: Vector3(0.12, 0, 0),
		BOCA: Vector3(0.24, 0, 0), OREJA_D: Vector3(-0.3, -0.2, 0), OREJA_I: Vector3(-0.3, 0.2, 0), MANO_D: Vector3(0.18, 2.36, -0.25), MANO_I: Vector3(-0.18, 2.36, -0.25),
		DEDOS: Vector3(0.7, 0.7, 0), PIE_D: Vector3(-0.10, 0, -0.20), PIE_I: Vector3(0.10, 0, 0.18), PUNTAS: Vector3(0.25, 0.1, 0)})


func _aviso_golpe() -> PackedVector3Array:
	var p := _en_alto()
	p[MANO_D].y += sin(t * 44.0) * 0.025 * smoothstep(0.45, 0.8, t)
	p[MANO_I].y += sin(t * 44.0 + 1.0) * 0.025 * smoothstep(0.45, 0.8, t)
	return p


func _golpe() -> PackedVector3Array:
	var abajo := con(base(), {CADERA: Vector3(0, -0.52, 0.10), CADERA_R: Vector3(0.45, 0, 0), VIENTRE_R: Vector3(0.38, 0, 0), PECHO_R: Vector3(0.40, 0, 0), CUELLO_R: Vector3(-0.45, 0, 0), CABEZA_R: Vector3(-0.4, 0, 0),
		BOCA: Vector3(0.25, 0, 0), APOYA: Vector3(1, 1, 0), MANO_D: Vector3(0.42, 0.42, 1.05), MANO_I: Vector3(-0.42, 0.42, 1.05), DEDOS: Vector3(0.9, 0.9, 0),
		PIE_D: Vector3(-0.16, 0, -0.18), PIE_I: Vector3(0.16, 0, 0.10), PUNTAS: Vector3(0.3, 0, 0)})
	return claves([[0.0, _en_alto()], [0.17, abajo, 1], [0.5, abajo], [1.0, base()]], t)


## Se agazapa del todo, con las manos en el suelo entre los pies.
func _aviso_salto() -> PackedVector3Array:
	var p := con(_a_cuatro(), {CADERA: Vector3(0, -0.72, -0.22), CADERA_R: Vector3(0.55, 0, 0), MANO_D: Vector3(-0.10, 0.34, 0.62), MANO_I: Vector3(0.10, 0.34, 0.62),
		PIE_D: Vector3(-0.14, 0, -0.18), PIE_I: Vector3(0.14, 0, -0.18), PUNTAS: Vector3(0.4, 0.4, 0)})
	p[CADERA] += Vector3(sin(t * 40.0) * 0.012, -0.06 * smoothstep(0.3, 0.6, t), 0)
	return p


## Sube encogido y cae con los brazos en alto.
func _salto() -> PackedVector3Array:
	var sube := con(_a_cuatro(), {CADERA: Vector3(0, 0.0, 0), CADERA_R: Vector3(0.35, 0, 0), APOYA: Vector3.ZERO, MANO_D: Vector3(-0.25, 0.5, -0.45), MANO_I: Vector3(0.25, 0.5, -0.45),
		PIE_D: Vector3(-0.08, 0.10, -0.55), PIE_I: Vector3(0.08, 0.18, -0.35), PUNTAS: Vector3(1.0, 1.0, 0)})
	var baja := con(_en_alto(), {PIE_D: Vector3(-0.12, 0.45, 0.10), PIE_I: Vector3(0.12, 0.35, 0.22)})
	return claves([[0.0, sube], [0.22, sube], [0.45, baja, 1], [0.9, baja]], t)


const GALOPE := 3.4


func _a_cuatro() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(0, -0.42, -0.30), CADERA_R: Vector3(0.72, 0, 0), VIENTRE_R: Vector3(0.30, 0, 0), PECHO_R: Vector3(0.16, 0, 0), CUELLO_R: Vector3(-0.55, 0, 0), CABEZA_R: Vector3(-0.50, 0, 0),
		APOYA: Vector3(1, 1, 0), MANO_D: Vector3(-0.02, 0.34, 0.80), MANO_I: Vector3(0.02, 0.34, 0.80), MANO_D_R: Vector3(-1.1, 0, 0), MANO_I_R: Vector3(-1.1, 0, 0), DEDOS: Vector3(-0.2, -0.2, 0),
		OREJA_D: Vector3(-0.9, 0.4, 0.2), OREJA_I: Vector3(-0.9, -0.4, -0.2), PIE_D: Vector3(-0.08, 0, -0.45), PIE_I: Vector3(0.08, 0, -0.10), PUNTAS: Vector3(0.6, 0.35, 0)})


## Cae a cuatro patas, pega las orejas y escarba con una mano.
func _aviso_carga() -> PackedVector3Array:
	var p := _a_cuatro()
	var k := smoothstep(0.3, 0.45, t)
	p[CADERA] += Vector3(sin(t * 40.0) * 0.012, 0, -0.14 * smoothstep(0.4, 1.0, t))
	var u := fposmod(t * 2.6, 1.0)
	p[MANO_D] += Vector3(0, sin(u * PI) * 0.16, 0.26 - u * 0.5) * k
	p[BOCA] = Vector3(0.05 + 0.1 * k, 0, 0)
	return p


func _carga() -> PackedVector3Array:
	var a := fase * TAU
	var manos := _pisada(fase, 0.42, 0.62, 0.42)
	var manos2 := _pisada(fase - 0.12, 0.42, 0.62, 0.42)
	var pies := _pisada(fase + 0.52, 0.42, 0.58, 0.34)
	var pies2 := _pisada(fase + 0.40, 0.42, 0.58, 0.34)
	return con(_a_cuatro(), {CADERA: Vector3(0, -0.30 + sin(a + 2.6) * 0.13, -0.25), CADERA_R: Vector3(0.74 + sin(a) * 0.20, 0, 0), VIENTRE_R: Vector3(0.28 + sin(a + 0.6) * 0.22, 0, 0),
		CUELLO_R: Vector3(-0.58 - sin(a) * 0.14, 0, 0), CABEZA_R: Vector3(-0.50 - sin(a + 0.5) * 0.12, 0, 0), BOCA: Vector3(0.22, 0, 0),
		MANO_D: Vector3(0.0, 0.32, 0.74) + manos[0], MANO_I: Vector3(0.0, 0.32, 0.74) + manos2[0], MANO_D_R: Vector3(manos[1] * 0.8 - 1.0, 0, 0), MANO_I_R: Vector3(manos2[1] * 0.8 - 1.0, 0, 0),
		PIE_D: Vector3(-0.04, 0, -0.10) + pies[0], PIE_I: Vector3(0.04, 0, -0.10) + pies2[0], PUNTAS: Vector3(maxf(0.25, pies[1]), maxf(0.25, pies2[1]), 0)})


func _rugido() -> PackedVector3Array:
	var coge := con(base(), {CADERA: Vector3(0, -0.24, -0.05), VIENTRE_R: Vector3(0.2, 0, 0), PECHO_R: Vector3(0.25, 0, 0), CUELLO_R: Vector3(0.2, 0, 0), CABEZA_R: Vector3(0.2, 0, 0), BOCA: Vector3(-0.35, 0, 0),
		MANO_D: Vector3(0.1, 0.35, 0.35), MANO_I: Vector3(-0.1, 0.35, 0.35), DEDOS: Vector3(0.6, 0.6, 0)})
	var s := sin(t * 37.0)
	var suelta := con(base(), {CADERA: Vector3(0, -0.12, 0.05), CADERA_R: Vector3(-0.05, 0, 0), VIENTRE_R: Vector3(-0.12, 0, 0), PECHO_R: Vector3(-0.18 + s * 0.012, 0, 0), CUELLO_R: Vector3(-0.32, s * 0.02, 0),
		CABEZA_R: Vector3(-0.22, s * 0.05, sin(t * 29.0) * 0.04), BOCA: Vector3(0.34 + s * 0.03, 0, 0), OREJA_D: Vector3(-0.35, 0.3, 0.1), OREJA_I: Vector3(-0.35, -0.3, -0.1),
		MANO_D: Vector3(-0.55, 0.50, -0.12), MANO_I: Vector3(0.55, 0.50, -0.12), DEDOS: Vector3(-0.8, -0.8, 0), PIE_D: Vector3(-0.14, 0, -0.10), PIE_I: Vector3(0.14, 0, 0.12)})
	return claves([[0.0, base()], [0.40, coge], [0.58, suelta, -1], [1.35, suelta], [1.7, base()]], t)


## Se estrella: rebota hacia atrás, erguido.
func _choque() -> PackedVector3Array:
	var a := con(base(), {CADERA: Vector3(0, -0.10, -0.30), CADERA_R: Vector3(-0.25, 0, 0), VIENTRE_R: Vector3(-0.3, 0, 0.1), PECHO_R: Vector3(-0.35, 0.1, 0.1), CUELLO_R: Vector3(-0.3, 0, 0), CABEZA_R: Vector3(-0.35, 0.2, 0.2), BOCA: Vector3(0.25, 0, 0),
		MANO_D: Vector3(-0.55, 0.9, 0.3), MANO_I: Vector3(0.6, 0.7, 0.35), DEDOS: Vector3(-0.6, -0.6, 0), PIE_D: Vector3(-0.1, 0, -0.5), PIE_I: Vector3(0.1, 0.12, 0.15)})
	return claves([[0.0, a], [0.25, a], [0.6, _aturdido()]], t)


## Una rodilla en tierra, apoyado en una mano; la cabeza le da vueltas.
func _aturdido() -> PackedVector3Array:
	var v := _reloj * 3.0
	return con(base(), {CADERA: Vector3(0.02, -0.66, -0.05), CADERA_R: Vector3(0.35, 0.1, sin(v) * 0.03), VIENTRE_R: Vector3(0.22, 0, 0), PECHO_R: Vector3(0.20 + sin(v * 0.7) * 0.05, 0, sin(v) * 0.06),
		CUELLO_R: Vector3(0.12 + sin(v) * 0.10, cos(v) * 0.22, 0), CABEZA_R: Vector3(0.10 + sin(v + 0.4) * 0.12, cos(v + 0.4) * 0.22, cos(v) * 0.18), BOCA: Vector3(0.02, 0, 0),
		OREJA_D: Vector3(-0.5, 0.2, 0.55), OREJA_I: Vector3(-0.5, -0.2, -0.55), APOYA: Vector3(1, 0, 0), MANO_D: Vector3(0.05, 0.36, 0.55), MANO_D_R: Vector3(-1.1, 0, 0),
		MANO_I: Vector3(-0.10, 0.45, 0.30), DEDOS: Vector3(-0.2, 0.3, 0), PIE_D: Vector3(0.0, 0.04, -0.72), PIE_I: Vector3(0.10, 0, 0.32), PUNTAS: Vector3(1.0, 0, 0)})


func _herido() -> PackedVector3Array:
	var a := con(base(), {CADERA: Vector3(-0.06, -0.20, -0.20), CADERA_R: Vector3(-0.12, 0.2, 0), VIENTRE_R: Vector3(-0.15, 0.15, 0.1), PECHO_R: Vector3(-0.12, 0.35, 0.15), CUELLO_R: Vector3(-0.1, 0.25, 0), CABEZA_R: Vector3(-0.25, 0.3, 0.3),
		BOCA: Vector3(0.28, 0, 0), OREJA_D: Vector3(-0.8, 0.3, 0.2), OREJA_I: Vector3(-0.8, -0.3, -0.2), MANO_D: Vector3(-0.3, 0.6, 0.25), MANO_I: Vector3(-0.15, 0.75, 0.45), DEDOS: Vector3(-0.5, 0.4, 0),
		PIE_D: Vector3(-0.08, 0, -0.38), PIE_I: Vector3(0.05, 0, 0.1)})
	return claves([[0.0, a], [0.14, a], [0.5, base()]], t)


## Cae de rodillas, busca un último sonido y se desploma de lado.
func _derrota() -> PackedVector3Array:
	var rodillas := con(base(), {CADERA: Vector3(0, -0.80, -0.10), CADERA_R: Vector3(0.05, 0, 0), VIENTRE_R: Vector3(0.05, 0, 0), PECHO_R: Vector3(0.0, 0, 0), CUELLO_R: Vector3(-0.25, 0.15, 0), CABEZA_R: Vector3(-0.3, 0.2, 0.25), BOCA: Vector3(0.12, 0, 0),
		OREJA_D: Vector3(-0.2, 0.3, 0.2), OREJA_I: Vector3(-0.2, -0.3, -0.2), MANO_D: Vector3(-0.10, 0.62, 0.05), MANO_I: Vector3(0.10, 0.62, 0.05), DEDOS: Vector3(0.2, 0.2, 0),
		PIE_D: Vector3(-0.08, 0.06, -0.70), PIE_I: Vector3(0.08, 0.06, -0.62), PUNTAS: Vector3(1.35, 1.35, 0)})
	var tendido := con(rodillas, {RAIZ: Vector3(0.75, 0.42, 0.1), RAIZ_R: Vector3(0.0, 0.25, -1.45), CADERA: Vector3(0, -0.80, -0.10), CADERA_R: Vector3(0.25, 0, 0), VIENTRE_R: Vector3(0.25, 0, 0.05), PECHO_R: Vector3(0.2, 0, -0.05), CUELLO_R: Vector3(0.1, 0.1, -0.12),
		CABEZA_R: Vector3(0.1, 0.15, -0.15), BOCA: Vector3(-0.02, 0, 0), OREJA_D: Vector3(-0.5, 0.2, 0.6), OREJA_I: Vector3(-0.4, -0.2, -0.3), MANO_D: Vector3(0.45, 0.25, 0.75), MANO_I: Vector3(-0.10, 0.6, 0.9), DEDOS: Vector3(0.35, 0.3, 0),
		PIE_D: Vector3(-0.05, 0.10, -0.55), PIE_I: Vector3(0.12, 0.30, -0.15), PUNTAS: Vector3(0.9, 0.7, 0)})
	return claves([[0.0, _herido()], [0.55, rodillas, 1], [1.45, rodillas], [2.1, tendido, 1], [2.6, tendido]], t)
