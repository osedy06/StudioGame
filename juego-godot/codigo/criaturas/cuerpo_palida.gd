class_name CuerpoPalida
extends CuerpoBicho
## La bestia pálida, encorvada y con garras.
## Movimientos: reposo, nace, andar, agacha, vuela, clavada, derrota.

const ZANCADA := 0.38


func _ready() -> void:
	ciclo = 2.0 * ZANCADA / 0.6
	super()


func _rapidez() -> float:
	return {"vuela": 26.0, "clavada": 24.0, "agacha": 15.0}.get(movimiento, 12.0)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 2.6)
	p[CADERA] = Vector3(0, -0.05 + r * 0.012, 0)
	p[PECHO_R] = Vector3(0.12 + r * 0.03, 0, 0)
	p[CABEZA_R] = Vector3(-0.10 - r * 0.03, sin(_reloj * 0.9) * 0.10, sin(_reloj * 1.3) * 0.07)
	p[MANO_D] = Vector3(0, 0.12 + r * 0.02, 0.10)
	p[MANO_I] = Vector3(0, 0.12 - r * 0.02, 0.10)
	p[OREJA_D] = Vector3(sin(_reloj * 1.7) * 0.06, 0, 0)
	p[OREJA_I] = Vector3(sin(_reloj * 1.3 + 1.0) * 0.06, 0, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"nace": # crece de golpe, con los brazos abiertos
			var k := smoothstep(0.0, 0.4, t)
			var s := sin(t * 60.0) * 0.015
			return con(base(), {CADERA: Vector3(s, lerpf(-0.5, 0.02, k), 0), PECHO_R: Vector3(lerpf(0.7, -0.25, k), 0, 0), CABEZA_R: Vector3(lerpf(0.4, -0.25, k), 0, 0), MANO_D: Vector3(-0.45 * k, 0.55 * k, 0.1), MANO_I: Vector3(0.45 * k, 0.55 * k, 0.1), DEDOS: Vector3(-0.5, -0.5, 0)})
		"andar":
			var d := pisada(fase, 0.6, ZANCADA, 0.16)
			var i := pisada(fase + 0.5, 0.6, ZANCADA, 0.16)
			var s := sin(fase * TAU + PI / 2)
			return con(base(), {CADERA: Vector3(0, -0.10, 0), CADERA_R: Vector3(0.06, s * 0.10, -s * 0.06), PECHO_R: Vector3(0.18, -s * 0.16, 0), MANO_D: Vector3(0, 0.16, 0.12 - s * 0.24), MANO_I: Vector3(0, 0.16, 0.12 + s * 0.24), PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0)})
		"agacha":
			var s := sin(t * 70.0) * 0.012
			return con(base(), {CADERA: Vector3(s, -0.36, -0.10), CADERA_R: Vector3(0.25, 0, 0), PECHO_R: Vector3(0.35, 0, 0), CABEZA_R: Vector3(-0.55, 0, 0), MANO_D: Vector3(-0.15, 0.05, -0.30), MANO_I: Vector3(0.15, 0.05, -0.30), OREJA_D: Vector3(-0.9, 0, 0), OREJA_I: Vector3(-0.9, 0, 0)})
		"vuela": # las garras por delante
			return con(base(), {CADERA_R: Vector3(0.45, 0, 0), PECHO_R: Vector3(0.05, 0, 0), CABEZA_R: Vector3(-0.45, 0, 0), MANO_D: Vector3(-0.06, 0.95, 0.55), MANO_I: Vector3(0.06, 0.95, 0.55), DEDOS: Vector3(-0.5, -0.5, 0), PIE_D: Vector3(0, 0.25, -0.45), PIE_I: Vector3(0, 0.18, -0.30), PUNTAS: Vector3(0.8, 0.8, 0), OREJA_D: Vector3(-1.0, 0, 0), OREJA_I: Vector3(-1.0, 0, 0)})
		"clavada": # con las garras en el suelo, tirando
			var s := sin(t * 16.0) * 0.04 * smoothstep(0.2, 0.4, t)
			return con(base(), {CADERA: Vector3(0, -0.30 + s, -0.12), CADERA_R: Vector3(0.40 + s, 0, 0), PECHO_R: Vector3(0.45, s, 0), CABEZA_R: Vector3(-0.3, sin(t * 5.0) * 0.2, 0), MANO_D: Vector3(0.05, 0.30, 0.75), MANO_I: Vector3(-0.05, 0.30, 0.75), APOYA: Vector3(1, 1, 0), PIE_D: Vector3(-0.1, 0, -0.1), PIE_I: Vector3(0.1, 0, 0.05)})
		"derrota":
			var cae := con(base(), {RAIZ: Vector3(0, 0.35, 0.3), RAIZ_R: Vector3(-1.4, 0, 0.1), CABEZA_R: Vector3(-0.3, 0, 0.4), MANO_D: Vector3(-0.4, 0.4, 0.1), MANO_I: Vector3(0.4, 0.4, 0.1), OREJA_D: Vector3(-0.5, 0, 0), OREJA_I: Vector3(-0.5, 0, 0)})
			return claves([[0.0, base()], [0.5, cae, 1], [1.0, cae]], t)
	return base()


func _extras() -> void:
	_poner("cola", Basis(Vector3.RIGHT, sin(_reloj * 5.0) * 0.1))
	_poner("oreja_d", _girar(pose[OREJA_D]))
	_poner("oreja_i", _girar(pose[OREJA_I]))
