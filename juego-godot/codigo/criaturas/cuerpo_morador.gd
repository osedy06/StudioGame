class_name CuerpoMorador
extends CuerpoBicho
## El cuerpo del morador del pantano: encorvado, con los brazos largos y la cara tapada de algas.
## Movimientos: reposo, andar, sale, pesa, derrota.

const ZANCADA := 0.32


func _ready() -> void:
	ciclo = 2.0 * ZANCADA / 0.6
	super()


func _rapidez() -> float:
	return {"sale": 34.0, "pesa": 9.0}.get(movimiento, 12.0)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.4)
	p[CADERA] = Vector3(0, -0.03 + r * 0.006, 0)
	p[PECHO_R] = Vector3(r * 0.03, 0, 0)
	p[CABEZA_R] = Vector3(r * 0.03, sin(_reloj * 0.6) * 0.10, 0)
	p[MANO_D] = Vector3(0, r * 0.01, 0)
	p[MANO_I] = Vector3(0, r * 0.01, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"andar":
			var d := pisada(fase, 0.6, ZANCADA, 0.10)
			var i := pisada(fase + 0.5, 0.6, ZANCADA, 0.10)
			var s := sin(fase * TAU + PI / 2)
			return con(base(), {CADERA: Vector3(0, -0.07, 0), CADERA_R: Vector3(0.05, s * 0.12, 0), PECHO_R: Vector3(0.05, -s * 0.14, 0), MANO_D: Vector3(0, 0.02, -s * 0.22), MANO_I: Vector3(0, 0.02, s * 0.22), PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0)})
		"sale": # se echa encima con las dos manos
			return con(base(), {CADERA: Vector3(0, 0.04, 0.10), CADERA_R: Vector3(-0.05, 0, 0), PECHO_R: Vector3(0.05, 0, 0), CUELLO_R: Vector3(-0.35, 0, 0), CABEZA_R: Vector3(-0.35, 0, 0), MANO_D: Vector3(0.10, 0.92, 0.62), MANO_I: Vector3(-0.10, 0.92, 0.62), DEDOS: Vector3(-0.5, -0.5, 0)})
		"pesa": # el agua le pesa: se dobla y los brazos le cuelgan
			var r := sin(t * 9.0)
			return con(base(), {CADERA: Vector3(0, -0.14 + r * 0.01, 0.02), CADERA_R: Vector3(0.18, 0, 0), VIENTRE_R: Vector3(0.12, 0, 0), PECHO_R: Vector3(0.20 + r * 0.05, sin(t * 5.0) * 0.08, 0), CUELLO_R: Vector3(0.15, 0, 0), CABEZA_R: Vector3(0.10, 0, 0.12), MANO_D: Vector3(-0.04, 0.02, 0.24), MANO_I: Vector3(0.04, 0.02, 0.24), PIE_D: Vector3(-0.08, 0, -0.1), PIE_I: Vector3(0.08, 0, 0.12)})
		"derrota":
			var cae := con(base(), {CADERA: Vector3(0, -0.75, 0), CADERA_R: Vector3(0.6, 0, 0.1), PECHO_R: Vector3(0.6, 0, 0.1), CABEZA_R: Vector3(0.4, 0, 0.3), MANO_D: Vector3(-0.2, 0.2, 0.4), MANO_I: Vector3(0.2, 0.2, 0.4), PIE_D: Vector3(-0.15, 0, -0.2), PIE_I: Vector3(0.15, 0, -0.1)})
			return claves([[0.0, base()], [0.6, cae, 1], [1.0, cae]], t)
	return base()


func _montar_colgantes() -> void:
	_colgante("pelo", 0.45, 0.03, 3.5, 0.8)
	_colgante("pelo_d", 0.4, 0.04, 3.5, 0.6)
	_colgante("pelo_i", 0.4, 0.04, 3.5, 0.6)


func _extras() -> void:
	_poner("juncos", Basis.from_euler(Vector3(sin(_reloj * 1.3) * 0.06 - pose[PECHO_R].x * 0.4, 0, sin(_reloj * 1.7) * 0.05)))
