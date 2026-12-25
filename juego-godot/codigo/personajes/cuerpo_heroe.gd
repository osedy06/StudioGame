class_name CuerpoHeroe
extends Node3D
## El cuerpo en 3D del héroe. No tiene animaciones grabadas: cada postura es una lista de objetivos
## (cadera, pecho, manos, hoja de la espada, pies) y los huesos se doblan para alcanzarlos.
## Mira hacia +z. Las medidas de brazos y piernas salen del modelo: con otro modelo sigue funcionando.

enum { CADERA, CADERA_R, PECHO_R, CABEZA_R, MANO_D, MANO_I, HOJA, PIE_D, PIE_I, PUNTAS, RAIZ, TOTAL }

@export var malla: MeshInstance3D
@export var capa: CapaHeroe

var pose := PackedVector3Array()
var fase := 0.0                    ## punto del paso, de 0 a 1
var _esqueleto := Skeleton3D.new()
var _j := PackedVector3Array()     ## articulaciones en reposo
var _pierna := 1.0
var _brazo := 1.0
var _t := 0.0
var _y_pie := [0.0, 0.0]
var _hunde := 0.0
var _piso_antes := [true, true]
var _caido := 0.0
var _de_pie := 1.0
var _suelto := ""
var _suelto_t := 0.0


func _ready() -> void:
	var piel: Skin = malla.skin
	var padres := [-1, 0, 1, 1, 3, 4, 1, 6, 7, 0, 9, 10, 0, 12, 13]
	for i in piel.get_bind_count():
		_j.append(-piel.get_bind_pose(i).origin)
		_esqueleto.add_bone(piel.get_bind_name(i))
		_esqueleto.set_bone_parent(i, padres[i])
	for i in _j.size():
		var o := _j[i] - (_j[padres[i]] if padres[i] >= 0 else Vector3.ZERO)
		_esqueleto.set_bone_rest(i, Transform3D(Basis.IDENTITY, o))
	add_child(_esqueleto)
	malla.reparent(_esqueleto)
	malla.transform = Transform3D.IDENTITY
	malla.skeleton = malla.get_path_to(_esqueleto)
	_pierna = _j[9].y - _j[11].y
	_brazo = absf(_j[5].x - _j[3].x) * 1.0
	pose = _quieto()
	if capa:
		capa.top_level = true
		capa.pecho = func() -> Transform3D: return global_transform * _esqueleto.get_bone_global_pose(1)
		capa.cadera = func() -> Transform3D: return global_transform * _esqueleto.get_bone_global_pose(0)


## Hace un movimiento suelto, sin héroe que lo mande: "dash", "bloquear", "golpe", "correr", "andar" o "quieto".
## Devuelve cuánto dura. Sirve para ecos y demostraciones; hay que llamar a `seguir(delta)` en cada cuadro.
func reproducir(nombre: String) -> float:
	_suelto = nombre
	_suelto_t = 0.0
	return {"dash": 0.3, "golpe": 0.3, "bloquear": 0.8}.get(nombre, 1.0)


func seguir(delta: float) -> void:
	_t += delta
	_suelto_t += delta
	var quiere := _quieto()
	match _suelto:
		"dash": if _suelto_t < 0.3: quiere = _impulso(_suelto_t / 0.3)
		"golpe": if _suelto_t < 0.3: quiere = _ataque(0, _suelto_t / 0.3)
		"bloquear": if _suelto_t < 0.8: quiere = _guardia(quiere, 0.0)
		"andar", "correr":
			var c := 1.0 if _suelto == "correr" else 0.0
			fase = fposmod(fase + delta / lerpf(0.45, 0.54, c), 1.0)
			quiere = _marcha(c)
	for i in TOTAL:
		pose[i] = pose[i].lerp(quiere[i], 1.0 - exp(-26.0 * delta))
	_doblar(delta, null)


## Cambia el aspecto entero (por ejemplo, para un eco del pasado).
func vestir(material: Material) -> void:
	malla.material_override = material
	capa.material_override = material


## Foto de la postura de ahora, para la estela del dash.
func foto() -> Mesh:
	if DisplayServer.get_name() == "headless":
		return ArrayMesh.new() # sin pantalla no hay malla que copiar
	return malla.bake_mesh_from_current_skeleton_pose()


static var _partidas := {}         ## por cada malla: el cuerpo sin espada, y la espada sola


## Separa la espada del cuerpo. En reposo cuelga de la mano derecha: hoja hacia abajo, a 78 cm del centro.
func _partir() -> void:
	if _partidas.has(_entera):
		return
	var a: Array = (_entera as ArrayMesh).surface_get_arrays(0)
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	# los puntos van de un lado al otro del cuerpo; donde vuelven a empezar, empieza la espada
	var corte := p.size() - 1
	while p[corte].x - p[corte - 1].x > -1.0:
		corte -= 1
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var cambio := t.size()
	while t[cambio - 1] >= corte:
		cambio -= 3
	var formato := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var sin_ella := a.duplicate()
	sin_ella[Mesh.ARRAY_INDEX] = t.slice(0, cambio)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sin_ella, [], {}, formato)
	m.custom_aabb = _entera.custom_aabb
	var sola := a.duplicate()
	for i in range(corte, p.size()): # el puño en el origen y la hoja hacia +z
		p[i] = Vector3(p[i].x + 0.785, p[i].z, 1.42 - p[i].y)
		n[i] = Vector3(n[i].x, n[i].z, -n[i].y)
	var suyos := t.slice(cambio)
	for i in suyos.size():
		suyos[i] -= corte
	sola[Mesh.ARRAY_VERTEX] = p.slice(corte)
	sola[Mesh.ARRAY_NORMAL] = n.slice(corte)
	sola[Mesh.ARRAY_CUSTOM0] = (a[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).slice(corte * 3)
	sola[Mesh.ARRAY_TANGENT] = null
	sola[Mesh.ARRAY_BONES] = null
	sola[Mesh.ARRAY_WEIGHTS] = null
	sola[Mesh.ARRAY_INDEX] = suyos
	var e := ArrayMesh.new()
	e.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sola, [], {}, formato)
	_partidas[_entera] = [m, e]


# ---- Dónde está la espada: en la mano, en la funda, o en manos de otro ------------------------------------------

## Cómo cuelga la funda de la cadera izquierda, desde el hueso de la cadera: el puño arriba y la punta atrás.
const FUNDA := Vector3(0.235, 0.075, 0.05)
const FUNDA_HOJA := Vector3(0.10, -0.86, -0.50)
const GESTO := 0.42                ## segundos que tarda en guardarla o sacarla sin prisa

var escudo: MeshInstance3D         ## en el antebrazo izquierdo; null si este cuerpo no lleva equipo
var _alza := 0.0                   ## 0, el escudo cuelga del brazo; 1, mira al frente
var enfundada := false
var trabajando := false:           ## tiene una herramienta en la mano
	set(v):
		trabajando = v
		_poner_espada()
var _falta := false                ## se la han quitado
var _entera: Mesh                  ## la malla de siempre, con su espada en la mano
var _funda: Node3D
var _guardada: MeshInstance3D
var _gesto := -1.0                 ## 0 a 1 mientras la mano va a la funda y vuelve
var _templada: MeshInstance3D      ## la espada de Bruno, en la mano; la vieja va en la malla del cuerpo
var con_capa := true               ## hay ropa que no la lleva
var _prendas: Node3D               ## lo que cada traje lleva cosido encima
var _visto := ""                   ## la espada y la ropa que ya están dibujadas
var _hacia := false                ## el gesto es de guardarla


## Le pone la funda y el escudo. Solo los lleva el héroe: los ecos y los vecinos usan el mismo cuerpo sin ella.
func equipar() -> void:
	_entera = malla.mesh
	_partir()
	var cadera := BoneAttachment3D.new()
	_esqueleto.add_child(cadera)
	cadera.bone_idx = 0
	_funda = Node3D.new()
	cadera.add_child(_funda)
	_funda.position = FUNDA
	_funda.basis = Basis.looking_at(FUNDA_HOJA, Vector3.RIGHT, true) # la hoja va hacia +z y de plano contra la pierna
	var cuero := MeshInstance3D.new()
	cuero.mesh = Herramienta.funda()
	_funda.add_child(cuero)
	_guardada = MeshInstance3D.new()
	_guardada.mesh = espada_suelta()
	_guardada.material_override = malla.material_override
	_funda.add_child(_guardada)
	escudo = MeshInstance3D.new()
	escudo.mesh = Herramienta.escudo()
	escudo.visible = false
	add_child(escudo)
	var mano := BoneAttachment3D.new()
	_esqueleto.add_child(mano)
	mano.bone_idx = 5
	_templada = MeshInstance3D.new()
	_templada.mesh = Herramienta.espada_templada()
	_templada.position = Vector3(-0.065, 0, 0)
	_templada.basis = Basis(Vector3.RIGHT, PI / 2) # la malla apunta a +z y en la mano la hoja va hacia -y
	mano.add_child(_templada)
	enfundar(true, true)
	aspecto()


## Pone al día la espada y la ropa si han cambiado.
func aspecto() -> void:
	var ahora: String = Partida.espada + Partida.traje + str(Partida.aspecto)
	if ahora == _visto:
		return
	_visto = ahora
	Aspecto.dar_cuerpo(self, Partida.aspecto)
	_entera = malla.mesh
	_partir()
	var templada: bool = Partida.espada == "templada"
	_guardada.mesh = espada_suelta()
	_guardada.material_override = null if templada else malla.material_override
	_poner_espada()
	if _prendas:
		_prendas.queue_free()
	_prendas = Trajes.vestir(self)


func enfundar(si: bool, ya := false) -> void:
	if ya:
		_gesto = -1.0
		if enfundada != si:
			enfundada = si
		_poner_espada()
	elif si != (_hacia if _gesto >= 0.0 else enfundada):
		_hacia = si
		_gesto = 0.0 if _gesto < 0.0 else 1.0 - _gesto


func _poner_espada() -> void:
	if not _funda:
		return
	var en_mano := not (_falta or enfundada or trabajando)
	var templada: bool = Partida.espada == "templada"
	_templada.visible = en_mano and templada
	malla.mesh = _entera if en_mano and not templada else _partidas[_entera][0]
	_guardada.visible = not _falta and (enfundada or trabajando)


## La mano cruza hasta la cadera izquierda; a mitad de camino la espada cambia de sitio.
func _al_cinto(p: PackedVector3Array, delta: float) -> PackedVector3Array:
	_gesto += delta / GESTO
	if _gesto >= 0.5 and enfundada != _hacia:
		enfundada = _hacia
		_poner_espada()
		if not _falta:
			Sonido.tocar("envaina" if _hacia else "desenvaina", 0.7)
	var k := sin(clampf(_gesto, 0, 1) * PI)
	p[MANO_D] = p[MANO_D].lerp(Vector3(0.52, -0.62, 0.34), k)
	p[HOJA] = p[HOJA].lerp(FUNDA_HOJA, k)
	p[PECHO_R] += Vector3(0.06, 0.28, 0) * k
	if _gesto >= 1.0:
		_gesto = -1.0
	return p


func sin_espada(falta: bool) -> void:
	_falta = falta
	_poner_espada()


func espada_suelta() -> Mesh:
	if Partida.espada == "templada":
		return Herramienta.espada_templada()
	_partir()
	return _partidas[_entera][1]


func sin_sombra(falta: bool) -> void:
	var s := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if falta else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	malla.cast_shadow = s
	if capa:
		capa.cast_shadow = s


func punta_espada() -> Vector3:
	var m := _esqueleto.get_bone_global_pose(5)
	return global_transform * (m * Vector3(0, -0.8, 0))


# ---------------------------------------------------------------------------------------------------------
# Posturas. Manos: desde el hombro, en largos de brazo. Pies y cadera: desde su sitio, en largos de pierna.
# ---------------------------------------------------------------------------------------------------------

func _quieto() -> PackedVector3Array:
	var p := PackedVector3Array()
	p.resize(TOTAL)
	var r := sin(_t * 2.1)
	p[CADERA] = Vector3(0, -0.025 + r * 0.006, 0)
	p[PECHO_R] = Vector3(0.03 + r * 0.02, -0.08, 0)
	p[CABEZA_R] = Vector3(-0.02 - r * 0.01, 0.10 + sin(_t * 0.6) * 0.12, 0)
	p[MANO_D] = Vector3(-0.30, -0.88 + r * 0.01, 0.16)
	p[MANO_I] = Vector3(0.28, -0.90 + r * 0.01, 0.10)
	p[HOJA] = Vector3(-0.28, -0.62, 0.72)
	p[PIE_D] = Vector3(-0.07, 0, -0.06)
	p[PIE_I] = Vector3(0.07, 0, 0.08)
	return p


## Dónde queda la mano si el brazo se balancea "sube" radianes y el codo se dobla "dobla". "fuera": lo que se separa del cuerpo.
func _brazada(fuera: float, sube: float, dobla: float) -> Vector3:
	return Vector3(fuera, -(cos(sube) + cos(sube + dobla)) * 0.5, (sin(sube) + sin(sube + dobla)) * 0.5)


## Un pie: apoyado retrocede a la velocidad del suelo; en el aire adelanta. Devuelve posición y giro de la punta.
func _pisada(u: float, apoyo: float, zancada: float, alto: float) -> Array:
	u = fposmod(u, 1.0)
	if u < apoyo:
		var k := u / apoyo
		return [Vector3(0, 0.0, lerpf(zancada, -zancada, k)), lerpf(-0.25, 0.0, minf(1.0, k * 5.0)) + maxf(0.0, k - 0.65) * 1.7]
	var k := (u - apoyo) / (1.0 - apoyo)
	var s := smoothstep(0.0, 1.0, k)
	return [Vector3(0, sin(k * PI) * alto * (1.25 - k * 0.5), lerpf(-zancada, zancada, s)), lerpf(0.6, -0.3, s)]


func _marcha(corre: float) -> PackedVector3Array:
	var apoyo := lerpf(0.6, 0.36, corre)
	var z := lerpf(0.48, 0.64, corre)
	var alto := lerpf(0.16, 0.42, corre)
	var p := _quieto()
	var d := _pisada(fase, apoyo, z, alto)
	var i := _pisada(fase + 0.5, apoyo, z, alto)
	p[PIE_D] = d[0]
	p[PIE_I] = i[0]
	p[PUNTAS] = Vector3(d[1], i[1], 0)
	var s := sin((fase + 0.02) * TAU + PI / 2.0 * (1.0 - corre * 0.2)) # +1 con el pie derecho delante
	var bote := cos(fase * 2.0 * TAU)
	p[CADERA] = Vector3(sin(fase * TAU) * -0.02, lerpf(-0.045, -0.10, corre) - bote * lerpf(0.018, 0.05, corre), 0)
	p[CADERA_R] = Vector3(lerpf(0.04, 0.14, corre), s * lerpf(0.10, 0.2, corre), 0)
	p[PECHO_R] = Vector3(lerpf(0.05, 0.22, corre), -s * lerpf(0.18, 0.28, corre), 0)
	p[CABEZA_R] = Vector3(lerpf(-0.04, -0.26, corre), s * lerpf(0.1, 0.22, corre), 0)
	# el brazo de la espada se mueve poco y firme; el libre bombea con el codo doblado
	p[MANO_D] = _brazada(-0.20, lerpf(0.05, -0.30, corre) - s * lerpf(0.30, 0.34, corre), lerpf(0.30, 1.05, corre) - s * 0.12 * corre)
	p[MANO_I] = _brazada(lerpf(0.20, 0.10, corre), lerpf(0.02, -0.22, corre) + s * lerpf(0.36, 0.62, corre), lerpf(0.28, 1.45, corre) + s * 0.22 * corre)
	if enfundada: # con la mano libre, los dos brazos bombean igual
		p[MANO_D] = _brazada(-lerpf(0.20, 0.10, corre), lerpf(0.02, -0.22, corre) - s * lerpf(0.36, 0.62, corre), lerpf(0.28, 1.45, corre) - s * 0.22 * corre)
	p[HOJA] = Vector3(-0.30, -0.5, 0.8).slerp(Vector3(-0.42, -0.62, -0.66).normalized(), corre)
	return p


## Tres golpes: de derecha a izquierda, de vuelta y por encima de la cabeza.
func _ataque(combo: int, k: float) -> PackedVector3Array:
	var p := _quieto()
	var claves: Array = [
		[[0.0, Vector3(-0.72, 0.30, -0.25), Vector3(-0.55, 0.65, -0.55), -0.85, 0.0], [0.33, Vector3(0.10, 0.02, 0.98), Vector3(0.05, 0.05, 1), 0.05, 0.12], [0.6, Vector3(0.80, -0.15, 0.40), Vector3(0.95, -0.15, -0.25), 0.75, 0.1], [1.0, Vector3(0.72, -0.28, 0.42), Vector3(0.9, -0.35, -0.2), 0.6, 0.05]],
		[[0.0, Vector3(0.80, 0.05, 0.35), Vector3(0.9, 0.3, -0.35), 0.85, 0.0], [0.33, Vector3(0.10, 0.06, 0.98), Vector3(-0.05, 0.1, 1), 0.0, 0.1], [0.6, Vector3(-0.85, 0.10, 0.30), Vector3(-0.95, 0.15, -0.3), -0.8, 0.05], [1.0, Vector3(-0.75, -0.10, 0.30), Vector3(-0.85, -0.1, -0.2), -0.6, 0.05]],
		[[0.0, Vector3(0.05, 0.92, -0.25), Vector3(0.0, 0.35, -0.95), -0.25, -0.22], [0.33, Vector3(0.25, 0.42, 0.88), Vector3(0.0, 0.5, 0.85), 0.05, 0.15], [0.6, Vector3(0.25, -0.50, 0.75), Vector3(0.05, -0.55, 0.85), 0.2, 0.5], [1.0, Vector3(0.18, -0.55, 0.68), Vector3(0.05, -0.5, 0.85), 0.15, 0.42]],
	][combo]
	var i := 0
	while i < claves.size() - 2 and k > claves[i + 1][0]:
		i += 1
	var a: Array = claves[i]
	var b: Array = claves[i + 1]
	var u := smoothstep(0.0, 1.0, clampf((k - a[0]) / (b[0] - a[0]), 0, 1))
	p[MANO_D] = a[1].lerp(b[1], u)
	p[HOJA] = a[2].slerp(b[2], u) if a[2].cross(b[2]).length() > 0.05 else a[2].lerp(b[2], u)
	var gira: float = lerpf(a[3], b[3], u)
	var dobla: float = lerpf(a[4], b[4], u)
	p[PECHO_R] = Vector3(dobla, gira, 0)
	p[CADERA_R] = Vector3(dobla * 0.35, gira * 0.4, 0)
	p[CABEZA_R] = Vector3(-dobla * 0.8, -gira * 0.9, 0)
	p[MANO_I] = p[MANO_D] + Vector3(-0.42, -0.06, -0.04) if combo == 2 else Vector3(0.5, -0.45, -0.35 + gira * 0.3)
	var avanza := smoothstep(0.05, 0.4, k)
	p[CADERA] = Vector3(0, lerpf(-0.06, -0.17 if combo < 2 else -0.26, avanza), 0.05)
	var delante := Vector3(0.04, sin(clampf(k / 0.35, 0, 1) * PI) * 0.12, lerpf(0.05, 0.52, avanza))
	var detras := Vector3(-0.05, 0, lerpf(-0.1, -0.48, avanza))
	p[PIE_I] = delante if combo != 1 else Vector3(0.05, 0, detras.z)
	p[PIE_D] = detras if combo != 1 else Vector3(-0.04, delante.y, delante.z)
	p[PUNTAS] = Vector3(0.45, 0, 0) * avanza if combo != 1 else Vector3(0, 0.45, 0) * avanza
	return p


func _guardia(paso: PackedVector3Array, anda: float) -> PackedVector3Array:
	var p := paso.duplicate() if anda > 0.1 else _quieto()
	p[CADERA] += Vector3(0, -0.12, 0)
	p[PECHO_R] = Vector3(0.12, 0.22, 0)
	p[CABEZA_R] = Vector3(-0.02, -0.2, 0)
	p[MANO_D] = Vector3(0.02, 0.10, 0.66)
	p[MANO_I] = Vector3(0.10, 0.22, 0.72)
	p[HOJA] = Vector3(0.93, 0.34, 0.10)
	if escudo and escudo.visible: # el escudo delante y la espada lista detrás
		p[PECHO_R] = Vector3(0.14, -0.35, 0)
		p[CABEZA_R] = Vector3(-0.04, 0.33, 0)
		p[MANO_I] = Vector3(-0.42, 0.02, 0.62)
		p[MANO_D] = Vector3(-0.42, -0.42, -0.05)
		p[HOJA] = Vector3(0.15, 0.42, 0.90)
	if anda <= 0.1:
		p[PIE_D] = Vector3(-0.08, 0, -0.30)
		p[PIE_I] = Vector3(0.06, 0, 0.26)
	return p


func _impulso(k: float) -> PackedVector3Array:
	var p := _quieto()
	var f := sin(clampf(k * 1.15, 0, 1) * PI)
	p[RAIZ] = Vector3(0.30 + f * 0.42, 0.02, 0)
	p[CADERA] = Vector3(0, -0.24, 0)
	p[PECHO_R] = Vector3(0.18, 0.35, 0)
	p[CABEZA_R] = Vector3(-0.72, -0.3, 0)
	p[MANO_D] = Vector3(-0.42, -0.30, -0.72)
	p[MANO_I] = Vector3(0.22, 0.02, 0.62)
	p[HOJA] = Vector3(-0.18, 0.05, -1)
	p[PIE_I] = Vector3(0.0, 0.18, 0.42)
	p[PIE_D] = Vector3(0.0, 0.14 + f * 0.1, -0.72)
	p[PUNTAS] = Vector3(0.95, -0.15, 0)
	return p


## En el aire: al subir recoge las piernas y abre los brazos; al bajar los alza y busca el suelo con los pies.
func _aire(sube: float, corre: float) -> PackedVector3Array:
	var p := _quieto()
	var s := smoothstep(-0.5, 0.6, sube)
	p[RAIZ] = Vector3(lerpf(0.02, 0.16, s) + corre * 0.08, 0, 0)
	p[CADERA] = Vector3(0, 0.02, 0)
	p[PECHO_R] = Vector3(lerpf(0.02, 0.22, s), 0.12, 0)
	p[CABEZA_R] = Vector3(lerpf(0.24, -0.22, s), -0.1, 0)
	p[MANO_D] = Vector3(-0.72, -0.35, -0.30).lerp(Vector3(-0.52, -0.30, 0.42), s)
	p[MANO_I] = Vector3(0.86, 0.12, 0.05).lerp(Vector3(0.42, 0.35, 0.55), s)
	p[HOJA] = Vector3(-0.55, -0.35, -0.75)
	p[PIE_I] = Vector3(0.05, 0.10, 0.26).lerp(Vector3(0.03, 0.52, 0.42), s)
	p[PIE_D] = Vector3(-0.05, 0.16, -0.16).lerp(Vector3(-0.03, 0.26, -0.44), s)
	p[PUNTAS] = Vector3(0.55, 0.2, 0).lerp(Vector3(0.95, 0.35, 0), s)
	return p


func _ovillo() -> PackedVector3Array:
	var p := _quieto()
	p[CADERA] = Vector3(0, 0.1, 0)
	p[PECHO_R] = Vector3(0.75, 0, 0)
	p[CABEZA_R] = Vector3(0.4, 0, 0)
	p[MANO_D] = Vector3(-0.12, -0.62, 0.55)
	p[MANO_I] = Vector3(0.12, -0.62, 0.55)
	p[HOJA] = Vector3(-0.4, -0.3, -0.8)
	p[PIE_D] = Vector3(-0.02, 0.62, 0.26)
	p[PIE_I] = Vector3(0.02, 0.66, 0.32)
	p[PUNTAS] = Vector3(0.7, 0.7, 0)
	return p


func _dolor(k: float) -> PackedVector3Array:
	var p := _quieto()
	var f := 1.0 - k
	p[PECHO_R] = Vector3(-0.42 * f, 0.35 * f, 0.12 * f)
	p[CADERA_R] = Vector3(-0.12 * f, 0, 0)
	p[CABEZA_R] = Vector3(-0.35 * f, -0.2 * f, 0)
	p[CADERA] = Vector3(0, -0.12, -0.12 * f)
	p[MANO_D] = Vector3(-0.72, -0.45, 0.30)
	p[MANO_I] = Vector3(0.68, -0.30, 0.42)
	p[HOJA] = Vector3(-0.75, -0.2, 0.6)
	p[PIE_D] = Vector3(-0.08, 0, -0.42)
	p[PIE_I] = Vector3(0.05, 0.05 * f, 0.18)
	return p


## k: 0 de pie, 1 tendido boca arriba.
func _tendido(k: float) -> PackedVector3Array:
	var p := _dolor(0.2)
	var s := smoothstep(0.0, 1.0, k)
	p[RAIZ] = Vector3(-1.52 * s, 0.13 * s, 0)
	p[CADERA] = Vector3(0, -0.12 * (1.0 - s), 0)
	p[PECHO_R] = Vector3(-0.42 * (1.0 - s), 0, 0)
	p[CABEZA_R] = Vector3(-0.2 * (1.0 - s), 0.45 * s, 0)
	p[MANO_D] = Vector3(-0.92, -0.25, -0.05)
	p[MANO_I] = Vector3(0.80, -0.50, -0.05)
	p[HOJA] = Vector3(-0.9, 0.35, -0.05)
	p[PIE_D] = Vector3(-0.12, 0.02, 0.05)
	p[PIE_I] = Vector3(0.10, 0.16, 0.22 * s)
	p[PUNTAS] = Vector3(0.35, 0.2, 0) * s
	return p


## Levantarse: se sienta, pone una rodilla y se apoya en la espada.
func _levantarse(k: float) -> PackedVector3Array:
	var rodilla := _quieto()
	rodilla[CADERA] = Vector3(0, -0.46, 0)
	rodilla[CADERA_R] = Vector3(0.2, 0, 0)
	rodilla[PECHO_R] = Vector3(0.4, -0.1, 0)
	rodilla[CABEZA_R] = Vector3(-0.35, 0, 0)
	rodilla[PIE_I] = Vector3(0.04, 0, 0.34)
	rodilla[PIE_D] = Vector3(-0.04, 0.04, -0.52)
	rodilla[PUNTAS] = Vector3(0.9, 0, 0)
	rodilla[MANO_D] = Vector3(-0.15, -0.30, 0.62)
	rodilla[HOJA] = Vector3(0.3, -0.5, 0.81) # la punta se apoya en el suelo, sin clavarse
	rodilla[MANO_I] = Vector3(-0.02, -0.52, 0.55)
	if k < 0.5:
		return _mezcla(_tendido(1.0), rodilla, smoothstep(0.0, 1.0, k * 2.0))
	return _mezcla(rodilla, _quieto(), smoothstep(0.0, 1.0, k * 2.0 - 1.0))


func _mezcla(a: PackedVector3Array, b: PackedVector3Array, k: float) -> PackedVector3Array:
	var p := a.duplicate()
	for i in p.size():
		p[i] = a[i].lerp(b[i], k)
	return p


# ---------------------------------------------------------------------------------------------------------
# Cada cuadro
# ---------------------------------------------------------------------------------------------------------

## Elige la postura según lo que hace el héroe y mueve los huesos.
func animar(delta: float, h: Heroe) -> void:
	_t += delta
	var plano := Vector2(h.velocity.x, h.velocity.z).length()
	var corre := clampf((plano - h.ajustes.velocidad) / maxf(0.1, h.ajustes.velocidad_correr - h.ajustes.velocidad), 0, 1)
	var marcha := _quieto()
	if h.andando():
		# la fase avanza lo que avanza el suelo: los pies no patinan
		var ciclo := 2.0 * lerpf(0.48, 0.64, corre) * _pierna / lerpf(0.6, 0.36, corre)
		fase = fposmod(fase + plano * delta / ciclo * (-1.0 if h.andar_atras() else 1.0), 1.0)
		marcha = _marcha(corre)
	if h.sigilo: # agachado, con el pecho adelantado y la vista al frente
		marcha[CADERA] += Vector3(0, -0.17, 0)
		marcha[PECHO_R] += Vector3(0.34, 0, 0)
		marcha[CABEZA_R] += Vector3(-0.30, 0, 0)
	var quiere := marcha
	var rapidez := 13.0
	_caido = move_toward(_caido, 0.0 if h.vivo and h.derribado <= 0.0 else 1.0, delta * (3.4 if not h.vivo or h.derribado > 0.0 else 99.0))
	if _caido > 0.0:
		_de_pie = 0.0
		quiere = _tendido(_caido)
		rapidez = 26.0
	elif _de_pie < 1.0:
		_de_pie = minf(1.0, _de_pie + delta / 0.55)
		quiere = _levantarse(_de_pie)
		rapidez = 22.0
	elif h.esquivando > 0.0:
		quiere = _impulso(1.0 - h.esquivando / h.ajustes.esquiva_tiempo)
		rapidez = 32.0
	elif h.parando > 0.0: # aguanta el golpe: la espada cede y vuelve
		quiere = _guardia(_quieto(), 0.0)
		var cede := clampf(h.parando / 0.24, 0, 1)
		quiere[MANO_D] += Vector3(-0.04, 0.02, -0.34) * cede
		quiere[MANO_I] += Vector3(-0.02, 0.02, -0.34) * cede
		quiere[PECHO_R] += Vector3(-0.30, 0.10, 0) * cede
		quiere[CADERA] += Vector3(0, -0.07, -0.10) * cede
		rapidez = 38.0
	elif h.aturdido > 0.0:
		quiere = _dolor(clampf(1.0 - h.aturdido / h.ajustes.aturdido, 0, 1))
		rapidez = 26.0
	elif h.golpe_k() >= 0.0:
		quiere = _ataque(h.combo(), h.golpe_k())
		rapidez = 42.0
	elif h.carga > 0.0: # la espada sube y espera arriba
		quiere = _ataque(2, 0.0)
		quiere[MANO_D] += Vector3(0, 0, sin(_t * 45.0) * 0.015 * h.carga)
		quiere[CADERA] += Vector3(0, -0.10 * h.carga, 0)
		rapidez = 14.0
	elif h.faena.activa():
		quiere = h.faena.postura(_quieto())
		rapidez = 30.0
	elif h.voltereta >= 0.0:
		quiere = _ovillo()
		rapidez = 30.0
	elif h.en_el_aire():
		quiere = _aire(h.velocity.y / h.ajustes.salto, corre)
		rapidez = 20.0
	elif h.cayendo() > 0.0 and not h.bloqueando:
		quiere = marcha
		quiere[CADERA] += Vector3(0, -0.2 * h.cayendo(), 0)
		quiere[PECHO_R] += Vector3(0.22 * h.cayendo(), 0, 0)
		rapidez = 26.0
	elif h.bloqueando:
		quiere = _guardia(marcha, 1.0 if h.andando() else 0.0)
		rapidez = 26.0
	elif h.intento > 0.0: # aún no sabe: levanta la espada a medias y se le cae
		quiere = _mezcla(marcha, _guardia(marcha, 1.0), sin(clampf(h.intento / 0.4, 0, 1) * PI) * 0.6)
		rapidez = 20.0
	elif _gesto >= 0.0:
		quiere = _al_cinto(quiere, delta)
		rapidez = 24.0
	var k := 1.0 - exp(-rapidez * delta)
	for i in TOTAL:
		pose[i] = pose[i].lerp(quiere[i], k)
	var recta := pose[RAIZ].x
	if h.voltereta >= 0.0: # la vuelta entera, sin que la mezcla la deshaga
		pose[RAIZ].x = maxf(0.02, smoothstep(0.0, 1.0, h.voltereta) * TAU)
	_doblar(delta, h)
	pose[RAIZ].x = recta


func _suelo_bajo(p: Vector3, y: float) -> float:
	var s := Juego.suelo_en(p.x, p.z, y + 0.55, Capas.SUELO | Capas.ROMPIBLE)
	return clampf(s - y, -0.45, 0.45)


func _doblar(delta: float, h: Heroe) -> void:
	var raiz := Transform3D(Basis.from_euler(Vector3(pose[RAIZ].x, 0, pose[RAIZ].z)), Vector3(0, pose[RAIZ].y, 0))
	if pose[RAIZ].x > 0.0: # al inclinarse hacia delante gira por la cadera, no por los pies
		var eje := Vector3(0, _j[0].y * 0.6, 0)
		raiz.origin += eje - raiz.basis * eje
	var de_pie := clampf(1.0 - absf(pose[RAIZ].x) * 3.0, 0.0, 1.0) if not h or h.is_on_floor() else 0.0
	# pies sobre el terreno
	var tobillos := [Vector3.ZERO, Vector3.ZERO]
	var baja := 0.0
	for s in 2:
		var o: Vector3 = pose[PIE_D + s] * _pierna
		var p := Vector3(_j[11 + s * 3].x, 0, _j[11 + s * 3].z) + o
		var pide := _suelo_bajo(global_transform * p, global_position.y) * de_pie
		_y_pie[s] = lerpf(_y_pie[s], pide, 1.0 - exp(-20.0 * delta))
		baja = minf(baja, _y_pie[s])
		tobillos[s] = raiz * (p + Vector3(0, _y_pie[s] + _j[11 + s * 3].y + sin(maxf(0.0, pose[PUNTAS][s])) * 0.12, 0))
		var pisa: bool = pose[PIE_D + s].y < 0.03
		if pisa and not _piso_antes[s] and h and h.andando():
			h.pisa(global_transform * (p + Vector3(0, _y_pie[s], 0)))
		_piso_antes[s] = pisa
	_hunde = lerpf(_hunde, baja, 1.0 - exp(-14.0 * delta))
	var g: Array[Transform3D] = []
	g.resize(15)
	g[0] = raiz * Transform3D(Basis.from_euler(pose[CADERA_R]), _j[0] + pose[CADERA] * _pierna + Vector3(0, _hunde, 0))
	g[1] = g[0] * Transform3D(Basis.from_euler(pose[PECHO_R]), _j[1] - _j[0])
	g[2] = g[1] * Transform3D(Basis.from_euler(pose[CABEZA_R]), _j[2] - _j[1])
	for s in 2:
		var lado := -1.0 if s == 0 else 1.0
		var b := 3 + s * 3
		var hombro := g[1] * (_j[b] - _j[1])
		var meta := hombro + g[1].basis * (pose[MANO_D + s] * _brazo)
		if s == 0 and pose[MANO_D].z > 0.4: # al estirar el brazo el hombro acompaña
			hombro += g[1].basis * Vector3(0, 0, 0.05) * _brazo
		# el codo dobla siempre por detrás del brazo, esté la mano donde esté: así nunca se abre ni salta
		var va: Vector3 = pose[MANO_D + s].normalized()
		var codo := g[1].basis * (Vector3(lado * 0.22, -va.z, va.y) + Vector3(0, -0.35, -0.25) * absf(va.x))
		_miembro(g, b, hombro, meta, codo, Vector3(lado, 0, 0), Vector3(0, 0, -1))
		var c := 9 + s * 3
		var cadera := g[0] * (_j[c] - _j[0])
		_miembro(g, c, cadera, tobillos[s], raiz.basis * Vector3(lado * 0.12, 0.1, 1), Vector3(0, -1, 0), Vector3(0, 0, 1))
		g[c + 2].basis = raiz.basis * Basis.from_euler(Vector3(pose[PUNTAS][s], lado * 0.16, 0))
	# la mano derecha gira para que la hoja mire donde toca
	var hoja := pose[HOJA].normalized()
	hoja = (raiz.basis * hoja).normalized()
	var brazo := (g[5].origin - g[4].origin).normalized()
	brazo = (brazo - hoja * brazo.dot(hoja))
	brazo = brazo.normalized() if brazo.length() > 0.02 else hoja.cross(Vector3.RIGHT).normalized()
	if not enfundada or trabajando:
		g[5].basis = _marco(hoja, brazo) * _marco(Vector3(0, -1, 0), Vector3(-1, 0, 0)).transposed()
	for i in 15:
		_esqueleto.set_bone_global_pose(i, g[i])
	if escudo and escudo.visible:
		_alza = move_toward(_alza, 1.0 if h and (h.bloqueando or h.parando > 0.0) else 0.0, delta * 7.0)
		var va := (g[8].origin - g[7].origin).normalized()
		var cara := raiz.basis * Vector3(1, 0, 0.15).lerp(Vector3(0, 0.05, 1), _alza)
		cara = (cara - va * cara.dot(va)).normalized()
		escudo.transform = Transform3D(Basis(va.cross(cara), va, cara), g[7].origin.lerp(g[8].origin, 0.6) + cara * 0.075)


func _marco(a: Vector3, b: Vector3) -> Basis:
	return Basis(a, b, a.cross(b))


## Dos huesos que llegan a un punto (cinemática inversa). "polo": hacia dónde apunta el codo o la rodilla.
func _miembro(g: Array[Transform3D], i: int, desde: Vector3, hasta: Vector3, polo: Vector3, eje: Vector3, polo_reposo: Vector3) -> void:
	var a := _j[i].distance_to(_j[i + 1])
	var b := _j[i + 1].distance_to(_j[i + 2])
	var d := hasta - desde
	var L := clampf(d.length(), 0.06, (a + b) * 0.998)
	d = d.normalized()
	var ca := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1, 1)
	var pl := (polo - d * polo.dot(d)).normalized()
	var medio := desde + d * a * ca + pl * a * sqrt(1.0 - ca * ca)
	var fin := desde + d * L
	var reposo := _marco(eje, polo_reposo).transposed()
	for n in 2:
		var u := (medio - desde).normalized() if n == 0 else (fin - medio).normalized()
		var v := (pl - u * pl.dot(u)).normalized()
		g[i + n] = Transform3D(_marco(u, v) * reposo, desde if n == 0 else medio)
	g[i + 2] = Transform3D(g[i + 1].basis, fin)
