class_name CuerpoMurcielago
extends CuerpoBicho
## El cuerpo del murciélago. El origen está en las patas, como en los demás; quien lo usa lo sube.
## Movimientos: reposo (vuela), apunta, pica, aturdido, derrota.
## En las posturas, MANO_D.x es cuánto suben las alas y MANO_D.y cuánto se pliegan hacia atrás.

const ALAS := MANO_D

var _bate := 0.0


func _rapidez() -> float:
	return 18.0


func _postura() -> PackedVector3Array:
	var p := base()
	match movimiento:
		"apunta": # se queda alto, encogido y batiendo deprisa
			p[CADERA_R] = Vector3(-0.45, 0, 0)
			p[CABEZA_R] = Vector3(0.55, 0, 0)
			p[ALAS] = Vector3(0.45, 0.0, 0.35)
		"pica": # cae de cabeza con las alas recogidas
			p[CADERA_R] = Vector3(1.05, 0, 0)
			p[CABEZA_R] = Vector3(-0.6, 0, 0)
			p[ALAS] = Vector3(0.35, 0.95, 0.0)
		"aturdido", "derrota": # en el suelo, con las alas abiertas y la cabeza dando vueltas
			p[CADERA_R] = Vector3(0.25, 0, sin(_reloj * 8.0) * 0.18)
			p[CABEZA_R] = Vector3(sin(_reloj * 6.0) * 0.25, 0, cos(_reloj * 6.0) * 0.3)
			p[ALAS] = Vector3(-0.35, 0.25, 0.05)
		_:
			p[CADERA] = Vector3(0, sin(_bate) * -0.04, 0)
			p[CADERA_R] = Vector3(0.18, 0, 0)
			p[ALAS] = Vector3(0.12, 0.0, 0.75)
	return p


func _doblar(delta: float) -> void:
	_bate += delta * (34.0 if movimiento == "apunta" else 17.0)
	_g[0] = Transform3D(_girar(pose[CADERA_R]), _j[0] + pose[CADERA])
	_poner("cabeza", _girar(pose[CABEZA_R]))
	var aire := sin(_bate) * pose[ALAS].z
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		_poner("oreja" + l, Basis.from_euler(Vector3(sin(_reloj * 3.0 + s) * 0.08, 0, 0)))
		_poner("ala" + l, Basis.from_euler(Vector3(0, lado * pose[ALAS].y, lado * (pose[ALAS].x + aire))))
		_poner("punta" + l, Basis.from_euler(Vector3(0, lado * pose[ALAS].y * 0.8, lado * (sin(_bate - 1.0) * pose[ALAS].z * 0.8))))
		_poner("pata" + l, Basis(Vector3.RIGHT, 0.5 + sin(_bate - 0.6) * 0.1))
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
