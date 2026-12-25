class_name Faena
extends Node
## Talar y picar: el gesto, la herramienta en la mano y el momento del golpe.
## Se sigue golpeando mientras se mantenga pulsada la tecla de usar. Moverse, atacar o recibir un golpe lo corta.

## Cada postura: momento, mano derecha, hacia dónde va el mango, giro del pecho, inclinación y cuánto baja la cadera.
const HACHA := [
	[0.0, Vector3(-0.30, -0.05, 0.42), Vector3(-0.55, 0.55, 0.45), -0.35, 0.05, -0.05],
	[0.34, Vector3(-0.55, 0.30, 0.10), Vector3(-0.62, 0.55, -0.50), -0.75, 0.0, -0.05],
	[0.52, Vector3(0.06, -0.12, 0.88), Vector3(0.10, -0.05, 1.0), 0.28, 0.20, -0.14],
	[0.70, Vector3(0.05, -0.14, 0.86), Vector3(0.12, -0.05, 1.0), 0.26, 0.20, -0.14],
	[1.0, Vector3(-0.30, -0.05, 0.42), Vector3(-0.55, 0.55, 0.45), -0.35, 0.05, -0.05]]
const PICO := [
	[0.0, Vector3(0.12, 0.05, 0.55), Vector3(-0.10, 0.80, 0.45), -0.05, 0.05, -0.05],
	[0.34, Vector3(0.20, 0.80, 0.05), Vector3(-0.05, 0.62, -0.75), -0.10, -0.20, -0.03],
	[0.52, Vector3(0.26, -0.22, 0.84), Vector3(0.0, -0.10, 1.0), 0.05, 0.36, -0.20],
	[0.70, Vector3(0.26, -0.18, 0.82), Vector3(0.0, -0.02, 1.0), 0.05, 0.34, -0.19],
	[1.0, Vector3(0.12, 0.05, 0.55), Vector3(-0.10, 0.80, 0.45), -0.05, 0.05, -0.05]]

## La escoba va de lado a lado, a ras de suelo. El martillo usa la postura del pico.
const ESCOBA := [
	[0.0, Vector3(-0.05, -0.28, 0.50), Vector3(-0.50, -0.80, 0.40), -0.25, 0.18, -0.05],
	[0.34, Vector3(-0.10, -0.28, 0.45), Vector3(-0.72, -0.72, 0.25), -0.42, 0.18, -0.05],
	[0.60, Vector3(0.14, -0.28, 0.55), Vector3(0.55, -0.78, 0.45), 0.30, 0.22, -0.08],
	[0.74, Vector3(0.14, -0.26, 0.55), Vector3(0.52, -0.74, 0.50), 0.28, 0.20, -0.08],
	[1.0, Vector3(-0.05, -0.28, 0.50), Vector3(-0.50, -0.80, 0.40), -0.25, 0.18, -0.05]]

var heroe: Heroe
var sigue := false                    ## las pruebas lo ponen para no soltar la tecla
var _recurso: Node3D                 ## un Recurso, o cualquier cosa con golpear() y entero()
var _que := ""
var _t := -1.0
var _pegado := false
var _otra := false
var _en_mano := 0.0                   ## lo que tarda en guardar la herramienta
var _mesh := MeshInstance3D.new()


func _ready() -> void:
	var cuerpo: CuerpoHeroe = heroe.cuerpo
	var mano := BoneAttachment3D.new()
	cuerpo._esqueleto.add_child(mano)
	mano.bone_idx = 5
	_mesh.position = Vector3(-0.065, 0, 0)
	_mesh.visible = false
	mano.add_child(_mesh)


func activa() -> bool:
	return _t >= 0.0


func empezar(r: Node3D, que: String) -> void:
	if activa():
		_otra = true
		return
	if heroe.aturdido > 0.0 or heroe.derribado > 0.0 or heroe.esquivando > 0.0 or not heroe.vivo:
		return
	_recurso = r
	_que = que
	_t = 0.0
	_pegado = false
	_otra = false
	_sacar()


func cortar() -> void:
	_t = -1.0
	_recurso = null
	_otra = false


func avanzar(delta: float, quiere_otra_cosa: bool) -> void:
	if not activa():
		if _en_mano > 0.0:
			_en_mano -= delta
			if _en_mano <= 0.0 or not heroe._golpe.is_empty() or heroe.bloqueando or heroe.esquivando > 0.0:
				_guardar()
		return
	if quiere_otra_cosa or not is_instance_valid(_recurso) or heroe.aturdido > 0.0 or heroe.derribado > 0.0 or not heroe.vivo \
			or Juego.modo != Juego.Modo.JUGANDO or heroe.global_position.distance_to(_recurso.global_position) > 3.0:
		cortar()
		return
	var a := Recursos.ajustes
	var d := _hacia()
	heroe.rumbo = lerp_angle(heroe.rumbo, atan2(d.x, d.z), 1.0 - exp(-14.0 * delta))
	_en_mano = 0.7
	_t += delta / a.golpe_tiempo
	if not _pegado and _t >= a.golpe_momento:
		_pegado = true
		var f := heroe.adelante()
		_recurso.golpear(_que, (f - f.cross(Vector3.UP) if _que == "hacha" else f).normalized())
	if _t >= 1.0:
		if (_otra or sigue or Input.is_action_pressed("hablar")) and _recurso.entero():
			_t = 0.0
			_pegado = false
			_otra = false
		else:
			cortar()


## Hacia el recurso, en llano.
func _hacia() -> Vector3:
	var d := (_recurso.global_position - heroe.global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.05 else heroe.adelante()


## El héroe se coloca a la distancia del mango.
func paso() -> Vector3:
	var d := (_recurso.global_position - heroe.global_position) * Vector3(1, 0, 1)
	var falta := d.length() - Recursos.ajustes.alcance
	return _hacia() * clampf(falta * 9.0, -2.4, 2.4) if absf(falta) > 0.04 else Vector3.ZERO


func postura(p: PackedVector3Array) -> PackedVector3Array:
	var claves: Array = HACHA if _que == "hacha" else ESCOBA if _que == "escoba" else PICO
	var i := 0
	while i < claves.size() - 2 and _t > claves[i + 1][0]:
		i += 1
	var a: Array = claves[i]
	var b: Array = claves[i + 1]
	var u := clampf((_t - a[0]) / (b[0] - a[0]), 0, 1)
	u = u * u if i == 1 else smoothstep(0.0, 1.0, u) # el golpe cae cada vez más rápido
	var mango: Vector3 = a[2].normalized().slerp(b[2].normalized(), u)
	var gira := lerpf(a[3], b[3], u)
	var dobla := lerpf(a[4], b[4], u)
	p[CuerpoHeroe.MANO_D] = a[1].lerp(b[1], u)
	p[CuerpoHeroe.HOJA] = mango
	# la izquierda agarra el mismo mango, un poco más atrás (los hombros están a 0,7 brazos)
	p[CuerpoHeroe.MANO_I] = p[CuerpoHeroe.MANO_D] + Vector3(-0.68, 0, 0) - mango * 0.22
	p[CuerpoHeroe.PECHO_R] = Vector3(dobla, gira, 0)
	p[CuerpoHeroe.CADERA_R] = Vector3(dobla * 0.3, gira * 0.35, 0)
	p[CuerpoHeroe.CABEZA_R] = Vector3(-dobla * 0.5, -gira * 0.9, 0)
	p[CuerpoHeroe.CADERA] = Vector3(0, lerpf(a[5], b[5], u), 0.03)
	p[CuerpoHeroe.PIE_I] = Vector3(0.06, 0, 0.26)
	p[CuerpoHeroe.PIE_D] = Vector3(-0.08, 0, -0.24)
	return p


## La herramienta gira en la mano para que el filo mire hacia donde va el golpe.
func _process(_delta: float) -> void:
	if not _mesh.visible:
		return
	var f := heroe.cuerpo.global_basis
	var filo := f * (Vector3(1, -0.25, 0.1) if _que == "hacha" else Vector3(0, -1, 0.05))
	var d := (_mesh.get_parent() as Node3D).global_basis.inverse() * filo
	_mesh.rotation.y = atan2(d.x, d.z)


# ---- La espada se guarda mientras se trabaja ---------------------------------------------------------------

func _sacar() -> void:
	_en_mano = 0.7
	heroe.cuerpo.trabajando = true
	_mesh.mesh = Herramienta.malla(_que, Recursos.nivel(_que) if _que in Recursos.HERRAMIENTAS else 2)
	_mesh.visible = true


func _guardar() -> void:
	_en_mano = 0.0
	heroe.cuerpo.trabajando = false
	_mesh.visible = false
