class_name Encapuchado
## Lo que pide el encapuchado del barrio viejo cuando ya has conocido al Ladrón: tres recados raros, de uno en uno y sin explicarlos.
## A cambio da algo que al Ladrón le importa (trato_ladron.gd). Decir que no no cuesta nada: la oferta sigue ahí.
## Aviso: aquí se lee casi quién es. Lo demás está en dialogos.gd.
##
## Banderas, con n de 1 a 3: capa_llama_n (te ha llamado), capa_pide_n (aceptado), capa_hecho_n (hecho, sin contárselo), capa_n (acabado).
## Al final: capa_fin y cordon (lo llevas encima).

const BANCOS: Array[Vector2] = [Vector2(4.8, 9.3), Vector2(4.8, -0.3), Vector2(-4.8, 9.3), Vector2(-4.8, -0.3)]
const TUMBA := Vector2(-27.6, 18.7)
const MIRADOR := Vector2(46, -5)
const QUIETO := 8.0           ## segundos sin moverse

const PIDE := [
	["Tú. El de las muchas manos ya te ha mirado los bolsillos, ¿verdad?", "Quiere algo y no lo sabe pedir. Yo sé dónde está. No te voy a decir por qué lo sé.",
		"Antes, un recado. Toma este guante. Déjalo en un banco de la plaza, con la palma hacia arriba. En el que quieras. Siempre eliges el mismo."],
	["Otra cosa. En el cementerio, arriba en la colina, hay una tumba sin nombre.", "Enciéndele esta vela. De noche. De día no sirve: de día no la ve."],
	["La última, y la que peor se te da: no hacer nada.", "Arriba, al este, hay un banco que mira al pueblo. Ponte delante y quédate quiet{o|a} hasta que alguien te salude. No le contestes."]]
const ESPERA := ["El guante. En un banco de la plaza. La palma, hacia arriba.", "La tumba sin nombre, en la colina del cementerio. De noche.", "El banco de arriba, al este. Sin moverte. Sé que cuesta."]
const TRAS := [
	["¿En cuál lo has dejado? No, no me lo digas.", "En ese lo dejé yo también."],
	["¿Se apagó al darte la vuelta?", "A mí se me apagó siete veces. Me quedó una marca aquí, en el pulgar. Mira el tuyo. No. Todavía no."],
	["¿Te ha saludado? ¿Y qué te ha dicho?", "«Todavía no». Ya. A mí me dijo lo mismo, y me enfadé mucho."]]


static func tiene() -> bool:
	return Partida.bandera("ladron_visto") and not Partida.bandera("capa_fin")


static func _toca() -> int:
	for n in [1, 2, 3]:
		if not Partida.bandera("capa_%d" % n):
			return n
	return 0


static func hablar(v: Vecino) -> void:
	var n := _toca()
	var cara := v.retrato()
	if Partida.bandera("capa_hecho_%d" % n):
		Partida.marcar("capa_%d" % n)
		if n < 3:
			Partida.guardar()
			Juego.conversar(v.nombre, PackedStringArray(TRAS[n - 1]), cara, func() -> void: _ofrecer(n + 1, v), false)
		else:
			_acabar(v, cara)
	elif Partida.bandera("capa_pide_%d" % n):
		Juego.conversar(v.nombre, [ESPERA[n - 1]], cara, Callable(), false)
	else:
		_ofrecer(n, v)


static func _ofrecer(n: int, v: Vecino) -> void:
	Partida.marcar("capa_llama_%d" % n)
	Juego.conversar(v.nombre, PackedStringArray(PIDE[n - 1]), v.retrato(), func() -> void:
		Juego.elegir("¿Lo haces?", [
			{"texto": "Sí", "puede": true, "pega": "", "hace": func() -> void:
				Partida.marcar("capa_pide_%d" % n)
				Partida.guardar()},
			{"texto": "¿Por qué?", "puede": true, "pega": "", "hace": func() -> void:
				Juego.conversar(v.nombre, [["Porque ya lo has hecho.", "Porque si no lo haces tú, lo tengo que hacer yo. Y yo ya no quepo ahí.", "Porque alguien se quedó quieto por mí."][n - 1]], v.retrato(), func() -> void: _ofrecer_otra(n, v), false)},
			{"texto": "No", "puede": true, "pega": "", "hace": func() -> void: v._decir_al_aire("No pasa nada. Ya volverás. Ya has vuelto.")}]), false)


static func _ofrecer_otra(n: int, v: Vecino) -> void:
	Juego.elegir("¿Lo haces?", [
		{"texto": "Sí", "puede": true, "pega": "", "hace": func() -> void:
			Partida.marcar("capa_pide_%d" % n)
			Partida.guardar()},
		{"texto": "No", "puede": true, "pega": "", "hace": func() -> void: v._decir_al_aire("No pasa nada. Ya volverás. Ya has vuelto.")}])


static func _acabar(v: Vecino, cara: Texture2D) -> void:
	Partida.marcar("capa_fin")
	var paginas: Array = TRAS[2] + ["Toma. Un cordón de niño, con cinco cascabeles y un hueco."]
	if Partida.bandera("ladron_vencido"):
		paginas.append("Era para el de las muchas manos. Pero ya no está, ¿no? Llegas tarde. Yo también llegué tarde. Quédate con lo que venía en la caja.")
		Cosas.dar("plata", 2, v.global_position)
		Cosas.dar("esencia", 4, v.global_position)
	else:
		paginas.append("El de las muchas manos cree que solo perdió uno. Enséñaselo, y mírale la cara. Yo no pude quedarme a verla.")
		Partida.marcar("cordon")
	Partida.guardar()
	Sonido.tocar("cascabel")
	Juego.conversar(v.nombre, PackedStringArray(paginas), cara, Callable(), false)


# ---- En cada zona ------------------------------------------------------------------------------------------------

## Pone lo que haga falta en la zona a la que se acaba de entrar. Se llama desde viajeros.gd.
static func al_entrar() -> void:
	if not tiene():
		return
	if Juego.zona is Robleda:
		for b in BANCOS:
			Juego.zona.cosa(Recado.nuevo(1, "Dejar el guante"), b.x, b.y)
		Juego.zona.anadir(Quieto.new(), MIRADOR.x, MIRADOR.y)
		var n := _toca()
		if not Partida.bandera("capa_llama_%d" % n):
			await Juego.get_tree().create_timer(6.0, false).timeout
			if Juego.zona is Robleda and Juego.modo == Juego.Modo.JUGANDO and not Juego.en_pelea():
				Partida.marcar("capa_llama_%d" % n)
				Juego.decir("Alguien ha dicho tu nombre, muy bajo. Venía del barrio viejo.", 6.0)
	elif Juego.zona is Cementerio:
		Juego.zona.cosa(Recado.nuevo(2, "Encender la vela"), TUMBA.x, TUMBA.y)


static func _pendiente(n: int) -> bool:
	return Partida.bandera("capa_pide_%d" % n) and not Partida.bandera("capa_hecho_%d" % n)


class Recado extends Interactivo:
	var n := 0

	static func nuevo(cual: int, que: String) -> Recado:
		var r := Recado.new()
		r.n = cual
		r.accion = que
		r.radio = 1.7
		return r

	func disponible(quien: Node3D) -> bool:
		return Encapuchado._pendiente(n) and super(quien)

	func usar() -> void:
		if n == 2 and not Ambiente.es_de_noche():
			Juego.conversar("", ["Todavía hay luz. Dijo de noche."], null, Callable(), false)
			return
		Partida.marcar("capa_hecho_%d" % n)
		Partida.guardar()
		if n == 1:
			Sonido.tocar("paso_hierba", 0.5)
			Juego.conversar("", ["Dejas el guante en el banco, con la palma hacia arriba.", "Es de tu talla. No lo habías pensado hasta ahora."], null, Callable(), false)
			return
		Sonido.tocar("llama_prende", 0.7)
		var vela := dibujar("objetos/vela", 0.9, 0.0, 1.6)
		vela.position.y = 0.0
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.7, 0.35)
		luz.omni_range = 5.0
		luz.position.y = 0.8
		add_child(luz)
		Juego.conversar("", ["La vela prende a la primera, y no hay viento.", "Durante un momento, en la piedra se leen unas letras. Cuando te acercas, ya no."], null, Callable(), false)


## Hay que estar delante del banco sin moverse. Entonces viene alguien, saluda y no está.
class Quieto extends Node3D:
	var _t := 0.0
	var _antes := Vector3.ZERO

	func _process(delta: float) -> void:
		if Juego.modo != Juego.Modo.JUGANDO or not Encapuchado._pendiente(3) or not is_instance_valid(Juego.heroe):
			return
		var h := Juego.heroe.global_position
		if h.distance_to(global_position) > 2.6 or h.distance_to(_antes) > 0.02 or Juego.en_pelea():
			_t = 0.0
		_antes = h
		_t += delta
		if _t > QUIETO:
			set_process(false)
			var p := position
			Visita.llega("capa", [Vector2(p.x - 7.0, p.z - 3.0), Vector2(p.x - 1.6, p.z - 3.0)] as Array[Vector2], _saluda)

	func _saluda() -> void:
		var v: Visita
		for n in get_tree().get_nodes_in_group(&"vecinos"):
			if n is Visita and n.modelo == "capa":
				v = n
		v._figura.saludar()
		v.dice("Todavía no.", 2.6)
		Partida.marcar("capa_hecho_3")
		Partida.guardar()
		await get_tree().create_timer(2.8, false).timeout
		if is_instance_valid(v):
			Efectos.polvo(v.position + Vector3.UP * 0.9, 26, 1.0, 0.8, 1.5, Color(0.45, 0.42, 0.6))
			v.queue_free()
