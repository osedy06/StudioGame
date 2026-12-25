@tool
class_name Vecino
extends Figura
## Un vecino del pueblo. Al acercarse se puede hablar con él; si empieza una pelea, corre a la casa más cercana o lejos del peligro.

@export var nombre := "Vecino"
## Si tiene id, habla con las palabras de dialogos.gd y su conversación se abre en grande.
@export var id := ""
## Metros que se aleja paseando de su sitio.
@export var paseo := 0.0
## Cuerpo en 3D (uno de CuerpoVecino.MANERAS). Sin él, se ve su dibujo.
@export var modelo := ""
## De noche se mete en casa.
@export var duerme := false
@export_multiline var frases: PackedStringArray = []
## Hacia dónde huye, respecto a donde está (solo en la sala suelta de la plaza).
@export var refugio := Vector3(0, 0, -2)

const CERCA := 1.9             ## a esta distancia se para quien viene a hablarte

## Está aquí solo mientras atacan su casa: vive en otra zona.
var prestado := false
## No huye: se queda en su puesto aunque haya pelea.
var valiente := false

## Dónde golpea si es herrero (en el mundo). Sin él, no trabaja.
var yunque := Vector3.INF

## Mientras atacan su casa: la puerta por la que sale y el sitio desde el que toca la campanilla (en el mundo).
var auxilio := []
var _toca := false             ## ya está junto a la campana
var _pide := 0.0               ## segundos que lleva pidiendo ayuda

var _siguiente := 0
var _casa := Vector3.ZERO
var _huye := false
var _puerta := false           ## huye hacia la puerta de una casa
var _corrido := 0.0            ## metros que lleva huyendo
var _t := 0.0
var _meta := Vector3.INF
var _espera := 2.0
var _figura: CuerpoVecino
var _rumbo := 0.0
var _antes := Vector3.ZERO
var _globo: Label3D
var _globo_t := 0.0
var _grita := false
var _calla := 3.0              ## segundos hasta que vuelva a decir algo al verte pasar
var _va := false               ## anda hacia el héroe para hablarle
var _llego := false            ## ya está a tu lado
var _mira_en := 1.0
var _vuelve := false           ## vuelve a su sitio por donde vino
var _rastro: Array[Vector3] = []
var _aguanta := 0.0            ## segundos que le quedan de ir detrás, o de esperar a que le hables
static var _turno := 20.0      ## segundos hasta que otro vecino pueda buscar al héroe: de uno en uno
var _escucha: Heroe            ## el héroe al que ya está atento


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_casa = position
	_antes = position
	if modelo != "":
		_figura = CuerpoVecino.nuevo(modelo)
		add_child(_figura)
		_figura.seguir(0.05) # de pie desde el principio, aunque se le vea de lejos
		_malla.visible = false
	add_to_group(&"vecinos")
	add_to_group(&"reponibles")
	Juego.pelea_empezada.connect(func() -> void:
		if not _huye:
			_huye = true
			_va = false
			_vuelve = false
			_rastro.clear()
			_meta = Vector3.INF
			_espera = 0.0
			_corrido = 0.0)
	if id != "":
		Memoria.enterarse()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if duerme and not _huye:
		visible = not Ambiente.es_de_noche()
	if not auxilio.is_empty():
		_pedir_auxilio(delta)
	elif _huye and visible and Juego.zona is ZonaMapa:
		if not valiente:
			_huir(delta)
	elif _huye and visible:
		position = position.move_toward(_casa + refugio, delta * 4.5)
		_malla.position.y = absf(sin(_t * 13.0)) * 0.12
		if position.distance_to(_casa + refugio) < 0.05:
			visible = false
	elif _va or _vuelve:
		_buscar(delta)
	elif paseo > 0.0 and _pasear(delta):
		_malla.position.y = absf(sin(_t * 8.0)) * 0.06
	else:
		_malla.position.y = 0.0
		_malla.scale.y = 1.0 + sin(_t * 2.4 + _casa.x) * 0.012
	if _figura and visible:
		_mover_cuerpo(delta)
	if id != "":
		_atender(delta)


## Saluda a quien pasa, y se aparta si alguien saca la espada a su lado.
func _atender(delta: float) -> void:
	if _globo and _globo_t > 0.0:
		_globo_t -= delta
		_globo.modulate.a = clampf(_globo_t * 3.0, 0.0, 1.0)
		_globo.outline_modulate.a = _globo.modulate.a
		_globo.visible = _globo_t > 0.0 and visible and (not _huye or _grita)
	_calla -= delta
	if not Juego.en_mundo or not is_instance_valid(Juego.heroe) or _huye or not visible:
		return
	if _escucha != Juego.heroe:
		_escucha = Juego.heroe
		_escucha.empieza_golpe.connect(_ve_espada)
	if _quiza_busca(delta):
		return
	if _calla <= 0.0 and not _va and Juego.modo == Juego.Modo.JUGANDO and Juego.heroe.global_position.distance_to(global_position) < 4.2:
		_calla = 75.0
		_decir_al_aire(Memoria.al_pasar(id))
		if _figura:
			_figura.saludar()


## Si le apetece, llama al héroe y, si es de los que se mueven, va hacia él.
func _quiza_busca(delta: float) -> bool:
	if Juego.modo != Juego.Modo.JUGANDO or not Caracter.GENIO.has(id):
		return false
	_mira_en -= delta
	if _mira_en > 0.0 or _va or _vuelve or not Juego.zona is ZonaMapa:
		return false
	_mira_en = 0.5
	if Partida.tiempo < _turno and Partida.tiempo > _turno - 200.0: # si se ha cargado otra partida, el turno viejo no vale
		return false
	var g: Dictionary = Caracter.GENIO[id]
	var d := Juego.heroe.global_position.distance_to(global_position)
	if d > g.ve or not Memoria.quiere_hablar(id) or not puede_buscar():
		return false
	buscar(Memoria.llamar(id))
	return true


## ¿Puede ir ahora a por el héroe? No en plena pelea ni ataque, ni si hay algo en medio.
func puede_buscar() -> bool:
	if not visible or _huye or _va or _vuelve or Juego.en_pelea() or not Asaltos.al_dia().activo.is_empty() or not is_instance_valid(Juego.heroe):
		return false
	return Caracter.GENIO[id].viene <= 0.0 or cabe(global_position, Juego.heroe.global_position)


## Llama al héroe con este texto y, si es de los que se mueven, va hacia él. Antes, preguntar puede_buscar().
func buscar(texto: String) -> void:
	_turno = Partida.tiempo + 75.0
	_calla = 75.0
	_decir_al_aire(texto)
	if _figura:
		_figura.saludar()
	if Caracter.GENIO[id].viene > 0.0:
		_va = true
		_llego = false
		_aguanta = 9.0
		_rastro = [position if paseo > 0.0 else _casa] # quien no pasea vuelve justo a su puesto


## Va hacia el héroe mientras pueda ir en línea recta y no se aleje de más; llega, espera un poco por si le hablan y se vuelve.
func _buscar(delta: float) -> void:
	var g: Dictionary = Caracter.GENIO[id]
	_aguanta -= delta
	if _va:
		var h := Juego.heroe.global_position if is_instance_valid(Juego.heroe) else position
		var d := Vector2(h.x - position.x, h.z - position.z).length()
		if _aguanta <= 0.0 or d > g.ve + 3.0 or Juego.en_pelea():
			_va = false
			_vuelve = true
			return
		if d <= CERCA:
			if not _llego:
				_llego = true
				_aguanta = 7.0
			return
		var sigue := position.move_toward(Vector3(h.x, position.y, h.z), delta * float(g.anda))
		if _llego and d < CERCA + 0.8:
			return
		if sigue.distance_to(_casa) > g.viene + paseo or not cabe(position, position + (h - position).normalized() * 0.5):
			_aguanta = minf(_aguanta, 3.0) # hasta aquí llega: espera un momento, mirándote
			return
		position = sigue
		if position.distance_to(_rastro[-1]) > 0.8:
			_rastro.append(position)
		return
	_llego = false
	if _rastro.is_empty():
		_vuelve = false
		_espera = Juego.uno_de(1.5, 4.0)
		_meta = Vector3.INF
		return
	position = position.move_toward(_rastro[-1], delta * minf(float(g.anda), 1.4))
	if position.distance_to(_rastro[-1]) < 0.05:
		_rastro.pop_back()


func _ve_espada() -> void:
	if not visible or _huye or Juego.en_pelea() or Juego.heroe.global_position.distance_to(global_position) > 2.6:
		return
	Memoria.apuntar(id, "espada")
	if _globo_t <= 0.0:
		_calla = 30.0
		_decir_al_aire(Charlas.SE_ASUSTA[Juego.azar.randi() % Charlas.SE_ASUSTA.size()])
		if _figura:
			_figura.asustar()


func _decir_al_aire(texto: String, aunque_huya := false) -> void:
	if texto == "":
		return
	if not _globo:
		_globo = Label3D.new()
		_globo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_globo.no_depth_test = true
		_globo.render_priority = 10
		_globo.outline_render_priority = 9
		_globo.font_size = 44
		_globo.outline_size = 16
		_globo.pixel_size = 0.0055
		_globo.modulate = Color(1, 0.95, 0.84)
		_globo.outline_modulate = Color(0.09, 0.05, 0.08)
		add_child(_globo)
	_globo.position.y = alto + 0.42
	_globo.text = Aspecto.concordar(texto)
	_globo_t = 3.2
	_grita = aunque_huya


## Anda hacia donde va; parado mira al sur, y si el héroe se acerca se vuelve hacia él.
func _mover_cuerpo(delta: float) -> void:
	var paso := (position - _antes) * Vector3(1, 0, 1)
	_antes = position
	var v := paso.length() / maxf(delta, 0.001)
	_figura.velocidad = lerpf(_figura.velocidad, minf(v, 5.0), 1.0 - exp(-10.0 * delta))
	if _figura.velocidad < 0.06:
		_figura.velocidad = 0.0
	var quiere := 0.0
	_figura.mira = 0.0
	if v > 0.1:
		quiere = atan2(paso.x, paso.z)
	elif is_instance_valid(Juego.heroe):
		var d := Juego.heroe.global_position - global_position
		if Vector2(d.x, d.z).length() < 4.5:
			var hacia := atan2(d.x, d.z)
			_figura.mira = clampf(wrapf(hacia - _rumbo, -PI, PI), -0.9, 0.9)
			quiere = hacia if Vector2(d.x, d.z).length() < 2.8 else _rumbo
	_figura.martilla = yunque != Vector3.INF and v < 0.1 and _figura.mira == 0.0 and not _huye
	if _figura.martillazo:
		_figura.martillazo = false
		Efectos.chispas(yunque, 7, Color(1, 0.7, 0.25), 3.2)
		Sonido.en("bloqueo", yunque, 0.2, 13.0, 0.05)
	_rumbo = lerp_angle(_rumbo, quiere, 1.0 - exp(-7.0 * delta))
	_figura.rotation.y = _rumbo
	var c := get_viewport().get_camera_3d()
	if not c or global_position.distance_squared_to(c.global_position) < 1600.0: # de lejos no hace falta moverlo
		_figura.seguir(delta)


func se_puede_hablar(quien: Node3D) -> bool:
	return visible and not _huye and (id != "" or not frases.is_empty()) and quien.global_position.distance_to(global_position) < 2.4


## Da un paseo corto y se para. Devuelve si está andando.
func _pasear(delta: float) -> bool:
	_espera -= delta
	if _espera > 0.0:
		return false
	if _meta == Vector3.INF:
		var a := Juego.uno_de(0, TAU)
		_meta = _casa + Vector3(sin(a), 0, cos(a)) * Juego.uno_de(0.4, 1.0) * paseo
		if not cabe(position, _meta):
			_meta = Vector3.INF
			_espera = 0.3
			return false
	var antes := position
	var cerca := is_instance_valid(Juego.heroe) and Juego.heroe.global_position.distance_to(global_position) < 2.6
	if not cerca:
		position = position.move_toward(Vector3(_meta.x, position.y, _meta.z), delta * 1.1)
		if not _figura:
			_malla.scale.x = -1.0 if _meta.x < antes.x else 1.0
	if cerca or Vector2(position.x - _meta.x, position.z - _meta.z).length() < 0.05:
		_espera = Juego.uno_de(1.5, 5.0)
		_meta = Vector3.INF
	return not cerca


## Corre a la puerta de una casa, si llega en línea recta, y se mete. Si no, se aleja del héroe a trechos y
## desaparece cuando ya no se le ve. Si no tiene por dónde ir, se queda encogido donde está.
func _huir(delta: float) -> void:
	if _meta == Vector3.INF:
		_espera -= delta
		if _espera > 0.0:
			return
		_buscar_refugio()
		if _meta == Vector3.INF:
			_espera = 1.6
			if _figura:
				_figura.asustar()
			return
	var antes := position
	position = position.move_toward(Vector3(_meta.x, position.y, _meta.z), delta * 4.5)
	_corrido += position.distance_to(antes)
	if not _figura:
		_malla.position.y = absf(sin(_t * 13.0)) * 0.12
	var llega := Vector2(position.x - _meta.x, position.z - _meta.z).length() < 0.05
	if (llega and _puerta) or (_corrido > 3.0 and not _a_la_vista()):
		visible = false
	elif llega:
		_meta = Vector3.INF


## Atacan su casa. Corre a esconderse, sale por su puerta y toca la campanilla hasta que todo acaba.
func pedir_ayuda(puerta: Vector3, campana: Vector3) -> void:
	auxilio = [puerta, campana]
	_toca = false
	_pide = 0.0
	_huye = true
	_meta = Vector3.INF
	_espera = 0.0
	_corrido = 0.0


func _pedir_auxilio(delta: float) -> void:
	_pide += delta
	if _toca:
		return
	var campana: Vector3 = auxilio[1]
	if cabe(position, campana) or position.distance_to(auxilio[0]) < 0.1:
		_meta = campana
	elif visible and _a_la_vista() and _pide < 8.0: # que no desaparezca delante del jugador
		_huir(delta)
		return
	elif not _a_la_vista() or not visible:
		if visible or _pide > 1.5:
			position = auxilio[0]
			visible = true
			_antes = position
		return
	else:
		_toca = true # sin camino y a la vista: pide ayuda desde donde está
		return
	visible = true
	position = position.move_toward(campana, delta * 4.0)
	if position.distance_to(campana) < 0.05:
		_toca = true
		repicar()


## La alarma vuelve a sonar: quien está a su lado mueve la campana.
func repicar() -> void:
	if auxilio.is_empty() or not _toca or not visible:
		return
	if _figura:
		_figura.saludar()
	get_tree().call_group(&"campanillas", &"repicar_si", global_position)
	_decir_al_aire(Voces.AUXILIO[Juego.azar.randi() % Voces.AUXILIO.size()], true)


func _buscar_refugio() -> void:
	_puerta = false
	var mejor := 16.0
	for e: Edificio in Juego.zona.find_children("*", "Edificio", true, false):
		var p := e.to_global(Edificio.PUERTA)
		var d := Vector2(p.x - position.x, p.z - position.z).length()
		if d < mejor and cabe(position, p):
			mejor = d
			_meta = p
			_puerta = true
	if _puerta or not is_instance_valid(Juego.heroe):
		return
	var miedo := Juego.heroe.global_position
	mejor = position.distance_to(miedo) + 1.0
	for i in 16:
		var a := i * TAU / 16
		for largo: float in [5.0, 2.5]:
			var p := position + Vector3(sin(a), 0, cos(a)) * largo
			if p.distance_to(miedo) > mejor and cabe(position, p):
				mejor = p.distance_to(miedo)
				_meta = p


func _a_la_vista() -> bool:
	var c := get_viewport().get_camera_3d()
	return c != null and (c.is_position_in_frustum(global_position) or c.is_position_in_frustum(global_position + Vector3.UP * alto))


## ¿Puede ir andando de un punto a otro sin atravesar una pared, un mueble o un desnivel?
func cabe(desde: Vector3, hasta: Vector3) -> bool:
	var zona := Juego.zona as ZonaMapa
	if zona:
		for k: float in [0.5, 1.0]:
			var q := desde.lerp(hasta, k)
			if not zona.libre(q.x, q.z) or absf(zona.suelo(q.x, q.z) - desde.y) > 0.25:
				return false
	var c := PhysicsShapeQueryParameters3D.new()
	c.shape = BoxShape3D.new()
	var va := (hasta - desde) * Vector3(1, 0, 1)
	c.shape.size = Vector3(0.6, 1.2, va.length() + 0.6)
	c.transform = Transform3D(Basis(Vector3.UP, atan2(va.x, va.z)), desde + va / 2 + Vector3.UP)
	c.collision_mask = Capas.SOLIDO | Capas.ROMPIBLE
	return get_world_3d().direct_space_state.intersect_shape(c, 1).is_empty()


## La cara que se ve al hablar.
func retrato() -> Texture2D:
	var r := "res://arte/retratos/%s.png" % modelo
	return load(r) if modelo != "" and ResourceLoader.exists(r) else dibujo


func hablar() -> void:
	_calla = 75.0
	_aguanta = minf(_aguanta, 2.5)
	_globo_t = minf(_globo_t, 0.01)
	Sonido.tocar("hablar")
	if id != "":
		Dialogos.hablar(id, self)
		return
	Juego.decir("%s: «%s»" % [nombre, frases[_siguiente]], 7.0)
	_siguiente = (_siguiente + 1) % frases.size()


func reponer() -> void:
	_huye = false
	auxilio = []
	_toca = false
	if prestado:
		queue_free()
	_puerta = false
	_va = false
	_vuelve = false
	_llego = false
	_rastro.clear()
	_meta = Vector3.INF
	visible = true
	position = _casa
	_malla.position.y = 0.0
