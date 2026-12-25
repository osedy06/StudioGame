class_name CuerpoDisfraz
extends CuerpoBicho
## El monstruo del prado. En las posturas, MANO_D y MANO_I son los giros de las mangas.
## Movimientos: reposo, ruge, anda, descubierto, huye, derrota.

const FUERA := 700 * 0.0016       ## quien va dentro está modelado por delante

var _asoma := 0.01                ## cuánto sale quien va dentro


func _rapidez() -> float:
	return 11.0


func _postura() -> PackedVector3Array:
	var p := base()
	var r := sin(_reloj * 1.8)
	p[CADERA_R] = Vector3(0, 0, r * 0.012)
	p[CABEZA_R] = Vector3(r * 0.03, sin(_reloj * 0.7) * 0.08, 0)
	p[MANO_D] = Vector3(0, 0, r * 0.04)
	p[MANO_I] = Vector3(0, 0, -r * 0.04)
	match movimiento:
		"ruge": # los brazos en alto y la boca de par en par
			var s := sin(t * 55.0) * 0.03
			p[CADERA_R] = Vector3(0.06, 0, s)
			p[CABEZA_R] = Vector3(-0.22, s, -s)
			p[BOCA] = Vector3(0.42 + s * 2.0, 0, 0)
			p[MANO_D] = Vector3(-0.7, 0, -0.95 + s * 2.0)
			p[MANO_I] = Vector3(-0.7, 0, 0.95 + s * 2.0)
		"descubierto":
			var s := sin(t * 60.0) * 0.03
			p[CADERA_R] = Vector3(-0.08, 0, s)
			p[CABEZA_R] = Vector3(0.18, s * 2.0, 0.15)
			p[MANO_D] = Vector3(-0.9, 0, 0.35)
			p[MANO_I] = Vector3(-0.9, 0, -0.35)
		"huye":
			var s := sin(t * 12.0)
			p[CADERA_R] = Vector3(0.22, 0, s * 0.16)
			p[CABEZA_R] = Vector3(-0.1, 0, -s * 0.22)
			p[MANO_D] = Vector3(-1.3, 0, -0.5 + s * 0.3)
			p[MANO_I] = Vector3(-1.3, 0, 0.5 + s * 0.3)
	return p


func _doblar(delta: float) -> void:
	_asoma = lerpf(_asoma, 1.0 if movimiento in ["descubierto", "huye"] else 0.01, 1.0 - exp(-14.0 * delta))
	_g[0] = Transform3D(Basis.IDENTITY, _j[0])
	_poner("torso", _girar(pose[CADERA_R]))
	_poner("cabeza", _girar(pose[CABEZA_R]))
	_poner("boca", Basis(Vector3.RIGHT, maxf(0.0, pose[BOCA].x)))
	for h: String in ["raton", "rota"]:
		_poner(h, Basis.from_euler(Vector3(0, sin(_reloj * 9.0) * 0.08, 0)) * Basis.from_scale(Vector3.ONE * _asoma))
		_g[_id[h]].origin -= _g[1].basis.z * FUERA
	var paso := sin(t * 12.0) if movimiento == "huye" else sin(fase * TAU) * clampf(absf(velocidad), 0.0, 1.0)
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		_poner("manga" + l, _girar(pose[MANO_D + s]))
		_poner("puno" + l, _girar(pose[MANO_D + s] * 0.35))
		_poner("pie" + l)
		_g[_id["pie" + l]].origin += Vector3(0, maxf(0.0, paso * lado) * 0.14, paso * lado * 0.12)
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
