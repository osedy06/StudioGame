class_name CuerpoLobo
extends CuerpoBicho
## El cuerpo del lobo, a cuatro patas.
## Movimientos: reposo, manso, andar, trote, aviso, carga, patina, salto, derrota.
## En las posturas, las manos son las patas de delante, los pies las de detrás, y MANO2_D es el giro de la cola.

const COLA := MANO2_D
const OREJAS := MANO2_I

var manso := false               ## anda con la cabeza gacha y el rabo entre las patas


func _rapidez() -> float:
	return {"carga": 26.0, "salto": 24.0, "trote": 22.0, "derrota": 14.0}.get(movimiento, 10.0)


func reproducir(nombre: String) -> float:
	ciclo = {"trote": 1.7, "carga": 2.6}.get(nombre, 1.0)
	return super(nombre)


func base() -> PackedVector3Array:
	if manso:
		return _manso()
	return _alerta()


func _alerta() -> PackedVector3Array:
	var p := super.base()
	var r := sin(_reloj * 2.2)
	p[CADERA] = Vector3(0, -0.02 + r * 0.004, 0)
	p[PECHO_R] = Vector3(0.02 + r * 0.01, 0, 0)
	p[CUELLO_R] = Vector3(0.12 + r * 0.02, 0, 0)
	p[CABEZA_R] = Vector3(-0.05, 0, 0)
	p[COLA] = Vector3(0.25, sin(_reloj * 1.7) * 0.15, 0)
	return p


func _manso() -> PackedVector3Array:
	var r := sin(_reloj * 2.0)
	return con(_alerta(), {CADERA: Vector3(0, -0.10, -0.02), CADERA_R: Vector3(-0.06, 0, 0), PECHO_R: Vector3(0.14, 0, 0), CUELLO_R: Vector3(0.62 + r * 0.03, 0.10, 0), CABEZA_R: Vector3(-0.18, sin(_reloj * 0.7) * 0.15, 0.06),
		COLA: Vector3(-0.45, 0, 0), OREJAS: Vector3(-0.7, 0, 0)})


func _postura() -> PackedVector3Array:
	match movimiento:
		"manso": return _manso()
		"andar": return _anda(0.21, 0.62, 0.10, 0.0)
		"trote": return _anda(0.36, 0.45, 0.16, 0.25)
		"aviso": return _aviso()
		"carga": return _galopa()
		"patina": return _patina()
		"salto": return _salto()
		"derrota": return _derrota()
	return base()


## Las patas van en diagonal: delante derecha con detrás izquierda.
func _anda(zancada: float, apoyo: float, alto: float, medio: float) -> PackedVector3Array:
	var a := pisada(fase, apoyo, zancada, alto)
	var b := pisada(fase + 0.5, apoyo, zancada, alto)
	var c := pisada(fase + medio * 0.1, apoyo, zancada, alto)
	var d := pisada(fase + 0.5 + medio * 0.1, apoyo, zancada, alto)
	var p := base()
	var bote := cos(fase * 2.0 * TAU)
	p[CADERA] += Vector3(0, -0.03 - bote * 0.02, 0)
	p[CADERA_R] += Vector3(0, sin(fase * TAU) * 0.05, sin(fase * TAU) * 0.04)
	p[PECHO_R] += Vector3(0, -sin(fase * TAU) * 0.06, 0)
	p[CUELLO_R] += Vector3(bote * 0.05, 0, 0)
	p[COLA] += Vector3(0, sin(fase * TAU) * 0.2, 0)
	p[MANO_D] = a[0]
	p[MANO_I] = b[0]
	p[PIE_D] = d[0]
	p[PIE_I] = c[0]
	return p


## Se agacha, enseña los dientes y tiembla.
func _aviso() -> PackedVector3Array:
	var k := smoothstep(0.15, 0.5, t)
	var s := sin(t * 70.0) * 0.012 * k
	return con(_alerta(), {CADERA: Vector3(s, -0.10, -0.14), CADERA_R: Vector3(0.12, 0, 0), PECHO_R: Vector3(0.10, 0, 0), CUELLO_R: Vector3(0.12, s * 3.0, 0), CABEZA_R: Vector3(-0.14, 0, 0), BOCA: Vector3(0.45 * k + s * 4.0, 0, 0),
		COLA: Vector3(1.0, 0, 0), OREJAS: Vector3(-0.8, 0, 0), MANO_D: Vector3(-0.05, 0, 0.12), MANO_I: Vector3(0.05, 0, 0.10), PIE_D: Vector3(-0.04, 0, 0.04), PIE_I: Vector3(0.04, 0, 0.04)})


func _galopa() -> PackedVector3Array:
	var s := sin(fase * TAU)
	var c := cos(fase * TAU)
	return con(_alerta(), {CADERA: Vector3(0, -0.04 + c * 0.07, 0), CADERA_R: Vector3(-s * 0.16, 0, 0), VIENTRE_R: Vector3(s * 0.22, 0, 0), PECHO_R: Vector3(s * 0.12, 0, 0), CUELLO_R: Vector3(0.38 - s * 0.10, 0, 0), CABEZA_R: Vector3(-0.38, 0, 0), BOCA: Vector3(0.6, 0, 0),
		COLA: Vector3(1.05 + s * 0.2, 0, 0), OREJAS: Vector3(-1.0, 0, 0),
		MANO_D: Vector3(0, 0.10 + c * 0.10, s * 0.46), MANO_I: Vector3(0, 0.10 + c * 0.08, sin(fase * TAU - 0.5) * 0.46), PIE_D: Vector3(0, 0.10 - c * 0.10, -s * 0.46), PIE_I: Vector3(0, 0.10 - c * 0.08, -sin(fase * TAU - 0.5) * 0.46)})


func _patina() -> PackedVector3Array:
	var j := sin(t * 15.0) * 0.03 * smoothstep(0.3, 0.5, t)
	return con(_alerta(), {CADERA: Vector3(0, -0.14, -0.12), CADERA_R: Vector3(-0.20, 0, 0), PECHO_R: Vector3(0.10 + j, 0, 0), CUELLO_R: Vector3(0.45 + j * 2.0, 0, 0), CABEZA_R: Vector3(-0.1, 0, 0.1), BOCA: Vector3(0.35 + j * 3.0, 0, 0), COLA: Vector3(0.1, 0, 0),
		MANO_D: Vector3(-0.06, 0, 0.22), MANO_I: Vector3(0.06, 0, 0.18), PIE_D: Vector3(-0.05, 0, 0.12), PIE_I: Vector3(0.05, 0, 0.16)})


func _salto() -> PackedVector3Array:
	return con(_alerta(), {CADERA_R: Vector3(-0.18, 0, 0), CUELLO_R: Vector3(0.25, 0, 0), COLA: Vector3(0.9, 0, 0), OREJAS: Vector3(-0.6, 0, 0),
		MANO_D: Vector3(0, 0.22, 0.20), MANO_I: Vector3(0, 0.20, 0.14), PIE_D: Vector3(0, 0.12, -0.22), PIE_I: Vector3(0, 0.12, -0.18)})


func _derrota() -> PackedVector3Array:
	var cae := con(_alerta(), {RAIZ: Vector3(0.25, 0.10, 0), RAIZ_R: Vector3(0, 0, -1.45), CUELLO_R: Vector3(0.3, 0, 0), CABEZA_R: Vector3(-0.1, 0, -0.2), BOCA: Vector3(0.4, 0, 0), COLA: Vector3(0.3, 0, 0),
		MANO_D: Vector3(0, 0.10, 0.20), MANO_I: Vector3(0, 0.05, 0.08), PIE_D: Vector3(0, 0.10, 0.12), PIE_I: Vector3(0, 0.05, -0.05)})
	return claves([[0.0, _alerta()], [0.35, cae, 1], [1.0, cae]], t)


func _doblar(delta: float) -> void:
	var raiz := Transform3D(_girar(pose[RAIZ_R]), pose[RAIZ])
	_g[0] = raiz * Transform3D(_girar(pose[CADERA_R]), _j[0] + pose[CADERA])
	_poner("vientre", _girar(pose[VIENTRE_R]))
	_poner("pecho", _girar(pose[PECHO_R]))
	_poner("cuello", _girar(pose[CUELLO_R]))
	_poner("cabeza", _girar(pose[CABEZA_R]))
	_poner("boca", Basis(Vector3.RIGHT, maxf(0.0, pose[BOCA].x)))
	for i in 3: # la cola sube con x y se mece con y
		_poner("cola%d" % (i + 1), Basis.from_euler(Vector3(pose[COLA].x * 0.6, pose[COLA].y * (1.0 + i * 0.5) + sin(_reloj * 2.4 - i * 0.7) * 0.05, 0)))
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		_poner("oreja" + l, Basis.from_euler(Vector3(pose[OREJAS].x * 0.8, 0, 0)))
		_poner("brazo" + l)
		_miembro("brazo" + l, "antebrazo" + l, "mano" + l, raiz * (_j[_id["mano" + l]] + pose[MANO_D + s]), raiz.basis * Vector3(0, 0, -1))
		_g[_id["mano" + l]].basis = raiz.basis * Basis(Vector3.RIGHT, clampf(pose[MANO_D + s].y * 5.0, 0.0, 0.9))
		_poner("muslo" + l)
		_miembro("muslo" + l, "pierna" + l, "pie" + l, raiz * (_j[_id["pie" + l]] + pose[PIE_D + s]), raiz.basis * Vector3(0, 0.2, 1))
		_g[_id["pie" + l]].basis = raiz.basis * Basis(Vector3.RIGHT, clampf(pose[PIE_D + s].y * 5.0, 0.0, 0.9))
	_colgar(delta)
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
