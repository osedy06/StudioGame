extends Node
## Estado común de la partida: quién juega, la cámara, la pausa y las "sensaciones" (congelar, cámara lenta, temblor).
## Se usa desde cualquier sitio como `Juego`.

signal modo_cambiado(modo: Modo)
signal aviso(texto: String, segundos: float)
signal conversacion(quien: String, paginas: PackedStringArray, retrato: Texture2D, al_acabar: Callable)
signal viaje(zona: StringName, entrada: StringName)
signal caer(entrada: StringName)                              ## el suelo no era suelo: se cae a otro sitio de la zona
signal cruzar(donde: Transform3D)                             ## a oscuras un momento y en otro sitio de la misma zona
signal tragado                                               ## el barro se lo ha llevado: vuelve al último suelo firme
signal campana_sonada(clase: String, donde: Vector3)          ## para quien escuche
signal descansado(donde: Node3D)
signal eleccion(titulo: String, opciones: Array)
signal almacen_abierto
signal ensenar(donde: Vector3, segundos: float)               ## la cámara va a mirar eso un momento y vuelve
signal mirar_desde_arriba(centro: Vector3, medio: float)     ## vista fija desde arriba de lo que cabe a esos metros del centro; con 0, vuelve a seguir al héroe
signal pelea_empezada
signal pelea_terminada(victoria: bool)

enum Modo { PORTADA, JUGANDO, PAUSA, FIN, LEYENDO }  ## LEYENDO: diálogo, mapa, cuaderno o texto abierto; el mundo espera

var modo := Modo.PORTADA:
	set(v):
		if v == Modo.JUGANDO and modo != v:
			_volvio = Time.get_ticks_msec()
		modo = v
		modo_cambiado.emit(v)
var heroe: Heroe
var criatura: Criatura   ## la criatura con la que se pelea ahora (puede no haber ninguna)
var zona: Zona
var giro := 0.12         ## hacia dónde mira la cámara, en radianes
var en_mundo := false    ## verdadero en la partida normal; falso en la plaza suelta de las pruebas
var paseo := false       ## modo paseo: la criatura solo sigue al héroe
var azar := RandomNumberGenerator.new()
var temblor := 0.0
var acercar := 0.0
var _congelado := 0.0
var _volvio := -1000
var _lento := 0.0
var _viento := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	azar.randomize()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.001)
	_congelado -= real
	_lento -= real
	Engine.time_scale = 0.03 if _congelado > 0.0 else (0.3 if _lento > 0.0 else 1.0)
	temblor *= exp(-6.0 * real)
	acercar *= exp(-9.0 * real)
	_viento += delta
	RenderingServer.global_shader_parameter_set(&"reloj_viento", _viento)
	RenderingServer.global_shader_parameter_set(&"giro_camara", giro)
	if is_instance_valid(heroe):
		RenderingServer.global_shader_parameter_set(&"pisa_heroe", heroe.global_position)
	if is_instance_valid(criatura):
		RenderingServer.global_shader_parameter_set(&"pisa_criatura", criatura.pies())


## La criatura que importa ahora: la despierta más cercana; si todas duermen, la más cercana.
func _physics_process(_delta: float) -> void:
	if not is_instance_valid(heroe):
		return
	var mejor: Criatura = null
	var nota := 1e9
	for c: Criatura in get_tree().get_nodes_in_group(&"criaturas"):
		if c.is_queued_for_deletion() or (en_mundo and not c.viva()):
			continue
		var lejos := c.global_position.distance_to(heroe.global_position) + (0.0 if c.despierta() else 1000.0) - (4.0 if c == criatura else 0.0)
		if lejos < nota:
			nota = lejos
			mejor = c
	criatura = mejor


## Se acaba de cerrar un diálogo o un menú: la pulsación que lo cerró no debe volver a hablar, ni atacar, ni saltar.
func recien_vuelto() -> bool:
	return Time.get_ticks_msec() - _volvio < 150


func congelar(segundos: float) -> void:
	_congelado = maxf(_congelado, segundos)


func camara_lenta(segundos: float) -> void:
	_lento = maxf(_lento, segundos)


func sacudir(fuerza: float) -> void:
	temblor = maxf(temblor, fuerza)


func decir(texto: String, segundos := 4.0) -> void:
	aviso.emit(Aspecto.concordar(texto), segundos)


## Abre una conversación o un texto por páginas. Lo leído se apunta en el cuaderno si se da "apunta".
func conversar(quien: String, paginas: PackedStringArray, retrato: Texture2D = null, al_acabar := Callable(), apunta := true) -> void:
	for i in paginas.size():
		paginas[i] = Aspecto.concordar(paginas[i])
	if apunta:
		for p in paginas:
			Partida.apuntar(quien, p)
	conversacion.emit(quien, paginas, retrato, al_acabar)


func viajar(a: StringName, entrada: StringName) -> void:
	viaje.emit(a, entrada)


## Menú corto. Cada opción: {texto, puede, pega, hace}.
func elegir(titulo: String, opciones: Array) -> void:
	eleccion.emit(titulo, opciones)


## Sube o baja por una escala de cuerda.
func trepar(desde: Vector3, hasta: Vector3) -> void:
	modo = Modo.LEYENDO
	heroe.set_physics_process(false)
	var sube := hasta.y > desde.y
	var t := create_tween()
	var pie := Vector3(hasta.x, desde.y, hasta.z).lerp(desde, 0.45)
	var alto := Vector3(pie.x, hasta.y + 0.1, pie.z)
	t.tween_property(heroe, "global_position", pie if sube else Vector3(alto.x, desde.y, alto.z), 0.25)
	t.tween_property(heroe, "global_position", alto, absf(hasta.y - desde.y) * 0.16)
	t.tween_property(heroe, "global_position", hasta + Vector3.UP * 0.05, 0.25)
	await t.finished
	heroe.colocar(Transform3D(heroe.global_basis, hasta + Vector3.UP * 0.05))
	heroe.set_physics_process(true)
	modo = Modo.JUGANDO


func en_pelea() -> bool:
	return is_instance_valid(criatura) and criatura.despierta() and modo == Modo.JUGANDO


func terminar(victoria: bool) -> void:
	if modo == Modo.FIN:
		return
	if not (victoria and en_mundo): # en el mundo abierto, vencer no acaba la partida
		modo = Modo.FIN
	pelea_terminada.emit(victoria)


## Altura del suelo en un punto. Es la única función que miran los pies del héroe, las garras y los efectos.
func suelo_en(x: float, z: float, desde := 6.0, capas := Capas.SUELO) -> float:
	var espacio := get_viewport().world_3d.direct_space_state
	var rayo := PhysicsRayQueryParameters3D.create(Vector3(x, desde, z), Vector3(x, -3.0, z), capas)
	var toque := espacio.intersect_ray(rayo)
	return toque.position.y if toque else 0.0


## Rompe todo lo rompible dentro de una esfera. Devuelve cuántos ladrillos u objetos se rompieron.
func destrozar(punto: Vector3, radio: float, empuje: Vector3) -> int:
	var consulta := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = radio
	consulta.shape = bola
	consulta.transform.origin = punto
	consulta.collision_mask = Capas.ROMPIBLE | Capas.OBJETOS | Capas.ESCOMBROS
	var vistos := {}
	var rotos := 0
	for toque in get_viewport().world_3d.direct_space_state.intersect_shape(consulta, 64):
		var cosa: Object = toque.collider
		if vistos.has(cosa):
			continue
		vistos[cosa] = true
		if cosa.has_method(&"romper_en"):
			rotos += cosa.romper_en(punto, radio, empuje)
		elif cosa is RigidBody3D:
			var d: Vector3 = (cosa.global_position - punto).normalized()
			cosa.apply_central_impulse((d * 3.0 + Vector3.UP * 2.0 + empuje * 0.4) * cosa.mass)
	return rotos


func uno_de(a: float, b: float) -> float:
	return azar.randf_range(a, b)
