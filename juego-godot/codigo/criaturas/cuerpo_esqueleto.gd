class_name CuerpoEsqueleto
extends CuerpoBicho
## El cuerpo del esqueleto: escudo por delante y espada mellada.
## Movimientos: reposo, andar, aviso, tajo, empuja, jadea, derrota.

const FILO := OREJA_D            ## hacia dónde apunta la espada, visto desde el cuerpo
const CARA := OREJA_I            ## hacia dónde mira el escudo

const ZANCADA := 0.30


func _ready() -> void:
	ciclo = 2.0 * ZANCADA / 0.6
	super()


func _rapidez() -> float:
	return {"tajo": 40.0, "andar": 16.0, "empuja": 20.0, "derrota": 22.0}.get(movimiento, 11.0)


## En guardia: el escudo tapa el pecho y la espada espera baja.
func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 2.0)
	p[CADERA] = Vector3(0, -0.07 + r * 0.006, 0)
	p[CADERA_R] = Vector3(0.05, -0.22, 0)
	p[PECHO_R] = Vector3(0.06 + r * 0.02, 0.06, 0)
	p[CUELLO_R] = Vector3(0.0, 0.12, 0)
	p[CABEZA_R] = Vector3(0.04, 0.08, r * 0.04)
	p[MANO_D] = Vector3(-0.08, 0.10 + r * 0.01, 0.12)
	p[MANO_I] = Vector3(-0.20, 0.34 + r * 0.01, 0.40)
	p[DEDOS] = Vector3(0.9, 0.9, 0)
	p[PIE_D] = Vector3(-0.04, 0, -0.14)
	p[PIE_I] = Vector3(0.03, 0, 0.12)
	p[FILO] = Vector3(-0.25, 0.35, 0.9)
	p[CARA] = Vector3(0.10, 0.05, 1.0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"andar": return _anda()
		"aviso": return _aviso()
		"tajo": return _tajo()
		"empuja": return _empuja()
		"jadea": return _jadea()
		"derrota": return _derrota()
	return base()


func _anda() -> PackedVector3Array:
	var d := pisada(fase, 0.6, ZANCADA, 0.12)
	var i := pisada(fase + 0.5, 0.6, ZANCADA, 0.12)
	var s := sin(fase * TAU + PI / 2)
	var bote := cos(fase * 2.0 * TAU)
	return con(base(), {CADERA: Vector3(-sin(fase * TAU) * 0.03, -0.08 - bote * 0.02, 0), CADERA_R: Vector3(0.06, s * 0.12 - 0.05, sin(fase * TAU) * 0.05), PECHO_R: Vector3(0.08, -s * 0.10, bote * 0.04),
		CABEZA_R: Vector3(0.05 + bote * 0.05, 0, sin(fase * TAU) * 0.09), MANO_D: Vector3(-0.08, 0.10, 0.10 - s * 0.12), PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0)})


## La espada sube por detrás de la cabeza; el escudo no se aparta del todo.
func _aviso() -> PackedVector3Array:
	var tiembla := sin(t * 60.0) * 0.012 * smoothstep(0.25, 0.45, t)
	return con(base(), {CADERA: Vector3(0, -0.10, -0.08), CADERA_R: Vector3(-0.02, -0.40, 0), PECHO_R: Vector3(-0.10, -0.34, 0), CUELLO_R: Vector3(0, 0.38, 0), CABEZA_R: Vector3(0.05, 0.30, -0.10),
		MANO_D: Vector3(-0.08, 1.02 + tiembla, -0.10), MANO_I: Vector3(-0.06, 0.32, 0.42), FILO: Vector3(-0.20, 0.55, -0.85), CARA: Vector3(0.35, 0.05, 1.0), PIE_D: Vector3(-0.05, 0, -0.28), PIE_I: Vector3(0.04, 0, 0.16)})


func _tajo() -> PackedVector3Array:
	var baja := con(base(), {CADERA: Vector3(0, -0.18, 0.12), CADERA_R: Vector3(0.18, 0.25, 0), PECHO_R: Vector3(0.24, 0.34, 0), CUELLO_R: Vector3(-0.15, -0.30, 0), CABEZA_R: Vector3(-0.10, -0.20, 0),
		MANO_D: Vector3(0.28, 0.30, 0.52), MANO_I: Vector3(0.10, 0.20, -0.05), FILO: Vector3(0.45, -0.45, 0.8), CARA: Vector3(1.0, 0.05, 0.1), PIE_D: Vector3(-0.04, 0, -0.30), PIE_I: Vector3(0.03, 0, 0.34), PUNTAS: Vector3(0.5, 0, 0)})
	return claves([[0.0, _aviso()], [0.09, baja, 1], [0.3, baja]], t)


## Se encoge detrás del escudo antes de contestar.
func _empuja() -> PackedVector3Array:
	return con(base(), {CADERA: Vector3(0, -0.20, -0.06), CADERA_R: Vector3(0.16, 0.10, 0), PECHO_R: Vector3(0.20, 0.10, 0), CUELLO_R: Vector3(0.05, 0, 0), CABEZA_R: Vector3(0.10, 0, 0),
		MANO_D: Vector3(-0.10, 0.55, -0.20), MANO_I: Vector3(-0.24, 0.42, 0.34), FILO: Vector3(-0.1, 0.5, -0.8), CARA: Vector3(0, 0.05, 1.0), PIE_D: Vector3(-0.05, 0, -0.28), PIE_I: Vector3(0.04, 0, 0.18)})


## Sin aliento que recuperar, pero lo intenta: encorvado, con el escudo caído y abierto.
func _jadea() -> PackedVector3Array:
	var r := sin(t * 14.0)
	return con(base(), {CADERA: Vector3(0, -0.20 + r * 0.012, 0.02), CADERA_R: Vector3(0.25, 0.10, 0), VIENTRE_R: Vector3(0.15, 0, 0), PECHO_R: Vector3(0.28 + r * 0.05, 0.10, 0), CUELLO_R: Vector3(0.10, 0, 0), CABEZA_R: Vector3(0.22 + r * 0.05, 0, 0.12),
		MANO_D: Vector3(-0.02, 0.02, 0.16), MANO_I: Vector3(0.14, 0.04, -0.06), FILO: Vector3(-0.15, -0.75, 0.6), CARA: Vector3(1.0, 0.1, -0.2), PIE_D: Vector3(-0.08, 0, -0.18), PIE_I: Vector3(0.08, 0, 0.2)})


## Se desmorona sobre sí mismo.
func _derrota() -> PackedVector3Array:
	var cae := con(base(), {CADERA: Vector3(0, -0.92, -0.05), CADERA_R: Vector3(-0.5, 0.3, 0.2), VIENTRE_R: Vector3(0.5, 0, 0.2), PECHO_R: Vector3(0.8, 0.2, 0.3), CUELLO_R: Vector3(0.6, 0, 0.3), CABEZA_R: Vector3(0.5, 0.3, 0.7),
		MANO_D: Vector3(-0.35, 0.35, 0.35), MANO_I: Vector3(0.35, 0.35, 0.30), DEDOS: NADA, FILO: Vector3(-0.8, -0.1, 0.5), CARA: Vector3(0.3, 1.0, 0.1), PIE_D: Vector3(-0.22, 0, 0.25), PIE_I: Vector3(0.25, 0, 0.35)})
	return claves([[0.0, base()], [0.38, cae, 1], [1.0, cae]], t)


func _montar_colgantes() -> void:
	_colgante("faldar_f", 0.22, 0.10, 6.0, 0.9)
	_colgante("faldar_e", 0.22, 0.10, 6.0, 0.9)


func _colgar(delta: float) -> void:
	super(delta)
	_llevar("espada", pose[FILO], Vector3.UP if absf(pose[FILO].normalized().y) < 0.8 else Vector3.BACK)
	var x := pose[CARA].normalized()
	var z := x.cross(Vector3.UP if absf(x.y) < 0.9 else Vector3.BACK).normalized()
	var i: int = _id["escudo"]
	_g[i] = Transform3D(_girar(pose[RAIZ_R]) * Basis(x, z.cross(x), z), _g[_id["mano_i"]] * _resto(i))
