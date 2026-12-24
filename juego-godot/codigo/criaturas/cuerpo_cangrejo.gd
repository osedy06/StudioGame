class_name CuerpoCangrejo
extends CuerpoBicho
## El cuerpo del cangrejo de cristal. Anda de lado: `rumbo_paso` dice hacia dónde van las patas, visto desde él.
## Movimientos: reposo, enterrado, andar, aviso, pinza, clavada, brilla, estalla, pelado, derrota.
## En las posturas, MANO_x mueve cada pinza (x: abre hacia fuera, y: sube, z: avanza) y DEDOS cuánto se abre.

var rumbo_paso := Vector3.RIGHT
var cristal := 1.0                ## 0 sin cristales, 1 con todos


func _ready() -> void:
	ciclo = 0.7
	super()


func _rapidez() -> float:
	return {"pinza": 38.0, "andar": 14.0, "estalla": 30.0}.get(movimiento, 9.0)


func base() -> PackedVector3Array:
	var p := super()
	var r := sin(_reloj * 1.8)
	p[CADERA] = Vector3(0, r * 0.012, 0)
	p[MANO_D] = Vector3(0, r * 0.05, 0)
	p[MANO_I] = Vector3(0, -r * 0.05, 0)
	p[DEDOS] = Vector3(0.1 + r * 0.1, 0.1 - r * 0.1, 0)
	return p


func _postura() -> PackedVector3Array:
	match movimiento:
		"enterrado": return con(base(), {CADERA: Vector3(0, -0.72, 0), MANO_D: Vector3(-0.3, -0.4, 0), MANO_I: Vector3(-0.3, -0.4, 0), DEDOS: NADA})
		"andar": return con(base(), {CADERA: Vector3(0, 0.03 + absf(sin(fase * TAU)) * 0.03, 0), CADERA_R: Vector3(0, 0, sin(fase * TAU) * 0.05), MANO_D: Vector3(0.1, 0.25, 0), MANO_I: Vector3(0.1, 0.25, 0), DEDOS: Vector3(0.3, 0.3, 0)})
		"aviso": # levanta la pinza grande y la abre
			return con(base(), {CADERA: Vector3(0, 0.05, -0.12), CADERA_R: Vector3(-0.22, -0.25, 0), MANO_D: Vector3(0.35, 0.95 + sin(t * 60.0) * 0.03, 0), MANO_I: Vector3(-0.1, 0.1, 0), DEDOS: Vector3(0.75, 0.1, 0)})
		"pinza", "clavada": # la clava en el suelo y tira para sacarla
			var j := sin(t * 22.0) * 0.05 if movimiento == "clavada" else 0.0
			return con(base(), {CADERA: Vector3(j * 0.4, -0.06, 0.10), CADERA_R: Vector3(0.24 + j, 0.20, 0), MANO_D: Vector3(-0.15, -0.38, 0), MANO_I: Vector3(0.2, 0.35, 0), DEDOS: Vector3(0.0, 0.4, 0)})
		"brilla":
			var s := sin(t * 70.0) * 0.012
			return con(base(), {CADERA: Vector3(s, -0.14, 0), MANO_D: Vector3(-0.35, 0.15, 0), MANO_I: Vector3(-0.35, 0.15, 0), DEDOS: NADA})
		"estalla": return con(base(), {CADERA: Vector3(0, 0.12, 0), MANO_D: Vector3(0.5, 0.5, 0), MANO_I: Vector3(0.5, 0.5, 0), DEDOS: Vector3(0.8, 0.8, 0)})
		"derrota":
			var cae := con(base(), {CADERA: Vector3(0, -0.22, 0), CADERA_R: Vector3(0, 0, 0.35), MANO_D: Vector3(0.2, -0.3, 0), MANO_I: Vector3(0.2, -0.3, 0), DEDOS: Vector3(0.6, 0.6, 0)})
			return claves([[0.0, base()], [0.35, cae, 1], [1.0, cae]], t)
	return base()


func _doblar(_delta: float) -> void:
	_g[0] = Transform3D(_girar(pose[CADERA_R]), _j[0] + pose[CADERA])
	var baja: float = pose[CADERA].y
	var anda := 1.0 if movimiento == "andar" else 0.0
	for s in 2:
		var l := "_d" if s == 0 else "_i"
		var lado := -1.0 if s == 0 else 1.0
		var m := pose[MANO_D + s]
		_poner("ojo" + l, Basis.from_euler(Vector3(sin(_reloj * 2.3 + s) * 0.12 + (0.9 if movimiento in ["brilla", "enterrado"] else 0.0), 0, sin(_reloj * 1.7 + s * 2.0) * 0.12)))
		_poner("brazo" + l, Basis.from_euler(Vector3(-m.y * 0.7, lado * m.x, 0)))
		_poner("pinza" + l, Basis.from_euler(Vector3(-m.y * 0.6, lado * m.x * 0.4, 0)))
		_poner("dedo" + l, Basis(Vector3.RIGHT, maxf(0.0, pose[DEDOS][s]) * 0.8))
		for i in 3: # las patas: tres y tres, y se abren si el cuerpo baja
			var q := fase * TAU + PI * float((i + s) % 2)
			var paso := sin(q) * 0.35 * anda
			var alza := maxf(0.0, cos(q)) * 0.4 * anda
			_poner("pata%d%s" % [i, l], Basis.from_euler(Vector3(0, -paso * rumbo_paso.z * lado, lado * (alza - baja * 0.9 + paso * rumbo_paso.x * lado * 0.5))))
			_poner("garra%d%s" % [i, l], Basis.from_euler(Vector3(0, 0, lado * (-alza * 0.7 + baja * 0.6))))
	_poner("cristales", Basis.from_scale(Vector3.ONE * maxf(0.01, cristal)))
	for i in _g.size():
		_esqueleto.set_bone_global_pose(i, _g[i])
