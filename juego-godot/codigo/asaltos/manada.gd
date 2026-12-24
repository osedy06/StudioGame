class_name Manada
extends MiniJefe
## Un lobo enorme que, en cuanto te acercas, son cuatro. Solo uno es de verdad: los demás no tienen sombra.
## Malherido, los otros aprenden a tenerla, y entonces la que no cuadra es la suya. Pegar a uno falso lo pone encima de ti.

const CUANTOS := 4
const TAMANO := 1.6

var reflejos: Array[OtraManada] = []
var hueco := 0                     ## qué sitio del corro ocupa el de verdad
var _orbita := 0.0
var _vuelta := 1.0
var _turno := 1.4
var _carga := Vector3.ZERO
var _recibido := 0.0
var _desde_golpe := -1.0
var _rotos := 0
var _astuto := false


func _preparar() -> void:
	nombre = "El lobo de cuatro"
	vida_maxima = Asaltos.ajustes.vida_manada
	vida = vida_maxima
	radio = 0.9
	alto_brazos = 3.0
	encarnar("lobo", TAMANO)


func _gesto() -> String:
	return gesto(self)


func enfadar() -> void:
	_orbita = atan2(-hacia_heroe().x, -hacia_heroe().z)
	Sonido.tocar("manada_ruge")
	ir(&"ronda")
	_barajar()


func guardia(_desde: Vector3) -> StringName:
	return &"nada" if estado in [&"carga", &"llega", &"marcha"] else &"golpe"


func al_herir() -> void:
	super()
	if vida <= vida_maxima * 0.5 and not _astuto:
		_astuto = true
		sombra_de_cuerpo("lobo", 0.6).manso = true
		Capas.separar_vivo(self)
	if _desde_golpe < 0.0:
		_desde_golpe = 0.0


func herir(dano: float, desde: Vector3) -> void:
	_recibido += dano
	super(dano, desde)


## Humo, y cuando se aclara cada uno está en otro sitio.
func _barajar() -> void:
	_recibido = 0.0
	_desde_golpe = -1.0
	_rotos = 0
	_turno = Juego.uno_de(1.1, 1.9)
	_vuelta = 1.0 if Juego.azar.randf() < 0.5 else -1.0
	_orbita += Juego.uno_de(0.6, 5.0)
	hueco = Juego.azar.randi_range(0, CUANTOS - 1)
	for r in reflejos:
		if is_instance_valid(r):
			humo(r.global_position, 7)
			r.queue_free()
	reflejos.clear()
	humo(global_position)
	_empuje = Vector3.ZERO
	_ponerse(self, hueco)
	for i in CUANTOS:
		if i == hueco:
			continue
		var r := OtraManada.new()
		r.jefe = self
		r.hueco = i
		r.position = position
		get_parent().add_child(r)
		Capas.separar_vivo(r)
		r.con_sombra(_astuto)
		_ponerse(r, i)
		reflejos.append(r)
		humo(r.global_position)
	humo(global_position)
	Sonido.tocar("esquiva", 0.7)
	ir(&"ronda")


## Lo planta en su sitio del corro, sin atravesar paredes ni caerse.
func _ponerse(b: Bicho, i: int) -> void:
	b.global_position = Juego.heroe.global_position
	var dir := _hacia_hueco(i)
	for n in 9:
		if not b.mover(dir * 0.5):
			break


func _hacia_hueco(i: int) -> Vector3:
	var a := _orbita + i * TAU / CUANTOS
	return Vector3(sin(a), 0, cos(a))


func _sitio(i: int) -> Vector3:
	return Juego.heroe.global_position + _hacia_hueco(i) * 4.4


## Han pegado a uno que no era.
func reflejo_roto(r: OtraManada) -> void:
	reflejos.erase(r)
	_rotos += 1
	# cada error le da fuerzas: a base de golpes a ciegas no se acaba nunca
	vida = minf(vida_maxima, vida + Asaltos.ajustes.cura_manada)
	Efectos.chispas(global_position + Vector3.UP * 1.2, 18, Color(1, 0.3, 0.2), 5.0)
	if _rotos >= 2:
		_barajar()
	if estado != &"carga": # sale del humo a su espalda
		humo(global_position, 8)
		var detras := -Juego.heroe.adelante()
		global_position = Juego.heroe.global_position
		for n in 5:
			if not mover(detras * 0.5):
				break
		humo(global_position, 8)
		Sonido.tocar("manada_ruge", 0.6)
		ir(&"aviso")
		t = 0.24


func calmarse() -> void:
	_soltar_reflejos()
	super()


func _soltar_reflejos() -> void:
	for r in reflejos:
		if is_instance_valid(r):
			humo(r.global_position, 7)
			r.queue_free()
	reflejos.clear()


func _piensa(delta: float, d: float) -> void:
	if _comun(delta, d):
		return
	_orbita += _vuelta * 0.75 * delta
	if _desde_golpe >= 0.0:
		_desde_golpe += delta
		if _desde_golpe > 0.6 or _recibido >= 2.5:
			_barajar()
			return
	match estado:
		&"ronda":
			rondar(self, _sitio(hueco), delta)
			_turno -= delta
			if _turno <= 0.0:
				_turno = Juego.uno_de(1.0, 1.9)
				var quien: Bicho = self
				if not reflejos.is_empty() and Juego.azar.randf() > 0.42:
					quien = reflejos[Juego.azar.randi_range(0, reflejos.size() - 1)]
				if quien.estado == &"ronda":
					Sonido.tocar("lobo_grune", 1.1)
					quien.ir(&"aviso")
		&"aviso":
			if avisar(self):
				_carga = hacia_heroe()
				Sonido.tocar("lobo_ladra", 1.1)
				ir(&"carga")
		&"carga":
			if cargar(self, _carga, delta):
				ir(&"patina")
			else:
				tocar_heroe(1.25, 2.0)
		&"patina":
			patinar(self, _carga, delta)
			if t > 0.8:
				ir(&"ronda")


static func gesto(b: Bicho) -> String:
	match b.estado:
		&"aviso", &"carga", &"patina": return String(b.estado)
		&"asedia", &"quieto": return "reposo"
	return "trote"


## Los gestos son de todos: por cómo se mueven no se distinguen.
static func rondar(b: Bicho, meta: Vector3, delta: float) -> void:
	var v := (meta - b.global_position) * Vector3(1, 0, 1)
	if v.length() > 0.3:
		b.andar(v.normalized(), minf(5.4, v.length() * 4.0), delta)
	b.mirar(b.hacia_heroe())
	b._ladeo = sin(b.paso_a * 10.0) * 0.035


static func avisar(b: Bicho) -> bool:
	var k := minf(1.0, b.t / 0.62)
	b.mirar(b.hacia_heroe())
	b._ancho = Vector2(1 + 0.12 * k, 1 - 0.18 * k)
	b._corre.x = -b.mira * 0.3 * k + (sin(b.t * 90.0) * 0.03 if k > 0.6 else 0.0)
	return b.t > 0.62


static func cargar(b: Bicho, dir: Vector3, delta: float) -> bool:
	b._ancho = Vector2(1.2, 0.86)
	b._ladeo = b.mira * 0.08
	var libre := b.mover(dir * 11.5 * delta)
	b.estela(delta)
	return b.t > 0.62 or not libre


static func patinar(b: Bicho, dir: Vector3, delta: float) -> void:
	var k := maxf(0.0, 1.0 - b.t / 0.35)
	b.mover(dir * 6.0 * k * delta)
	b._ladeo = -b.mira * 0.12 * k


func rechazada() -> void:
	super()
	ir(&"patina")


func morir() -> void:
	_soltar_reflejos()
	super()


## Uno de los que no son. Se mueve igual, pero no pesa: no hiere y se deshace al tocarlo.
class OtraManada extends Bicho:
	var jefe: Manada
	var hueco := 0
	var _carga := Vector3.ZERO

	func _preparar() -> void:
		nombre = "Lobo"
		vida_maxima = 1.0
		vida = 1.0
		radio = 0.9
		encarnar("lobo", Manada.TAMANO)
		ir(&"ronda")

	func _gesto() -> String:
		return Manada.gesto(self)

	func con_sombra(si: bool) -> void:
		cuerpo.malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if si else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func calmarse() -> void:
		pass

	func guardia(_desde: Vector3) -> StringName:
		_deshacerse()
		return &"nada"

	func golpe_de_objeto(_dano: float, _desde: Vector3, _pesado := true) -> void:
		if viva():
			_deshacerse()

	func _deshacerse() -> void:
		vida = 0.0
		Efectos.polvo(global_position + Vector3.UP, 16, 0.9, 0.8, 1.4, Color(0.55, 0.55, 0.68))
		Sonido.tocar("esquiva", 0.8)
		queue_free()
		if is_instance_valid(jefe) and jefe.viva():
			jefe.reflejo_roto.call_deferred(self)

	func _piensa(delta: float, _d: float) -> void:
		if not is_instance_valid(jefe) or not jefe.viva():
			queue_free()
			return
		match estado:
			&"ronda":
				Manada.rondar(self, jefe._sitio(hueco), delta)
			&"aviso":
				if Manada.avisar(self):
					_carga = hacia_heroe()
					Sonido.tocar("lobo_ladra", 1.1)
					ir(&"carga")
			&"carga":
				if Manada.cargar(self, _carga, delta):
					ir(&"patina")
			&"patina":
				Manada.patinar(self, _carga, delta)
				if t > 0.8:
					ir(&"ronda")
