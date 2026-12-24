class_name CuerpoReina
extends CuerpoJefe
## El cuerpo de La Reina Sin Vida: no tiene piernas; flota, y el pelo, el vestido y el humo ondean como bajo el agua.
## Movimientos: reposo, deslizar, aviso_tajo, tajo, aviso_manos, manos, aviso_lamento, lamento, rabia, herida, derrota.

const VESTIDO := PIE_D           ## x: cuánto se abre el vuelo · y: cuánto se recoge hacia atrás · z: fuerza de las ondas
const CABELLO := PIE_I           ## x: cuánto se levanta · y: hacia atrás · z: fuerza de las ondas
const DURA := {"aviso_tajo": 0.7, "tajo": 0.65, "aviso_manos": 0.9, "manos": 1.0, "aviso_lamento": 1.0, "lamento": 1.4, "rabia": 1.6, "herida": 0.5, "derrota": 3.4}
## Segundo exacto en que cada ataque pega.
const PEGA := {"tajo": 0.13, "manos": 0.2, "lamento": 0.15}

var izquierda := false           ## el tajo se da con la otra mano
var _antes := Vector3.INF
var _arrastre := Vector3.ZERO    ## lo que se quedan atrás la tela y el pelo al moverse
var _onda := 0.0


func duracion(nombre: String) -> float:
	return DURA.get(nombre, 0.0)


func _rapidez() -> float:
	match movimiento:
		"tajo", "lamento": return 32.0
		"manos", "herida": return 22.0
		"reposo", "deslizar": return 5.0
		"derrota": return 9.0
	return 10.0


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.3)
	p[RAIZ] = Vector3(sin(_reloj * 0.7) * 0.03, 0.09 + r * 0.05, 0)
	p[CADERA_R] = Vector3(0, sin(_reloj * 0.5) * 0.04, 0)
	p[VIENTRE_R] = Vector3(0.02 - r * 0.02, 0, sin(_reloj * 0.7) * 0.02)
	p[PECHO_R] = Vector3(-0.02 - r * 0.025, 0, 0)
	p[CUELLO_R] = Vector3(0.03 + r * 0.02, sin(_reloj * 0.37) * 0.06, 0)
	p[CABEZA_R] = Vector3(0.05, sin(_reloj * 0.37 + 0.5) * 0.10, sin(_reloj * 0.29) * 0.07)
	p[MANO_D] = Vector3(-0.02, 0.03 + r * 0.035, 0.03)
	p[MANO_I] = Vector3(0.02, 0.03 + sin(_reloj * 1.3 - 0.5) * 0.035, 0.03)
	p[DEDOS] = Vector3(sin(_reloj * 1.1) * 0.12, sin(_reloj * 1.1 + 0.8) * 0.12, 0)
	p[VESTIDO] = Vector3(0.0, 0.0, 1.0)
	p[CABELLO] = Vector3(0.0, 0.0, 1.0)
	return p


func espejo(p: PackedVector3Array) -> PackedVector3Array:
	var q := p.duplicate()
	for i: int in [RAIZ, CADERA]:
		q[i] = p[i] * Vector3(-1, 1, 1)
	for i: int in [RAIZ_R, CADERA_R, VIENTRE_R, PECHO_R, CUELLO_R, CABEZA_R]:
		q[i] = p[i] * Vector3(1, -1, -1)
	for i: int in [MANO_D, CODO_D]:
		q[i] = p[i + 1] * Vector3(-1, 1, 1)
		q[i + 1] = p[i] * Vector3(-1, 1, 1)
	q[MANO_D_R] = p[MANO_I_R] * Vector3(1, -1, -1)
	q[MANO_I_R] = p[MANO_D_R] * Vector3(1, -1, -1)
	q[DEDOS] = Vector3(p[DEDOS].y, p[DEDOS].x, p[DEDOS].z)
	return q


func _postura() -> PackedVector3Array:
	var p: PackedVector3Array
	match movimiento:
		"deslizar": p = _deslizar()
		"aviso_tajo": p = _armada()
		"tajo": p = _tajo()
		"aviso_manos": p = _llama()
		"manos": p = _manos()
		"aviso_lamento": p = _encoge()
		"lamento": p = _lamento()
		"rabia": p = _rabia()
		"herida": p = _herida()
		"derrota": p = _derrota()
		_: p = base()
	return espejo(p) if izquierda and movimiento in ["aviso_tajo", "tajo"] else p


## Inclinada hacia delante, con los brazos y la ropa quedándose atrás.
func _deslizar() -> PackedVector3Array:
	return con(base(), {CADERA_R: Vector3(0.10, 0, 0), VIENTRE_R: Vector3(0.10, 0, 0), PECHO_R: Vector3(0.08, 0, 0), CUELLO_R: Vector3(-0.10, 0, 0), CABEZA_R: Vector3(-0.10, sin(_reloj * 0.9) * 0.08, 0),
		MANO_D: Vector3(-0.08, 0.14, -0.22), MANO_I: Vector3(0.08, 0.14, -0.22), VESTIDO: Vector3(0, 0.16, 1.2), CABELLO: Vector3(0.05, 0.12, 1.2)})


## Una mano arriba y atrás, con los dedos abiertos como garras; la otra señala.
func _armada() -> PackedVector3Array:
	var tiembla := sin(t * 46.0) * 0.012 * smoothstep(0.35, 0.6, t)
	return con(base(), {RAIZ: Vector3(-0.05, 0.2, -0.16), CADERA_R: Vector3(-0.08, -0.3, 0), VIENTRE_R: Vector3(-0.06, -0.15, 0), PECHO_R: Vector3(-0.12, -0.35, 0.08), CUELLO_R: Vector3(0.05, 0.35, 0), CABEZA_R: Vector3(0.12, 0.4, 0.16), BOCA: Vector3(0.12, 0, 0),
		MANO_D: Vector3(-0.08, 1.16 + tiembla, -0.42), MANO_I: Vector3(-0.12, 0.46, 0.62), DEDOS: Vector3(-0.55, 0.1, 0), MANO_D_R: Vector3(-0.3, 0, 0), VESTIDO: Vector3(0.10, -0.1, 1.4), CABELLO: Vector3(0.18, 0, 1.6)})


func _tajo() -> PackedVector3Array:
	var cruza := con(base(), {RAIZ: Vector3(0.05, 0.02, 0.32), CADERA_R: Vector3(0.24, 0.3, 0), VIENTRE_R: Vector3(0.18, 0.2, 0), PECHO_R: Vector3(0.22, 0.45, -0.1), CUELLO_R: Vector3(-0.2, -0.35, 0), CABEZA_R: Vector3(-0.2, -0.35, 0), BOCA: Vector3(0.3, 0, 0),
		MANO_D: Vector3(0.80, 0.42, 0.66), MANO_I: Vector3(0.12, 0.35, -0.45), DEDOS: Vector3(-0.35, 0.2, 0), VESTIDO: Vector3(0.05, 0.4, 1.4), CABELLO: Vector3(0.12, 0.35, 1.5)})
	var pasa := con(cruza, {MANO_D: Vector3(1.05, 0.02, 0.34), PECHO_R: Vector3(0.26, 0.6, -0.15)})
	return claves([[0.0, _armada()], [0.13, cruza, 1], [0.24, pasa, -1], [0.40, pasa], [0.65, base()]], t)


## Las palmas hacia abajo, tirando de algo que está bajo el suelo.
func _llama() -> PackedVector3Array:
	var u := smoothstep(0.0, 0.8, t)
	var a := sin(t * 30.0) * 0.012 * u
	return con(base(), {RAIZ: Vector3(0, 0.02, 0), CADERA_R: Vector3(0.14, 0, 0), VIENTRE_R: Vector3(0.16, 0, 0), PECHO_R: Vector3(0.20, 0, 0), CUELLO_R: Vector3(0.10, 0, 0), CABEZA_R: Vector3(0.18, 0, 0),
		MANO_D: Vector3(0.05, 0.12 + a, 0.62), MANO_I: Vector3(-0.05, 0.12 - a, 0.62), DEDOS: Vector3(0.75 * u, 0.75 * u, 0), VESTIDO: Vector3(0.14, 0, 1.6), CABELLO: Vector3(0.10, -0.05, 1.3)})


func _manos() -> PackedVector3Array:
	var arriba := con(base(), {RAIZ: Vector3(0, 0.42, 0), CADERA_R: Vector3(-0.08, 0, 0), VIENTRE_R: Vector3(-0.10, 0, 0), PECHO_R: Vector3(-0.18, 0, 0), CUELLO_R: Vector3(-0.08, 0, 0), CABEZA_R: Vector3(-0.12, 0, 0), BOCA: Vector3(0.16, 0, 0),
		MANO_D: Vector3(-0.02, 1.22, 0.40), MANO_I: Vector3(0.02, 1.22, 0.40), DEDOS: Vector3(-0.45, -0.45, 0), VESTIDO: Vector3(-0.16, 0, 1.6), CABELLO: Vector3(0.45, 0, 1.8)})
	return claves([[0.0, _llama()], [0.2, arriba, 1], [0.65, arriba], [1.0, base()]], t)


## Se encoge con las manos en la cara, tomando aire.
func _encoge() -> PackedVector3Array:
	var u := smoothstep(0.0, 0.9, t)
	return con(base(), {RAIZ: Vector3(sin(t * 50.0) * 0.008 * u, 0.04, -0.04), CADERA_R: Vector3(0.12, 0, 0), VIENTRE_R: Vector3(0.24, 0, 0), PECHO_R: Vector3(0.26, 0, 0), CUELLO_R: Vector3(0.18, 0, 0), CABEZA_R: Vector3(0.22, 0, 0),
		MANO_D: Vector3(0.47, 0.98, 0.52), MANO_I: Vector3(-0.47, 0.98, 0.52), DEDOS: Vector3(0.1, 0.1, 0), VESTIDO: Vector3(-0.12, 0, 0.8), CABELLO: Vector3(-0.08, -0.08, 0.7)})


func _grito() -> PackedVector3Array:
	var s := sin(t * 39.0)
	return con(base(), {RAIZ: Vector3(0, 0.26, 0.04), CADERA_R: Vector3(-0.06, 0, 0), VIENTRE_R: Vector3(-0.12, 0, 0), PECHO_R: Vector3(-0.24 + s * 0.012, 0, 0), CUELLO_R: Vector3(-0.16, 0, 0), CABEZA_R: Vector3(-0.16, s * 0.04, sin(t * 31.0) * 0.03),
		BOCA: Vector3(0.62 + s * 0.05, 0, 0), MANO_D: Vector3(-0.24, 0.72, 0.02), MANO_I: Vector3(0.24, 0.72, 0.02), DEDOS: Vector3(-0.6, -0.6, 0), VESTIDO: Vector3(0.30, 0, 2.4), CABELLO: Vector3(0.75, 0.05, 2.6)})


func _lamento() -> PackedVector3Array:
	return claves([[0.0, _encoge()], [0.15, _grito(), 1], [1.0, _grito()], [1.4, base()]], t)


## Todas las llamas vuelven a arder: se retuerce de furia y se ríe.
func _rabia() -> PackedVector3Array:
	var s := sin(t * 21.0)
	var q := con(_grito(), {CABEZA_R: Vector3(-0.30 + s * 0.06, sin(t * 6.0) * 0.3, sin(t * 7.0) * 0.2), BOCA: Vector3(0.35 + s * 0.16, 0, 0), MANO_D: Vector3(0.06, 0.70 + s * 0.02, 0.46), MANO_I: Vector3(-0.06, 0.70 - s * 0.02, 0.46), DEDOS: Vector3(0.5, 0.5, 0)})
	return claves([[0.0, _encoge()], [0.25, q, 1], [1.2, q], [1.6, base()]], t)


func _herida() -> PackedVector3Array:
	var a := con(base(), {RAIZ: Vector3(-0.05, 0.05, -0.25), CADERA_R: Vector3(-0.12, 0.2, 0), VIENTRE_R: Vector3(-0.15, 0.1, 0.1), PECHO_R: Vector3(-0.15, 0.3, 0.12), CABEZA_R: Vector3(0.15, 0.35, 0.3), BOCA: Vector3(0.3, 0, 0),
		MANO_D: Vector3(0.40, 0.75, 0.42), MANO_I: Vector3(0.10, 0.5, 0.3), VESTIDO: Vector3(0, -0.3, 1.5), CABELLO: Vector3(0.2, -0.3, 1.5)})
	return claves([[0.0, a], [0.14, a], [0.5, base()]], t)


## Las luces se apagan: baja, se arrodilla sobre su vestido y deja caer la cabeza. En paz.
func _derrota() -> PackedVector3Array:
	var mira := con(base(), {RAIZ: Vector3(0, 0.05, 0), CUELLO_R: Vector3(-0.2, 0, 0), CABEZA_R: Vector3(-0.32, 0, 0.05), MANO_D: Vector3(0.20, 0.75, 0.45), MANO_I: Vector3(-0.20, 0.75, 0.45), DEDOS: Vector3(-0.1, -0.1, 0)})
	var rodillas := con(base(), {RAIZ: Vector3(0, -0.86, 0), VIENTRE_R: Vector3(0.14, 0, 0), PECHO_R: Vector3(0.18, 0, 0), CUELLO_R: Vector3(0.26, 0, 0), CABEZA_R: Vector3(0.34, 0, 0.10), MANO_D: Vector3(0.40, 0.28, 0.50), MANO_I: Vector3(-0.40, 0.28, 0.50), DEDOS: Vector3(0.2, 0.2, 0),
		VESTIDO: Vector3(0.95, 0, 0.35), CABELLO: Vector3(-0.05, 0, 0.35)})
	return claves([[0.0, _herida()], [0.7, mira], [1.5, mira], [2.7, rodillas], [3.4, rodillas]], t)


# ---------------------------------------------------------------------------------------------------------
# Pelo, vestido y humo
# ---------------------------------------------------------------------------------------------------------

func _extras() -> void:
	_poner("mandibula", Basis.from_euler(Vector3(pose[BOCA].x, 0, 0)))


## Gira hacia fuera lo que cuelga: "hacia" es el rumbo (en el plano) y su largo, el ángulo.
func _abre(hacia: Vector3) -> Basis:
	var l := hacia.length()
	return Basis.IDENTITY if l < 0.0005 else Basis(Vector3.UP.cross(hacia / l), -l)


func _colgar(delta: float) -> void:
	var aqui := global_position if is_inside_tree() else Vector3.ZERO
	if _antes == Vector3.INF or aqui.distance_to(_antes) > 1.5 or delta <= 0.0:
		_antes = aqui
	var v := global_basis.inverse() * (aqui - _antes) / maxf(delta, 0.001) if is_inside_tree() else Vector3.ZERO
	_antes = aqui
	_arrastre = _arrastre.lerp((v * Vector3(-0.075, 0, -0.075)).limit_length(0.5), 1.0 - exp(-5.0 * delta))
	_onda += delta * lerpf(1.0, 1.6, clampf(pose[VESTIDO].z - 1.0, 0, 1))
	var f := pose[VESTIDO]
	var c := pose[CABELLO]
	var atras := _arrastre + Vector3(0, 0, -f.y)
	var w := _onda * 2.1
	for l: String in ["f", "i", "e", "d"]:
		var fuera: Vector3 = {"f": Vector3(0, 0, 1), "i": Vector3(1, 0, 0), "e": Vector3(0, 0, -1), "d": Vector3(-1, 0, 0)}[l]
		var lado := Vector3(fuera.z, 0, -fuera.x)
		var q: float = {"f": 0.0, "i": 1.7, "e": 3.1, "d": 4.6}[l]
		_poner("falda1_" + l, _abre(fuera * (f.x * 0.8 + sin(w * 0.8 + q) * 0.025 * f.z) + atras * 0.5))
		_poner("falda2_" + l, _abre(fuera * (f.x * 0.5 + sin(w * 0.8 + q - 0.9) * 0.05 * f.z) + lado * sin(w * 0.6 + q) * 0.04 * f.z + atras * 0.7))
		_poner("humo_" + l, _abre(fuera * (f.x * 0.3 + sin(w + q - 1.9) * 0.14 * f.z) + lado * sin(w * 0.9 + q - 1.2) * 0.16 * f.z + atras * 0.9))
	var pa := _arrastre + Vector3(0, 0, -c.y)
	# el pelo no gira del todo con la cabeza: lo que cae por la espalda se queda vertical
	var quieto := Basis.from_euler(Vector3(-(pose[CABEZA_R].x + pose[CUELLO_R].x) * 0.7, -pose[CABEZA_R].y * 0.4, 0))
	_poner("pelo", quieto * _abre(Vector3(sin(w * 0.5) * 0.03 * c.z, 0, -c.x * 0.45 + sin(w * 0.7) * 0.03 * c.z) + pa * 0.5))
	_poner("pelo_punta", _abre(Vector3(sin(w * 0.5 - 0.9) * 0.08 * c.z, 0, -c.x * 0.5 + sin(w * 0.7 - 1.0) * 0.08 * c.z) + pa * 0.8))
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		_poner("mechon" + l, Basis(Vector3(0, 0, 1), lado * (c.x * 0.7 + sin(w * 0.75 + s * 2.0) * 0.09 * c.z)) * Basis(Vector3.UP, sin(w * 0.6 + s) * 0.08 * c.z) * _abre(pa * 0.7))
		# la manga cuelga hacia el suelo aunque el brazo suba
		_poner("manga" + l)
		var i: int = _id["manga" + l]
		var g := _g[i]
		var d := (g.basis * Vector3(0, -0.8, -0.55)).normalized()
		var cae := (Vector3(0, -1.0, -0.35) + _arrastre * 1.6 + Vector3(sin(w * 0.8 + s) * 0.07, 0, sin(w + s * 2.0) * 0.08) * f.z).normalized()
		if d.dot(cae) > -0.97:
			g.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(d, cae), 0.8)) * g.basis
		_g[i] = g
