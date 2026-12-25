class_name Patio
extends Interactivo
## El patio de práctica, en las ruinas donde dormía la bestia: un muñeco, una lección por cada cosa que ya se sabe hacer
## y tandas de monstruos a cambio de monedas. Aquí no se cae nadie: con el último corazón se acaba la práctica.

## Cada tanda: [clase, cambios]. El nivel lo pone Peligro, como en el resto del mundo.
static var TANDAS := [
	[[Babosa, {}], [Babosa, {}]],
	[[Lobo, {}], [Murcielago, {}]],
	[[Esqueleto, {}], [Murcielago, {}], [Murcielago, {}]],
	[[Esqueleto, {}], [Esqueleto, {}], [Lobo, {}]],
	[[Esqueleto, {"maestro": true}], [Lobo, {}], [Lobo, {}]]]
const PRIMERA := [4, 6, 8, 10, 15]  ## monedas la primera vez que se supera cada tanda
const REPETIDA := 1                 ## y las demás veces
const VECES := 3                    ## lo que hay que hacer para dar por aprendida una lección
const DESCANSO := 2.5               ## segundos entre tanda y tanda
const MARCA := "patio_tandas"

static var ocupado := false         ## hay una práctica en marcha
static var _este: Patio

var arena := Rect2()
var muneco: Muneco
var _leccion := {}
var _hechas := 0
var _antes := false
var _rival: Esqueleto
var _tanda := -1
var _vivos: Array[Criatura] = []
var _pausa := 0.0
var _corazones := 0                 ## con los que entró: al acabar los recupera


func _ready() -> void:
	accion = "Practicar"
	dibujar("objetos/cartel", 1.6, 0.3)
	muneco = Muneco.new()
	add_child(muneco)
	muneco.position = Vector3(-1.6, 0, 5.0)
	Capas.separar_vivo(muneco)
	_este = self


func _exit_tree() -> void:
	if _este == self:
		_este = null
		ocupado = false


## El golpe que lo tiraría aquí solo acaba la práctica.
static func perdona() -> bool:
	if not ocupado or not is_instance_valid(_este):
		return false
	_este._rendirse.call_deferred()
	return true


func disponible(quien: Node3D) -> bool:
	return super(quien) and not Juego.en_pelea()


# ---- Lo que se puede practicar -----------------------------------------------------------------------------

## [nombre, cómo se hace, con rival, ¿lo está haciendo ahora?]. Solo lo que ya sabe.
func _lecciones() -> Array:
	var h := Juego.heroe
	var r := [
		["Tres golpes seguidos", "Encadena tres golpes: %s, %s, %s." % [_b(&"atacar"), _b(&"atacar"), _b(&"atacar")], false,
			func() -> bool: return not h._golpe.is_empty() and h._golpe.hecho and h._combo == 2 and not h._golpe.cargado],
		["Contragolpe", "Cúbrete (%s) justo antes de que te dé y ataca enseguida.%s" % [_b(&"bloquear"), " Tu reflejo golpea contigo." if Partida.sabe(&"espejo") else ""], true,
			func() -> bool: return h._golpe.get("contra", false)]]
	if Partida.sabe(&"dash"):
		r.append(["Esquivar con dash", "Haz un dash (%s) en el momento en que te vaya a dar." % _b(&"esquivar"), true, func() -> bool: return h.esquivando > 0.0 and h._perfecta])
	if Partida.sabe(&"dash") and Partida.sabe(&"sombra"):
		r.append(["Paso de la Reina", "Cruza al esqueleto con un dash (%s)." % _b(&"esquivar"), true, func() -> bool: return is_instance_valid(_rival) and _rival._vendida > 0.0 and h.esquivando > 0.0])
	if Partida.sabe(&"doble"):
		r.append(["Segundo salto", "Salta (%s) y vuelve a saltar en el aire." % _b(&"saltar"), false, func() -> bool: return h._saltos == 2])
	if Partida.espada == "templada":
		r.append(["Golpe cargado", "Mantén %s hasta que la hoja se encienda y suelta." % _b(&"atacar"), false,
			func() -> bool: return h._golpe.get("cargado", false) and not h._golpe.has("remate")])
	if Partida.sabe(&"remate"):
		r.append(["Remate en salto", Remate.como(), false, func() -> bool: return h._golpe.has("remate")])
	return r


func _b(que: StringName) -> String:
	return Controles.texto(que)


func usar() -> void:
	if ocupado:
		Juego.elegir("Patio de práctica", [_op("Dejarlo por hoy", _acabar.bind("Lo dejas por hoy.")), _op("Seguir", Callable())])
		return
	if not Asaltos.al_dia().activo.is_empty():
		Juego.decir("Ahora no. Están atacando el pueblo.", 4.0)
		return
	var hecho := _record()
	Juego.elegir("Patio de práctica\n%s" % ("Nadie ha aguantado todavía ninguna tanda." if hecho == 0 else "Has aguantado %d de %d tandas." % [hecho, TANDAS.size()]),
		[_op("Lecciones", _elegir_leccion), _op("Tandas de monstruos", _empezar_tandas), _op("Nada", Callable())])


func _op(texto: String, hace: Callable) -> Dictionary:
	return {"texto": texto, "puede": true, "pega": "", "hace": hace}


func _record() -> int:
	return int(Partida.banderas.get(MARCA, 0))


func _elegir_leccion() -> void:
	var o := []
	for l: Array in _lecciones():
		o.append(_op(l[0], _empezar_leccion.bind(l)))
	o.append(_op("Nada", Callable()))
	Juego.elegir("¿Qué quieres practicar?", o)


# ---- Lecciones ---------------------------------------------------------------------------------------------

func _empezar_leccion(l: Array) -> void:
	_empezar()
	_leccion = {"nombre": l[0], "como": l[1], "ahora": l[3]}
	_hechas = 0
	_antes = true                   # lo que ya estuviera haciendo no cuenta
	Juego.decir("%s %d de %d." % [l[1], 0, VECES], 9.0)
	if l[2]: # un esqueleto que pega sin hacer daño
		_rival = _traer(Esqueleto, {}, 0)
		_rival.pega = 0
		_rival.vida_maxima = 9999.0
		_rival.vida = 9999.0


func _seguir_leccion() -> void:
	var ahora: bool = _leccion.ahora.call()
	if ahora and not _antes:
		_hechas += 1
		if _hechas >= VECES:
			Sonido.tocar("aprender")
			_acabar("%s: te sale solo." % _leccion.nombre)
			return
		Sonido.tocar("espada_lista", 0.6)
		Juego.decir("%s %d de %d." % [_leccion.como, _hechas, VECES], 9.0)
	_antes = ahora


# ---- Tandas ------------------------------------------------------------------------------------------------

func _empezar_tandas() -> void:
	_empezar()
	_tanda = 0
	_pausa = DESCANSO
	Juego.decir("Tanda 1 de %d. Sal de las ruinas para dejarlo." % TANDAS.size(), 5.0)


func _seguir_tandas(delta: float) -> void:
	if _pausa > 0.0:
		_pausa -= delta
		if _pausa <= 0.0:
			var n := 0
			for q: Array in TANDAS[_tanda]:
				_traer(q[0], q[1], n)
				n += 1
		return
	if _vivos.any(func(c: Variant) -> bool: return is_instance_valid(c) and c.viva()):
		return
	_tanda += 1
	var nueva := _tanda > _record()
	var paga: int = PRIMERA[_tanda - 1] if nueva else REPETIDA
	if nueva:
		Partida.banderas[MARCA] = _tanda
	Botin.monedas(paga, Juego.heroe.global_position + Juego.heroe.adelante())
	Partida.guardar()
	if _tanda >= TANDAS.size():
		Sonido.tocar("aprender")
		_acabar("Has aguantado todas las tandas.")
		return
	_vivos.clear()
	_pausa = DESCANSO
	Juego.decir("Tanda %d de %d." % [_tanda + 1, TANDAS.size()], 4.0)


# ---- Empezar y acabar --------------------------------------------------------------------------------------

func _empezar() -> void:
	ocupado = true
	_corazones = Juego.heroe.corazones
	_vivos.clear()


## Aparece cerca del héroe, en suelo llano y dentro de la arena.
func _traer(clase: GDScript, cambios: Dictionary, n: int) -> Criatura:
	var z := Juego.zona as ZonaMapa
	var h := Juego.heroe.global_position
	var donde := Vector2(global_position.x - 8.0, global_position.z)
	for i in 40:
		var g := n * 2.1 + i * 0.7
		var p := Vector2(h.x + sin(g) * (4.6 + i * 0.05), h.z + cos(g) * (4.6 + i * 0.05))
		if _cabe(p):
			donde = p
			break
	var c := z.criatura(clase, donde.x, donde.y, cambios)
	(c as Bicho).regala = false
	Capas.separar_vivo(c)
	Efectos.polvo(c.global_position, 12, 0.8, 0.7)
	_vivos.append(c)
	return c


func _cabe(p: Vector2) -> bool:
	if not arena.grow(-1.5).has_point(p) or absf(Juego.suelo_en(p.x, p.y, 6.0, Capas.SUELO | Capas.SOLIDO | Capas.ROMPIBLE) - global_position.y) > 0.3:
		return false
	return _vivos.all(func(c: Variant) -> bool: return not is_instance_valid(c) or Vector2(c.global_position.x - p.x, c.global_position.z - p.y).length() > 1.6)


func _rendirse() -> void:
	if ocupado:
		_acabar("Basta por hoy. Aquí nadie se cae del todo.")


func _acabar(dice: String) -> void:
	ocupado = false
	_leccion = {}
	_tanda = -1
	_rival = null
	for c: Variant in _vivos:
		if is_instance_valid(c) and c.viva():
			Efectos.polvo(c.global_position, 12, 0.8, 0.7)
			c.queue_free()
	_vivos.clear()
	var h := Juego.heroe
	if h.vivo: # practicar no gasta corazones, ni los regala
		h.corazones = mini(maxi(h.corazones, _corazones), h.maximo())
		h.corazones_cambiados.emit(h.corazones)
	Juego.decir(dice, 5.0)


func _physics_process(delta: float) -> void:
	if not ocupado or Juego.modo != Juego.Modo.JUGANDO:
		return
	var p := Juego.heroe.global_position
	if not arena.grow(3.0).has_point(Vector2(p.x, p.z)):
		_acabar("Dejas la práctica.")
	elif _tanda >= 0:
		_seguir_tandas(delta)
	elif not _leccion.is_empty():
		_seguir_leccion()
