class_name CuerpoTocon
extends CuerpoBicho
## El tocón despierto: anda a tumbos con las raíces, se cierra con los brazos y gira.
## Movimientos: reposo, nace, andar, cierra, gira, mareado, derrota.

const ZANCADA := 0.22

var _giro := 0.0


func _ready() -> void:
	ciclo = 2.0 * ZANCADA / 0.6
	super()


func _rapidez() -> float:
	return {"nace": 20.0, "cierra": 16.0, "gira": 20.0}.get(movimiento, 11.0)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.7)
	p[CADERA] = Vector3(0, -0.02 + r * 0.008, 0)
	p[PECHO_R] = Vector3(r * 0.02, sin(_reloj * 0.8) * 0.08, 0)
	p[MANO_D] = Vector3(0, r * 0.02, 0)
	p[MANO_I] = Vector3(0, -r * 0.02, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"nace": # se arranca del suelo y se estira
			var k := smoothstep(0.0, 0.35, t)
			return con(base(), {CADERA: Vector3(0, lerpf(-0.42, 0.03, k), 0), PECHO_R: Vector3(lerpf(0.3, -0.18, k), 0, 0), MANO_D: Vector3(-0.1, 0.45 * k, 0), MANO_I: Vector3(0.1, 0.45 * k, 0), DEDOS: Vector3(-0.4, -0.4, 0)})
		"andar":
			var d := pisada(fase, 0.6, ZANCADA, 0.09)
			var i := pisada(fase + 0.5, 0.6, ZANCADA, 0.09)
			var s := sin(fase * TAU + PI / 2)
			return con(base(), {CADERA: Vector3(s * 0.04, -0.04, 0), CADERA_R: Vector3(0.06, 0, -s * 0.12), PECHO_R: Vector3(0.08, -s * 0.12, -s * 0.05), MANO_D: Vector3(0, 0.22, 0.12 - s * 0.16), MANO_I: Vector3(0, 0.22, 0.12 + s * 0.16), PIE_D: d[0], PIE_I: i[0], PUNTAS: Vector3(d[1], i[1], 0)})
		"cierra": # se tapa la cara y se hace pequeño
			var j := sin(t * 90.0) * 0.01
			return con(base(), {CADERA: Vector3(j, -0.17, 0), VIENTRE_R: Vector3(0.10, 0, 0), PECHO_R: Vector3(0.12, 0, 0), MANO_D: Vector3(0.36, 0.42, 0.14), MANO_I: Vector3(-0.36, 0.36, 0.18), PIE_D: Vector3(-0.03, 0, 0), PIE_I: Vector3(0.03, 0, 0)})
		"gira": # los brazos se le van hacia fuera
			return con(base(), {CADERA: Vector3(0, -0.10, 0), MANO_D: Vector3(-0.30, 0.38, 0.0), MANO_I: Vector3(0.30, 0.38, 0.0), PIE_D: Vector3(0.05, 0.05, 0), PIE_I: Vector3(-0.05, 0.05, 0), DEDOS: Vector3(-0.5, -0.5, 0)})
		"mareado":
			var a := t * 6.0
			return con(base(), {CADERA: Vector3(sin(a) * 0.07, -0.08, cos(a) * 0.05), CADERA_R: Vector3(cos(a) * 0.12, 0, -sin(a) * 0.16), PECHO_R: Vector3(cos(a + 0.6) * 0.14, 0, -sin(a + 0.6) * 0.18), MANO_D: Vector3(-0.08, 0.1 + sin(a) * 0.1, 0.05), MANO_I: Vector3(0.08, 0.1 - sin(a) * 0.1, 0.05), PIE_D: Vector3(-0.06, 0, 0.05), PIE_I: Vector3(0.06, 0, -0.05)})
		"derrota":
			var cae := con(base(), {RAIZ: Vector3(0, 0.22, 0.2), RAIZ_R: Vector3(-1.45, 0, 0), MANO_D: Vector3(-0.2, 0.2, 0.1), MANO_I: Vector3(0.2, 0.2, 0.1)})
			return claves([[0.0, base()], [0.45, cae, 1], [1.0, cae]], t)
	return base()


func _doblar(delta: float) -> void:
	_giro = _giro + delta * 21.0 if movimiento == "gira" else lerp_angle(wrapf(_giro, -PI, PI), 0.0, 1.0 - exp(-9.0 * delta))
	var quieto := pose[RAIZ_R]
	pose[RAIZ_R].y += _giro
	super(delta)
	pose[RAIZ_R] = quieto
