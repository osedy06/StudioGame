class_name CuerpoConejo
extends CuerpoBicho
## El cuerpo del conejo. `brinco` (0 a 1) es lo alto que va en el salto.
## Movimientos: reposo, corre, mira, derrota. En las posturas, OREJA_D y OREJA_I son los giros de las orejas.

var brinco := 0.0


func _rapidez() -> float:
	return 16.0


func _postura() -> PackedVector3Array:
	var p := base()
	var tic := maxf(0.0, sin(_reloj * 0.9) * 8.0 - 7.0)      # de vez en cuando mueve una oreja
	match movimiento:
		"corre":
			p[CADERA_R] = Vector3(0.75 - brinco * 0.5, 0, 0)
			p[CABEZA_R] = Vector3(-0.65 + brinco * 0.35, 0, 0)
			p[OREJA_D] = Vector3(-0.9, 0, 0)
			p[OREJA_I] = Vector3(-0.9, 0, 0)
			p[MANO_D] = Vector3(-0.9 * brinco, 0, 0)
			p[PIE_D] = Vector3(0.9 * brinco, 0, 0)
		"mira": # muy quieto, con las orejas tiesas
			p[OREJA_D] = Vector3(0.12, 0, 0.05)
			p[OREJA_I] = Vector3(0.12, 0, -0.05)
		"derrota":
			p[CADERA_R] = Vector3(0, 0, minf(1.5, t * 6.0))
			p[OREJA_D] = Vector3(-0.8, 0, 0)
			p[OREJA_I] = Vector3(-0.8, 0, 0)
		_:
			p[CADERA] = Vector3(0, sin(_reloj * 2.6) * 0.004, 0)
			p[CABEZA_R] = Vector3(sin(_reloj * 5.0) * 0.02, sin(_reloj * 0.8) * 0.35, 0)
			p[OREJA_D] = Vector3(-0.1 - tic * 0.5, 0, 0)
			p[OREJA_I] = Vector3(-0.15, 0, 0)
	return p


func _doblar(_delta: float) -> void:
	_g[0] = Transform3D(_girar(pose[CADERA_R]), _j[0] + pose[CADERA])
	_poner("cabeza", _girar(pose[CABEZA_R]))
	_poner("cola", Basis(Vector3.RIGHT, sin(_reloj * 7.0) * 0.08))
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		_poner("oreja" + l, _girar(pose[OREJA_D + s]))
		_poner("mano" + l, Basis(Vector3.RIGHT, pose[MANO_D].x))
		_poner("pata" + l, Basis(Vector3.RIGHT, pose[PIE_D].x - pose[CADERA_R].x * 0.6))
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
