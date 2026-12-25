class_name Mesas
extends Node3D
## El favor de Marta: servir en el Jarro Torcido. Van llegando, cada uno pide a su manera y hay que llevárselo sin equivocarse.
## Se llevan dos cosas a la vez, y nadie espera mucho.

const PUERTA := Vector2(0.0, 5.4)
const PASO := Vector2(0.0, 2.6)
const SITIOS: Array[Vector2] = [Vector2(-2.5, 1.5), Vector2(2.3, 1.7), Vector2(-5.4, 1.5), Vector2(5.3, 1.7), Vector2(1.4, -1.6)]
const BARRA := Vector2(-4.0, -1.5)
const COLORES := {"Sopa": Color(0.75, 0.35, 0.15), "Sidra": Color(0.9, 0.7, 0.2), "Pan": Color(0.75, 0.52, 0.28), "Queso": Color(0.96, 0.86, 0.5), "Leche": Color(0.95, 0.95, 0.92), "Asado": Color(0.42, 0.2, 0.13)}
const PIDEN := {
	"tobias": [["Leche", "Algo blanco y caliente, que luego no duermo."], ["Sopa", "Algo de cuchara. Los dientes los dejo para los domingos."]],
	"nico": [["Asado", "Cualquier cosa que no haya nadado nunca."], ["Pan", "Algo para mojar. No tengo en qué, pero ya veré."]],
	"emi": [["Sidra", "Vengo con polvo hasta en los dientes. Algo que lo baje."], ["Queso", "Algo de la cabra que no sea la cabra."]],
	"bruno": [["Sidra", "En jarra. Lo que sea, pero en jarra."], ["Asado", "Algo que haya que cortar."]],
	"rosa": [["Sopa", "Lo que quede en la olla. Y que queme."], ["Pan", "Lo que hace crac al partirlo."]],
	"tomas": [["Queso", "Algo con agujeros, como mi memoria."], ["Leche", "Estoy de guardia. Nada que se suba a la cabeza."]],
	"bardo": [["Sidra", "Algo para la garganta. Y no me hables de infusiones."]],
	"forastero": [["Asado", "Algo que se haya hecho a fuego fuerte y sin prisa."]],
	"mensajero": [["Sopa", "Algo que me vuelva a poner los pies en su sitio."]],
	"herborista": [["Pan", "Nada con ojos. Y nada que haya crecido con prisa."]]}
const ENTRE := 9.0            ## segundos entre uno que llega y el siguiente
const AGUANTA := 60.0         ## lo que espera cada uno desde que se coloca

var vecino: Vecino
var vienen: Array = PIDEN.keys().filter(func(q: String) -> bool: return q != "bardo" or not Viajeros.esta(q)) # si ya está cantando, no entra otra vez
var mesa: Array[Dictionary] = []     ## los que están: {v, que, dice, t, avisado}
var lleva: PackedStringArray = []
var fallos := 0
var servidos := 0
var _espera := 1.5
var _libres := SITIOS.duplicate()
var _bandeja := MeshInstance3D.new()
var _barra := Barra.new()


class Barra extends Interactivo:
	func usar() -> void:
		get_parent()._coger()


func _ready() -> void:
	name = "Mesas"
	Guardia._barajar(vienen)
	vienen.resize(SITIOS.size())
	_barra.accion = "Coger algo de la barra"
	_barra.radio = 1.7
	_barra.position = Juego.zona.punto(BARRA.x, BARRA.y)
	add_child(_barra)
	var plato := CylinderMesh.new()
	plato.top_radius = 0.24
	plato.bottom_radius = 0.2
	plato.height = 0.03
	_bandeja.mesh = plato
	_bandeja.material_override = _pintura(Color(0.45, 0.28, 0.15))
	_bandeja.visible = false
	add_child(_bandeja)
	Juego.decir("Están al caer. Todo sale de la barra.", 4.0)


static func _pintura(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _process(delta: float) -> void:
	if is_instance_valid(Juego.heroe):
		var h := Juego.heroe
		_bandeja.global_position = h.global_position + Vector3(sin(h.rumbo - 1.0), 0, cos(h.rumbo - 1.0)) * 0.5 + Vector3.UP * 1.15
	if Juego.modo != Juego.Modo.JUGANDO:
		return
	_espera -= delta
	if _espera <= 0.0 and not vienen.is_empty() and not _libres.is_empty():
		_espera = ENTRE
		_entra(vienen.pop_front())
	for m: Dictionary in mesa.duplicate():
		if not m.v.ruta.is_empty():
			continue
		m.t += delta
		if m.t > AGUANTA:
			fallos += 1
			m.v.dice(Guardia._una(["Me voy. Ceno en casa.", "Con esta calma, mejor ayuno."]))
			_se_va(m)
		elif m.t > AGUANTA * 0.6 and not m.avisado:
			m.avisado = true
			m.v.dice(Guardia._una(["¿Y lo mío?", "¿Hay alguien?", "Me estoy haciendo viejo aquí."]))
	if vienen.is_empty() and mesa.is_empty():
		_fin()


func _entra(quien: String) -> void:
	var sitio: Vector2 = _libres.pop_front()
	var p: Array = Guardia._una(PIDEN[quien])
	var m := {"que": p[0], "dice": p[1], "t": 0.0, "avisado": false, "sitio": sitio}
	var por: Array[Vector2] = [PUERTA, PASO, sitio]
	m.v = Visita.llega(quien, por, func() -> void:
		m.v.dice(m.dice, 6.0)
		m.v.al_hablar = _atender.bind(m))
	mesa.append(m)


func _coger() -> void:
	if lleva.size() >= 2:
		Juego.elegir("Llevas %s. No te caben más." % " y ".join(lleva).to_lower(), [
			{"texto": "Dejarlo todo en la barra", "puede": true, "pega": "", "hace": func() -> void:
				lleva.clear()
				_poner()},
			{"texto": "Seguir", "puede": true, "pega": "", "hace": Callable()}])
		return
	var opciones := []
	for que: String in COLORES:
		opciones.append({"texto": que, "puede": true, "pega": "", "hace": func() -> void:
			lleva.append(que)
			Sonido.tocar("cofre", 0.4)
			_poner()})
	Juego.elegir("¿Qué coges?" if lleva.is_empty() else "Llevas %s. ¿Qué más?" % lleva[0].to_lower(), opciones)


## Lo que se lleva se ve en la bandeja.
func _poner() -> void:
	for n in _bandeja.get_children():
		n.queue_free()
	_bandeja.visible = not lleva.is_empty()
	for i in lleva.size():
		var c := CylinderMesh.new()
		c.top_radius = 0.09
		c.bottom_radius = 0.07
		c.height = 0.17 if lleva[i] in ["Sidra", "Leche"] else 0.08
		var n := MeshInstance3D.new()
		n.mesh = c
		n.material_override = _pintura(COLORES[lleva[i]])
		n.position = Vector3(-0.11 + 0.22 * i, 0.02 + c.height / 2.0, 0)
		_bandeja.add_child(n)


func _atender(m: Dictionary) -> void:
	if lleva.is_empty():
		m.v.dice(m.dice, 6.0)
		return
	var opciones := []
	for que in lleva:
		opciones.append({"texto": "Darle: %s" % que.to_lower(), "puede": true, "pega": "", "hace": _servir.bind(m, que)})
	opciones.append({"texto": "¿Qué habías pedido?", "puede": true, "pega": "", "hace": func() -> void: m.v.dice(m.dice, 6.0)})
	Juego.elegir(m.v.nombre, opciones)


func _servir(m: Dictionary, que: String) -> void:
	lleva.remove_at(lleva.find(que))
	_poner()
	if que != m.que:
		fallos += 1
		m.v.dice(Guardia._una(["Yo no he pedido esto.", "Esto se lo das a otro.", "¿Me has escuchado?"]))
		return
	servidos += 1
	m.v.dice(Guardia._una(["Eso es. Justo eso.", "Que Marta no se entere, pero sirves mejor.", "Bendita seas, sopa. O lo que seas."] if que == "Sopa" else ["Eso es. Justo eso.", "Que Marta no se entere, pero sirves mejor."]))
	_se_va(m)


func _se_va(m: Dictionary) -> void:
	mesa.erase(m)
	m.v.al_hablar = Callable()
	var v: Visita = m.v
	await get_tree().create_timer(2.5, false).timeout
	if not is_instance_valid(v):
		return
	_libres.append(m.sitio)
	v.ir([PASO, PUERTA] as Array[Vector2], func() -> void: v.queue_free())


func _fin() -> void:
	set_process(false)
	if fallos == 0:
		Favores.acabar("marta", ["¿Ya está? ¿Y siguen todos vivos?", "Me los he cruzado al salir. Iban contentos, y eso que Bruno no sabe.", "Toma. Y esta noche la cama te sale barata."], 3, {"moneda": 12})
	elif fallos <= 2:
		Favores.acabar("marta", ["¿Ya está? He oído alguna queja, pero esos se quejan hasta dormidos.", "Toma. Has cumplido."], 2, {"moneda": 8})
	elif servidos == 0:
		Favores.acabar("marta", ["Me los he cruzado al salir. A todos. Con hambre.", "Te pedí dos manos. Las tienes, que las estoy viendo."], -1)
	else:
		Favores.acabar("marta", ["He contado los platos por el suelo. No voy a preguntar.", "Pero has entrado ahí y no has salido corriendo. Toma."], 1, {"moneda": 4})
