class_name CuerpoSudario
extends CuerpoBicho
## El cuerpo del sudario: tela que flota sin nadie dentro.
## Movimientos: reposo, desliza, aviso, abraza, encoge, derrota.

func _rapidez() -> float:
	return {"abraza": 30.0, "encoge": 24.0, "aviso": 9.0}.get(movimiento, 7.0)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.6)
	p[CADERA] = Vector3(0, 0.06 + r * 0.03, 0)
	p[PECHO_R] = Vector3(0.05 + r * 0.02, 0, 0)
	p[CABEZA_R] = Vector3(0.08, sin(_reloj * 0.7) * 0.18, sin(_reloj * 0.9) * 0.06)
	p[MANO_D] = Vector3(0, r * 0.01, 0.04)
	p[MANO_I] = Vector3(0, r * 0.01, 0.04)
	p[DEDOS] = Vector3(0.15, 0.15, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"desliza":
			return con(base(), {CADERA: Vector3(0, 0.08 + sin(_reloj * 1.6) * 0.03, 0), CADERA_R: Vector3(0.16, 0, 0), PECHO_R: Vector3(0.10, 0, 0), CABEZA_R: Vector3(-0.10, 0, sin(_reloj * 1.1) * 0.06), MANO_D: Vector3(-0.02, 0.16, 0.22), MANO_I: Vector3(0.02, 0.10, 0.14)})
		"aviso": # abre las mangas de par en par
			var s := sin(t * 40.0) * 0.012 * smoothstep(0.3, 0.6, t)
			return con(base(), {CADERA: Vector3(0, 0.16, -0.06), CADERA_R: Vector3(-0.12, 0, 0), PECHO_R: Vector3(-0.14, 0, 0), CABEZA_R: Vector3(0.05, 0, 0), MANO_D: Vector3(-0.30, 0.78 + s, 0.10), MANO_I: Vector3(0.30, 0.78 - s, 0.10), DEDOS: Vector3(-0.7, -0.7, 0)})
		"abraza":
			return con(base(), {CADERA: Vector3(0, 0.02, 0.16), CADERA_R: Vector3(0.28, 0, 0), PECHO_R: Vector3(0.22, 0, 0), CABEZA_R: Vector3(-0.1, 0, 0), MANO_D: Vector3(0.34, 0.42, 0.52), MANO_I: Vector3(-0.34, 0.42, 0.52), DEDOS: Vector3(0.8, 0.8, 0)})
		"encoge": # le han dado en las manos
			return con(base(), {CADERA: Vector3(0, -0.10, -0.12), CADERA_R: Vector3(0.10, 0.2, 0), PECHO_R: Vector3(0.45, 0, 0), CABEZA_R: Vector3(0.4, 0, 0.2), MANO_D: Vector3(0.24, 0.35, 0.18), MANO_I: Vector3(-0.24, 0.35, 0.18), DEDOS: Vector3(1.0, 1.0, 0)})
		"derrota": # la tela se vacía
			var cae := con(base(), {CADERA: Vector3(0, -0.95, 0), PECHO_R: Vector3(0.7, 0, 0.2), CUELLO_R: Vector3(0.5, 0, 0), CABEZA_R: Vector3(0.5, 0, 0.3), MANO_D: Vector3(0, 0.2, 0.2), MANO_I: Vector3(0, 0.2, 0.2)})
			return claves([[0.0, base()], [0.6, cae, 1], [1.0, cae]], t)
	return base()


func _montar_colgantes() -> void:
	for l: String in ["_f", "_e", "_d", "_i"]:
		_colgante("tela" + l, 0.40, 0.06, 4.0, 0.5)
		_colgante("tela" + l + "2", 0.40, 0.03, 3.0, 0.7)
	_colgante("manga_d", 0.35, 0.02, 3.0, 1.4)
	_colgante("manga_i", 0.35, 0.02, 3.0, 1.4)
	_colgante("cabo", 0.2, 0.02, 3.0, 0.9)
