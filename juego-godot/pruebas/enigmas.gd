extends Node
## Comprueba que los laberintos y acertijos de muchas vidas tienen solución, sin jugarlos (eso lo hace acertijos.tscn).
## Uso: godot --headless --path . res://pruebas/enigmas.tscn -- [vidas] [desde]

var _fallos := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var cuantas := int(a[0]) if a.size() > 0 else 100
	var desde := int(a[1]) if a.size() > 1 else 0
	var aj := AjustesAcertijos.leer()
	var lento := {}
	var medidas := {}
	for v in range(desde, desde + cuantas):
		for que: String in ["setos", "losas", "luz", "voces", "cruces", "piedras"]:
			var t := Time.get_ticks_usec()
			var d: Variant = Enigmas.new().call(que, v)
			lento[que] = maxf(lento.get(que, 0.0), (Time.get_ticks_usec() - t) / 1000.0)
			if lento[que] > 3000.0:
				print("  muy lento: ", que, " vida ", v)
			match que:
				"setos":
					_ver(v, "setos: solución", not d.is_empty() and d.pisadas >= aj.setos_pisadas_minimas)
					_ver(v, "setos: la ruta acaba en la meta", d.ruta[-1][0] == d.meta and d.ruta[0] == [Enigmas.PUERTA_SETOS, 0])
					_ver(v, "setos: se vuelve", not Enigmas.resolver_setos(d, d.ruta[-1], Enigmas.PUERTA_SETOS).is_empty())
					medidas.get_or_add("pisadas del jardín", []).append(d.pisadas)
					medidas.get_or_add("pasos del jardín", []).append(d.ruta.size())
				"losas":
					var c: Array = d.camino
					_ver(v, "losas: de lado a lado", c[0].x == Enigmas.LOSAS.x - 1 and c[-1].x == 0)
					for i in range(1, c.size()):
						_ver(v, "losas: seguidas", (c[i] - c[i - 1]).length_squared() == 1)
					medidas.get_or_add("losas", []).append(c.size())
				"luz":
					var n := {}
					for e: Vector2i in d.espejos:
						n[e] = d.espejos[e]
					_ver(v, "luz: empieza sin resolver", not _llega(d, n))
					_ver(v, "luz: con la solución llega", _llega(d, d.solucion))
					for e: Vector2i in d.toca:
						for q: Variant in [e, d.arrastra.get(e)]:
							if q != null:
								n[q] = 1 - n[q]
					_ver(v, "luz: girando esos queda como la solución", n == d.solucion)
					medidas.get_or_add("giros", []).append(d.giros)
				"voces":
					_ver(v, "voces: cinco tonos", d.cantos.map(func(c: Array) -> int: return c.size()) == aj.notas_por_ronda and d.tono.size() == Enigmas.VOCES)
				"cruces":
					for c: Array in d:
						_ver(v, "cruces: el aire entra por un sitio y sale por otro", c[0] != c[1])
	var filas := Time.get_ticks_msec()
	if desde == 0:
		for i in Enigmas.PIEDRAS.size():
			var d := Enigmas.leer_piedras(Enigmas.PIEDRAS[i])
			var p := Enigmas.resolver_piedras(d)
			_ver(i, "piedras: solución", p.size() >= 24)
			medidas.get_or_add("empujones", []).append(p.size())
		print("piedras resueltas en ", Time.get_ticks_msec() - filas, " ms")
	for p: Array in Enigmas.PREGUNTAS:
		_ver(0, "preguntas: cuatro respuestas distintas", p.size() == 5 and p.slice(1).all(func(x: String) -> bool: return p.slice(1).count(x) == 1))
	for q: String in medidas:
		var m: Array = medidas[q]
		print("  ", q, ": de ", m.min(), " a ", m.max())
	print("  lo que más tarda (ms): ", lento)
	print("ENIGMAS ", cuantas, " vidas desde ", desde, ": ", "todo bien" if _fallos == 0 else "%d fallos" % _fallos)
	get_tree().quit(mini(_fallos, 100))


func _llega(d: Dictionary, espejos: Dictionary) -> bool:
	var t := Enigmas.trazar_luz(d.entra, espejos, d.mentiroso)
	return d.cristales.all(func(c: Vector2i) -> bool: return c in t.pasa)


func _ver(vida: int, que: String, bien: bool) -> void:
	if not bien:
		_fallos += 1
		if _fallos < 20:
			print("  FALLA vida ", vida, ", ", que)
