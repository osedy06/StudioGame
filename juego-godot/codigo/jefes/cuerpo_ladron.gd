class_name CuerpoLadron
extends CuerpoJefe
## El cuerpo del Ladrón: cuatro brazos que nunca se están quietos, sacos que bailan y una sonrisa bajo la capucha.
## Movimientos: reposo, andar, correr, risa, aviso_tajos, tajos, aviso_giro, giro, aviso_robo, robo, remate, clavado, herido, derrota.

const OJOS := BOCA                ## x: cuánto se abre la mandíbula · y: cuánto alumbran los ojos
const ARMAS := OREJA_D            ## x: cuánto asoman las armas (0, escondidas · 1, fuera)
const TELA := OREJA_I             ## x: cuánto se abre la falda · y: hacia atrás · z: fuerza de las ondas
const DURA := {"aviso_tajos": 0.8, "tajos": 1.25, "aviso_giro": 0.95, "giro": 1.5, "aviso_robo": 0.75, "robo": 0.9, "remate": 0.62, "clavado": 1.3, "atrapa": 0.6, "risa": 1.8, "herido": 0.5, "derrota": 3.2}
## Segundos exactos en que cada ataque pega.
const PEGA := {"tajos": [0.12, 0.36, 0.60, 0.84], "giro": [0.25, 0.55, 0.85], "robo": [0.16]}

var izquierda := false            ## el robo se hace con las manos del otro lado
var ocupadas := [false, false, false, false] ## manos que llevan algo robado: no sacan arma
var _antes := Vector3.INF
var _arrastre := Vector3.ZERO
var _piel: ShaderMaterial


func _ready() -> void:
	super()
	_piel = modelo.material.duplicate()
	_piel.set_shader_parameter(&"luz_grietas", Color(1.0, 0.80, 0.16))
	malla.material_override = _piel


func duracion(nombre: String) -> float:
	return DURA.get(nombre, 0.0)


func _rapidez() -> float:
	match movimiento:
		"tajos", "robo", "giro", "atrapa", "remate": return 34.0
		"herido": return 26.0
		"andar", "correr", "derrota": return 18.0
		"reposo": return 6.0
	return 11.0


func _montar_colgantes() -> void:
	_colgante("saco_d", 0.24, 0.03, 4.0, 0.9)
	_colgante("saco_i", 0.30, 0.05, 4.5, 0.7)
	_colgante("saco_e", 0.24, 0.03, 4.0, 0.9)
	_colgante("cuerda", 0.45, 0.01, 2.5, 1.2)
	_colgante("joya", 0.28, 0.0, 1.8, 1.4)


# ---------------------------------------------------------------------------------------------------------
# Posturas
# ---------------------------------------------------------------------------------------------------------

## Encorvado; los dedos tantean el aire y las manos de abajo se frotan de vez en cuando.
func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.6)
	var frota := smoothstep(0.55, 0.9, sin(_reloj * 0.8))
	var f := sin(_reloj * 9.0) * 0.035 * frota
	p[CADERA] = Vector3(sin(_reloj * 0.8) * 0.03, -0.06 + r * 0.008, 0)
	p[CADERA_R] = Vector3(0.04, 0, 0)
	p[VIENTRE_R] = Vector3(0.05 + r * 0.01, 0, sin(_reloj * 0.8) * 0.02)
	p[PECHO_R] = Vector3(0.06 - r * 0.025, sin(_reloj * 0.45) * 0.05, 0)
	p[CUELLO_R] = Vector3(-0.05, sin(_reloj * 0.45 + 0.6) * 0.14, 0)
	p[CABEZA_R] = Vector3(-0.04 + r * 0.015, sin(_reloj * 0.45 + 0.9) * 0.18, sin(_reloj * 0.33) * 0.13)
	p[OJOS] = Vector3(0.02, 1.0 - 0.95 * float(fmod(_reloj, 3.7) < 0.11), 0)
	p[MANO_D] = Vector3(0.0, 0.05 + r * 0.02, 0.05)
	p[MANO_I] = Vector3(0.0, 0.05 + sin(_reloj * 1.6 - 0.7) * 0.02, 0.05)
	p[MANO2_D] = Vector3(0.05, 0.06 - r * 0.015, 0.16).lerp(Vector3(0.42, 0.42 + f, 0.62), frota)
	p[MANO2_I] = Vector3(-0.05, 0.06 - r * 0.015, 0.16).lerp(Vector3(-0.42, 0.42 - f, 0.62), frota)
	p[DEDOS] = Vector3(0.12 + sin(_reloj * 2.3) * 0.18, 0.12 + sin(_reloj * 2.3 + 1.4) * 0.18, 0)
	p[DEDOS2] = Vector3(0.1 + sin(_reloj * 2.7 + 2.0) * 0.2, 0.1 + sin(_reloj * 2.7 + 3.1) * 0.2, 0)
	p[PIE_D] = Vector3(-0.02, 0, -0.06)
	p[PIE_I] = Vector3(0.02, 0, 0.06)
	p[TELA] = Vector3(0, 0, 1)
	return p


func _postura() -> PackedVector3Array:
	var p: PackedVector3Array
	match movimiento:
		"andar": p = _anda(0.36, 0.60, 0.20, 0.0)
		"correr": p = _anda(0.60, 0.44, 0.30, 1.0)
		"risa": p = _risa()
		"aviso_tajos": p = _saca(smoothstep(0.1, 0.5, t))
		"tajos": p = _tajos()
		"aviso_giro": p = _enrosca()
		"giro": p = _giro()
		"aviso_robo": p = _acecha()
		"robo": p = _robo()
		"atrapa": p = _atrapa()
		"remate": p = _remate()
		"clavado": p = _clavado()
		"herido": p = _herido()
		"derrota": p = _derrota()
		_: p = base()
	return espejo(p) if izquierda and movimiento in ["aviso_robo", "robo", "atrapa"] else p


func espejo(p: PackedVector3Array) -> PackedVector3Array:
	var q := p.duplicate()
	for i: int in [RAIZ, CADERA]:
		q[i] = p[i] * Vector3(-1, 1, 1)
	for i: int in [RAIZ_R, CADERA_R, VIENTRE_R, PECHO_R, CUELLO_R, CABEZA_R]:
		q[i] = p[i] * Vector3(1, -1, -1)
	for i: int in [MANO_D, PIE_D, CODO_D, MANO2_D]:
		q[i] = p[i + 1] * Vector3(-1, 1, 1)
		q[i + 1] = p[i] * Vector3(-1, 1, 1)
	for i: int in [MANO_D_R, MANO2_D_R]:
		q[i] = p[i + 1] * Vector3(1, -1, -1)
		q[i + 1] = p[i] * Vector3(1, -1, -1)
	for i: int in [APOYA, DEDOS, DEDOS2, PUNTAS]:
		q[i] = Vector3(p[i].y, p[i].x, p[i].z)
	return q


func _pisada(u: float, apoyo: float, zancada: float, alto: float) -> Array:
	u = fposmod(u, 1.0)
	if u < apoyo:
		var k := u / apoyo
		return [Vector3(0, 0, lerpf(zancada, -zancada, k)), 0.25 + maxf(0.0, k - 0.6) * 1.2] # de puntillas
	var j := (u - apoyo) / (1.0 - apoyo)
	return [Vector3(0, sin(j * PI) * alto, lerpf(-zancada, zancada, smoothstep(0.0, 1.0, j))), lerpf(0.7, 0.1, j)]


## Anda de puntillas, con las manos por delante; al correr, las cuatro van hacia atrás.
func _anda(zancada: float, apoyo: float, alto: float, corre: float) -> PackedVector3Array:
	var d := _pisada(fase, apoyo, zancada, alto)
	var i := _pisada(fase + 0.5, apoyo, zancada, alto)
	var s := sin(fase * TAU + PI / 2)
	var carga := sin(fase * TAU)
	var bote := cos(fase * 2.0 * TAU)
	var ande := con(base(), {MANO_D: Vector3(0.10, 0.42 + bote * 0.03, 0.42 - s * 0.10), MANO_I: Vector3(-0.10, 0.42 + bote * 0.03, 0.42 + s * 0.10), MANO2_D: Vector3(0.12, 0.30, 0.46 + s * 0.10), MANO2_I: Vector3(-0.12, 0.30, 0.46 - s * 0.10), DEDOS: Vector3(0.45, 0.45, 0), DEDOS2: Vector3(0.5, 0.5, 0)})
	var corra := con(base(), {MANO_D: Vector3(-0.18, 0.62 + bote * 0.05, -0.55), MANO_I: Vector3(0.18, 0.62 + bote * 0.05, -0.55), MANO2_D: Vector3(-0.12, 0.34 - bote * 0.05, -0.52), MANO2_I: Vector3(0.12, 0.34 - bote * 0.05, -0.52), DEDOS: Vector3(-0.2, -0.2, 0), DEDOS2: Vector3(-0.2, -0.2, 0)})
	return con(mezcla(ande, corra, corre), {CADERA: Vector3(-carga * 0.05, lerpf(-0.12, -0.18, corre) - bote * 0.035, 0.02), CADERA_R: Vector3(0.10 + corre * 0.22, s * 0.10, carga * 0.05), VIENTRE_R: Vector3(0.10 + corre * 0.10, -s * 0.08, 0), PECHO_R: Vector3(0.12 + corre * 0.10, -s * 0.10, -carga * 0.05),
		CUELLO_R: Vector3(-0.15 - corre * 0.15, s * 0.05, 0), CABEZA_R: Vector3(-0.12 - corre * 0.12, sin(_reloj * 1.1) * 0.25 * (1.0 - corre), carga * 0.06), PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0), TELA: Vector3(0.05, 0.08 + corre * 0.22, 1.2 + corre)})


func seguir(delta: float) -> void:
	if movimiento == "andar":
		fase = fposmod(fase + absf(velocidad) * delta / (2.0 * 0.36 / 0.60), 1.0)
	elif movimiento == "correr":
		fase = fposmod(fase + absf(velocidad) * delta / (2.0 * 0.60 / 0.44), 1.0)
	super(delta)
	if _piel:
		_piel.set_shader_parameter(&"grietas", pose[OJOS].y)


func _risa() -> PackedVector3Array:
	var s := sin(t * 24.0)
	var rie := con(base(), {CADERA: Vector3(0, -0.08 + s * 0.012, -0.04), VIENTRE_R: Vector3(-0.05, 0, 0), PECHO_R: Vector3(-0.14 + s * 0.03, 0, 0), CUELLO_R: Vector3(-0.12, 0, 0), CABEZA_R: Vector3(-0.22 + s * 0.05, sin(t * 3.0) * 0.12, sin(t * 4.0) * 0.12), OJOS: Vector3(0.22 + s * 0.12, 1.4, 0),
		MANO_D: Vector3(-0.16, 0.62 + s * 0.02, 0.32), MANO_I: Vector3(0.16, 0.62 - s * 0.02, 0.32), MANO2_D: Vector3(0.44, 0.40 + s * 0.02, 0.50), MANO2_I: Vector3(-0.44, 0.40 + s * 0.02, 0.50), DEDOS: Vector3(-0.35, -0.35, 0), DEDOS2: Vector3(0.4, 0.4, 0)})
	return claves([[0.0, base()], [0.25, rie], [1.5, rie], [1.8, base()]], t)


## Mete las cuatro manos bajo la ropa y saca un arma en cada una.
func _saca(k: float) -> PackedVector3Array:
	var busca := con(base(), {CADERA: Vector3(0, -0.16, -0.04), VIENTRE_R: Vector3(0.15, 0, 0), PECHO_R: Vector3(0.22, 0, 0), CABEZA_R: Vector3(-0.20, 0, 0), MANO_D: Vector3(0.52, 0.45, 0.40), MANO_I: Vector3(-0.52, 0.45, 0.40), MANO2_D: Vector3(0.30, 0.35, 0.42), MANO2_I: Vector3(-0.30, 0.35, 0.42), DEDOS: Vector3(0.8, 0.8, 0), DEDOS2: Vector3(0.8, 0.8, 0)})
	return mezcla(busca, _armado(), k)


func _armado() -> PackedVector3Array:
	var s := sin(t * 40.0) * 0.010
	return con(base(), {CADERA: Vector3(0, -0.18, -0.06), CADERA_R: Vector3(0.05, 0, 0), VIENTRE_R: Vector3(0.05, 0, 0), PECHO_R: Vector3(-0.05, 0, 0), CUELLO_R: Vector3(-0.05, 0, 0), CABEZA_R: Vector3(-0.10, 0, 0.10), OJOS: Vector3(0.12, 1.5, 0), ARMAS: Vector3(1, 0, 0),
		MANO_D: Vector3(-0.12, 1.05 + s, 0.10), MANO_I: Vector3(0.12, 1.05 - s, 0.10), MANO2_D: Vector3(-0.24, 0.45 - s, 0.34), MANO2_I: Vector3(0.24, 0.45 + s, 0.34), MANO_D_R: Vector3(-0.9, 0, 0), MANO_I_R: Vector3(-0.9, 0, 0), MANO2_D_R: Vector3(-0.3, 0, 0), MANO2_I_R: Vector3(-0.3, 0, 0),
		DEDOS: Vector3(0.85, 0.85, 0), DEDOS2: Vector3(0.85, 0.85, 0), PIE_D: Vector3(-0.08, 0, -0.22), PIE_I: Vector3(0.08, 0, 0.16), PUNTAS: Vector3(0.3, 0, 0), TELA: Vector3(0.06, 0, 1.4)})


## Cuatro golpes seguidos, uno con cada brazo.
func _tajos() -> PackedVector3Array:
	var lista := [[0.0, _armado()]]
	for n in 4:
		var lado := -1.0 if n % 2 == 0 else 1.0
		var arriba := n < 2
		var mano := (MANO_D if arriba else MANO2_D) + n % 2
		var q := con(_armado(), {CADERA: Vector3(0, -0.24, 0.10 + n * 0.03), CADERA_R: Vector3(0.14, -lado * 0.18, 0), VIENTRE_R: Vector3(0.10, -lado * 0.14, 0), PECHO_R: Vector3(0.16, -lado * 0.34, lado * 0.06), CUELLO_R: Vector3(-0.1, lado * 0.25, 0), CABEZA_R: Vector3(-0.15, lado * 0.3, 0),
			mano: Vector3(-lado * (0.42 if arriba else 0.50), 0.42 if arriba else 0.50, 0.74), mano + 2: Vector3(0.35 if arriba else 0.1, -lado * 0.5, 0), PIE_D: Vector3(-0.06, 0, -0.30 if n % 2 else 0.30), PIE_I: Vector3(0.06, 0, 0.30 if n % 2 else -0.30), PUNTAS: Vector3(0.4, 0, 0) if n % 2 else Vector3(0, 0.4, 0)})
		lista.append([PEGA.tajos[n], q, 1])
	lista.append([1.0, lista[-1][1]])
	lista.append([1.25, base()])
	return claves(lista, t)


## Se retuerce como un muelle, con las cuatro armas recogidas a un lado.
func _enrosca() -> PackedVector3Array:
	var k := smoothstep(0.0, 0.7, t)
	return con(_armado(), {CADERA: Vector3(sin(t * 50.0) * 0.008 * k, -0.26, 0), CADERA_R: Vector3(0.10, 0.5 * k, 0), VIENTRE_R: Vector3(0.10, 0.3 * k, 0), PECHO_R: Vector3(0.10, 0.5 * k, 0), CUELLO_R: Vector3(0, -0.5 * k, 0), CABEZA_R: Vector3(-0.05, -0.55 * k, 0), ARMAS: Vector3(smoothstep(0.1, 0.4, t), 0, 0),
		MANO_D: Vector3(0.62, 0.62, 0.42), MANO_I: Vector3(0.02, 0.62, -0.10), MANO2_D: Vector3(0.52, 0.34, 0.46), MANO2_I: Vector3(0.06, 0.30, -0.10), MANO_D_R: Vector3(0, 1.0, 0), MANO_I_R: Vector3(0, 0.6, 0), MANO2_D_R: Vector3(0, 1.0, 0), MANO2_I_R: Vector3(0, 0.6, 0)})


## Una peonza de filos: tres vueltas enteras.
func _giro() -> PackedVector3Array:
	var u := clampf(t / 1.1, 0, 1)
	var gira := -u * TAU * 3.0
	var aspas := con(_armado(), {CADERA: Vector3(0, -0.12, 0), CADERA_R: Vector3(0.05, 0, 0), PECHO_R: Vector3(0.0, 0, 0), MANO_D: Vector3(-0.30, 0.72, 0.22), MANO_I: Vector3(0.30, 0.72, 0.22), MANO2_D: Vector3(-0.42, 0.52, 0.14), MANO2_I: Vector3(0.42, 0.52, 0.14),
		MANO_D_R: Vector3(0, -1.3, 0), MANO_I_R: Vector3(0, 1.3, 0), MANO2_D_R: Vector3(0, -1.3, 0), MANO2_I_R: Vector3(0, 1.3, 0), PIE_D: Vector3(0.10, 0, 0.05), PIE_I: Vector3(-0.10, 0, -0.05), PUNTAS: Vector3(0.6, 0.6, 0), TELA: Vector3(0.45, 0, 1.6)})
	var p := claves([[0.0, _enrosca()], [0.12, aspas, 1], [1.1, aspas], [1.5, base()]], t)
	p[RAIZ_R] = Vector3(0, gira if t < 1.1 else 0.0, 0)
	if t >= 1.1 and pose[RAIZ_R].y < -0.1: # tres vueltas son el mismo sitio: sin desenroscarse
		pose[RAIZ_R].y += TAU * 3.0
	return p


## Una voltereta en el aire, con las cuatro armas abiertas, y baja con todas a la vez.
func _remate() -> PackedVector3Array:
	var bola := con(_armado(), {CADERA_R: Vector3(0.35, 0, 0), VIENTRE_R: Vector3(0.25, 0, 0), PECHO_R: Vector3(0.2, 0, 0), PIE_D: Vector3(-0.06, 0.45, 0.10), PIE_I: Vector3(0.06, 0.40, 0.18), TELA: Vector3(0.35, 0.1, 1.6)})
	var alto := con(_armado(), {VIENTRE_R: Vector3(-0.18, 0, 0), PECHO_R: Vector3(-0.22, 0, 0), MANO_D: Vector3(0.05, 1.45, -0.05), MANO_I: Vector3(-0.05, 1.45, -0.05), MANO2_D: Vector3(-0.15, 1.05, 0.20), MANO2_I: Vector3(0.15, 1.05, 0.20),
		PIE_D: Vector3(-0.08, 0.30, -0.10), PIE_I: Vector3(0.08, 0.20, 0.15), TELA: Vector3(0.45, 0.1, 1.6)})
	var p := claves([[0.0, _armado()], [0.12, bola, 1], [0.34, bola], [0.46, alto, 1], [0.62, alto]], t)
	var gira := TAU * smoothstep(0.06, 0.42, t)
	var c := Vector3(0, 1.1, 0) # da la vuelta por la cintura, no por los pies
	p[RAIZ_R] = Vector3(gira, 0, 0)
	p[RAIZ] = c - Basis(Vector3.RIGHT, gira) * c
	return p


## Con las cuatro armas hincadas en el suelo, tirando de ellas.
func _clavado() -> PackedVector3Array:
	if pose[RAIZ_R].x > PI: # la voltereta entera es el mismo sitio: sin deshacerla
		pose[RAIZ_R].x -= TAU
	var s := sin(t * 26.0) * 0.03 * smoothstep(0.3, 0.6, t)
	return con(_armado(), {CADERA: Vector3(0, -0.46 + s, 0.05), CADERA_R: Vector3(0.45, 0, 0), VIENTRE_R: Vector3(0.35, 0, 0), PECHO_R: Vector3(0.32 - s, 0, 0), CUELLO_R: Vector3(-0.35, 0, 0), CABEZA_R: Vector3(-0.35, sin(t * 9.0) * 0.12, 0), OJOS: Vector3(0.2, 1.6, 0),
		MANO_D: Vector3(0.10, 0.10, 0.72), MANO_I: Vector3(-0.10, 0.10, 0.72), MANO2_D: Vector3(-0.10, 0.02, 0.60), MANO2_I: Vector3(0.10, 0.02, 0.60), MANO_D_R: Vector3(0.7, 0, 0), MANO_I_R: Vector3(0.7, 0, 0), MANO2_D_R: Vector3(0.7, 0, 0), MANO2_I_R: Vector3(0.7, 0, 0),
		PIE_D: Vector3(-0.14, 0, -0.25), PIE_I: Vector3(0.14, 0, 0.10), PUNTAS: Vector3(0.5, 0, 0)})


## Agachado, con dos manos estiradas hacia tu bolsillo.
func _acecha() -> PackedVector3Array:
	var s := sin(t * 30.0) * 0.012
	return con(base(), {CADERA: Vector3(0, -0.34, -0.14), CADERA_R: Vector3(0.25, 0.25, 0), VIENTRE_R: Vector3(0.18, 0.1, 0), PECHO_R: Vector3(0.18, 0.2, 0), CUELLO_R: Vector3(-0.3, -0.25, 0), CABEZA_R: Vector3(-0.25, -0.25, 0.15), OJOS: Vector3(0.06, 1.6, 0),
		MANO_D: Vector3(0.0, 0.55, -0.30), MANO_I: Vector3(0.10, 0.60, 0.30), MANO2_D: Vector3(0.0, 0.42 + s, -0.18), MANO2_I: Vector3(-0.05, 0.40, 0.35), DEDOS: Vector3(-0.45, -0.2, 0), DEDOS2: Vector3(-0.4 + s * 10.0, 0.3, 0), PIE_D: Vector3(-0.06, 0, -0.34), PIE_I: Vector3(0.06, 0, 0.26), PUNTAS: Vector3(0.6, 0, 0)})


func _robo() -> PackedVector3Array:
	var coge := con(base(), {CADERA: Vector3(0, -0.36, 0.30), CADERA_R: Vector3(0.40, -0.25, 0), VIENTRE_R: Vector3(0.20, -0.15, 0), PECHO_R: Vector3(0.16, -0.30, 0), CUELLO_R: Vector3(-0.35, 0.3, 0), CABEZA_R: Vector3(-0.30, 0.3, 0), OJOS: Vector3(0.2, 1.8, 0),
		MANO_D: Vector3(0.12, 1.22, 0.62), MANO2_D: Vector3(0.18, 1.02, 0.58), MANO_D_R: Vector3(-0.6, 0, 0), MANO2_D_R: Vector3(-0.5, 0, 0), MANO_I: Vector3(0.10, 0.55, -0.45), MANO2_I: Vector3(0.10, 0.35, -0.35), DEDOS: Vector3(-0.3, 0, 0), DEDOS2: Vector3(-0.3, 0, 0), PIE_D: Vector3(-0.04, 0, 0.50), PIE_I: Vector3(0.05, 0, -0.42), PUNTAS: Vector3(0, 0.7, 0), TELA: Vector3(0, 0.25, 1.4)})
	var guarda := con(base(), {CADERA: Vector3(0, -0.20, -0.05), PECHO_R: Vector3(0.24, 0.15, 0), CABEZA_R: Vector3(0.10, -0.2, 0.15), OJOS: Vector3(0.16, 1.5, 0), MANO_D: Vector3(0.62, 0.62, 0.40), MANO2_D: Vector3(0.40, 0.42, 0.46), MANO_I: Vector3(-0.50, 0.56, 0.40), MANO2_I: Vector3(-0.30, 0.40, 0.44), DEDOS: Vector3(0.9, 0.7, 0), DEDOS2: Vector3(0.9, 0.7, 0)})
	return claves([[0.0, _acecha()], [0.16, coge, 1], [0.30, con(coge, {DEDOS: Vector3(0.9, 0, 0), DEDOS2: Vector3(0.9, 0, 0)})], [0.55, guarda], [0.9, base()]], t)


## Coge al vuelo lo que le lanzan, con dos dedos y sin despeinarse.
func _atrapa() -> PackedVector3Array:
	var coge := con(base(), {CADERA: Vector3(0, -0.06, -0.06), CADERA_R: Vector3(-0.04, -0.2, 0), PECHO_R: Vector3(-0.08, -0.25, 0), CABEZA_R: Vector3(-0.05, 0.2, 0.28), OJOS: Vector3(0.10, 1.8, 0),
		MANO_D: Vector3(0.20, 0.95, 0.62), MANO_D_R: Vector3(-1.2, 0, 0), DEDOS: Vector3(0.7, 0.1, 0), PIE_D: Vector3(-0.05, 0, 0.15), PIE_I: Vector3(0.05, 0, -0.2)})
	return claves([[0.0, coge], [0.4, coge], [0.6, base()]], t)


func _herido() -> PackedVector3Array:
	var a := con(base(), {CADERA: Vector3(-0.05, -0.16, -0.20), CADERA_R: Vector3(-0.12, 0.2, 0), VIENTRE_R: Vector3(-0.14, 0.1, 0.06), PECHO_R: Vector3(-0.16, 0.3, 0.10), CABEZA_R: Vector3(-0.15, 0.3, 0.3), OJOS: Vector3(0.3, 0.5, 0),
		MANO_D: Vector3(-0.30, 0.60, 0.25), MANO_I: Vector3(0.20, 0.75, 0.30), MANO2_D: Vector3(-0.25, 0.40, 0.20), MANO2_I: Vector3(0.15, 0.50, 0.35), DEDOS: Vector3(-0.5, -0.5, 0), DEDOS2: Vector3(-0.5, -0.5, 0), PIE_D: Vector3(-0.05, 0, -0.35), PIE_I: Vector3(0.05, 0, 0.05), TELA: Vector3(0, -0.2, 1.6)})
	return claves([[0.0, a], [0.14, a], [0.5, base()]], t)


## Cae de rodillas abrazado a sus sacos, y se le apagan los ojos.
func _derrota() -> PackedVector3Array:
	var rodillas := con(base(), {CADERA: Vector3(0, -0.72, -0.10), CADERA_R: Vector3(0.10, 0, 0), VIENTRE_R: Vector3(0.18, 0, 0), PECHO_R: Vector3(0.20, 0, 0), CUELLO_R: Vector3(-0.20, 0, 0), CABEZA_R: Vector3(-0.28, 0, 0.10), OJOS: Vector3(0.12, 0.9, 0), MANO_D: Vector3(0.52, 0.45, 0.42), MANO_I: Vector3(-0.52, 0.45, 0.42), MANO2_D: Vector3(0.26, 0.28, 0.40), MANO2_I: Vector3(-0.26, 0.28, 0.40),
		DEDOS: Vector3(0.5, 0.5, 0), DEDOS2: Vector3(0.5, 0.5, 0), PIE_D: Vector3(-0.06, 0.05, -0.62), PIE_I: Vector3(0.06, 0.05, -0.55), PUNTAS: Vector3(1.2, 1.2, 0), TELA: Vector3(0.25, 0, 0.5)})
	var vencido := con(rodillas, {CADERA: Vector3(0, -0.80, -0.16), CADERA_R: Vector3(0.40, 0, 0), VIENTRE_R: Vector3(0.40, 0, 0), PECHO_R: Vector3(0.40, 0, 0), CUELLO_R: Vector3(0.25, 0, 0), CABEZA_R: Vector3(0.30, 0, 0.12), OJOS: Vector3(0.0, 0.0, 0), MANO_D: Vector3(0.20, 0.25, 0.62), MANO_I: Vector3(-0.20, 0.25, 0.62), MANO2_D: Vector3(0.10, 0.22, 0.42), MANO2_I: Vector3(-0.10, 0.22, 0.42), DEDOS: Vector3(0.1, 0.1, 0), DEDOS2: Vector3(0.1, 0.1, 0)})
	return claves([[0.0, _herido()], [0.6, rodillas, 1], [1.5, rodillas], [2.5, vencido], [3.2, vencido]], t)


# ---------------------------------------------------------------------------------------------------------
# El segundo par de brazos, la mandíbula, las armas y la falda
# ---------------------------------------------------------------------------------------------------------

func _extras() -> void:
	_poner("mandibula", Basis.from_euler(Vector3(pose[OJOS].x, 0, 0)))
	var raiz := Transform3D(_girar(pose[RAIZ_R]), pose[RAIZ])
	for s in 2:
		_brazo("2_d" if s == 0 else "2_i", -1.0 if s == 0 else 1.0, pose[MANO2_D + s], pose[MANO2_D_R + s], Vector3.ZERO, pose[DEDOS2][s], 0.0, raiz)


func _abre(hacia: Vector3) -> Basis:
	var l := hacia.length()
	return Basis.IDENTITY if l < 0.0005 else Basis(Vector3.UP.cross(hacia / l), -l)


func _colgar(delta: float) -> void:
	super(delta)
	var k := clampf(pose[ARMAS].x, 0.001, 1.0)
	for i in 4:
		_poner(["arma_d", "arma_i", "arma2_d", "arma2_i"][i], Basis.from_scale(Vector3.ONE * (0.001 if ocupadas[i] else k)))
	var aqui := global_position if is_inside_tree() else Vector3.ZERO
	if _antes == Vector3.INF or aqui.distance_to(_antes) > 1.5 or delta <= 0.0:
		_antes = aqui
	var v := global_basis.inverse() * (aqui - _antes) / maxf(delta, 0.001) if is_inside_tree() else Vector3.ZERO
	_antes = aqui
	_arrastre = _arrastre.lerp((v * Vector3(-0.06, 0, -0.06)).limit_length(0.4), 1.0 - exp(-6.0 * delta))
	var f := pose[TELA]
	var w := _reloj * 2.4
	var recta := _g[0].basis.inverse() * _girar(pose[RAIZ_R]) # la tela cuelga recta aunque la cadera se incline
	for l: String in ["f", "e", "d", "i"]:
		var fuera: Vector3 = {"f": Vector3(0, 0, 1), "i": Vector3(1, 0, 0), "e": Vector3(0, 0, -1), "d": Vector3(-1, 0, 0)}[l]
		var q: float = {"f": 0.0, "i": 1.7, "e": 3.1, "d": 4.6}[l]
		# las piernas empujan la tela desde dentro; cada costado acompaña a la suya
		var empuja := 0.0
		var sigue := 0.0
		for m: String in ["_d", "_i"]:
			var muslo := _g[0].basis.inverse() * (_g[_id["pierna" + m]].origin - _g[_id["muslo" + m]].origin).normalized()
			empuja = maxf(empuja, atan2(muslo.dot(fuera), -muslo.y) - (0.16 if absf(fuera.x) > 0.5 else 0.05))
			if "_" + l == m:
				sigue = atan2(muslo.z, -muslo.y) * 0.9
		empuja = maxf(0.0, empuja) * (0.75 if absf(fuera.x) > 0.5 else 1.05)
		var largo := _arrastre + Vector3(0, 0, -f.y)
		_poner("falda1_" + l, Basis.IDENTITY.slerp(recta, 0.5) * _abre(fuera * (f.x * 0.7 + empuja + sin(w + q) * 0.02 * f.z) + Vector3(0, 0, sigue) + largo * 0.5))
		_poner("falda2_" + l, _abre(fuera * (f.x * 0.4 - empuja * 0.55 + sin(w + q - 1.0) * 0.05 * f.z) + Vector3(fuera.z, 0, -fuera.x) * sin(w * 0.8 + q) * 0.03 * f.z - Vector3(0, 0, sigue * 0.55) + largo * 0.7))


## Dónde va una espada en esa mano: la hoja, hacia delante del puño.
func mano_como_marco(cual: int) -> Transform3D:
	var l: String = ["_d", "_i", "2_d", "2_i"][cual]
	var b := (global_basis * _g[_id["mano" + l]].basis).orthonormalized()
	return Transform3D(b, donde("arma" + l))
