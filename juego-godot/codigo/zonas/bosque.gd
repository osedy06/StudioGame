class_name Bosque
extends ZonaMapa
## Bosque de las Campanas. Todo empieza siendo espesura y se abren los caminos. Sube hacia el norte: 0, 2,4 y 4,8 metros.
## Lugares: cruce (24,50), claro (50,14), río (84,48), campamento (84,78), boca de la mina (120,18).
## Aviso: aquí se ven los secretos.

const SENDA := {"s": 0, "t": Terreno.TIERRA}
const VERDE := {"s": 0, "t": Terreno.HIERBA}
const ZARZAS := {"G1": [24, 41, 0.0, 5.0], "G2": [50, 49, PI / 2, 5.0], "G3": [24.4, 59, 0.0, 5.0], "G4": [97, 46, PI / 2, 5.0],
	"G5": [108, 73, PI / 2, 6.0], "G6": [87.6, 62, 0.0, 5.0], "G7": [80, 37, 0.0, 5.0]}


func _init() -> void:
	id = &"bosque"
	nombre = "Bosque de las Campanas"


func _paso(p: Array, ancho := 3.4) -> void:
	camino(p, ancho + 2.6, {"s": 0})
	camino(p, ancho, SENDA)


func trazar() -> void:
	terreno.preparar(Vector2(-4, -6), 140, 108, 0.0, Terreno.BOSQUE)
	terreno.solido.fill(1)
	# --- alturas
	rect(-4, -6, 68, 34, {"h": 2.4})
	rect(74, -6, 136, 36, {"h": 2.4})
	rect(28, -6, 68, 23, {"h": 4.8})
	rect(100, -6, 136, 22, {"h": 4.8})
	rect(100, -6, 136, 9, {"h": 9.0, "p": Terreno.Pared.CUEVA, "t": Terreno.ROCA})
	# --- caminos de abajo
	_paso([Vector2(-4, 50), Vector2(24, 50), Vector2(44, 48), Vector2(67, 48)], 3.8)
	_paso([Vector2(73, 48), Vector2(84, 48), Vector2(97, 46), Vector2(114, 43)])
	_paso([Vector2(24, 50), Vector2(24, 34)])
	_paso([Vector2(24, 50), Vector2(24.5, 64), Vector2(29, 78), Vector2(67, 78)])
	_paso([Vector2(40, 78), Vector2(40, 104)], 3.0) # al Jardín de los Setos
	_paso([Vector2(73, 78), Vector2(84, 78), Vector2(108, 76), Vector2(114, 62), Vector2(114, 36)])
	_paso([Vector2(84, 48), Vector2(88, 62), Vector2(84, 78)])
	_paso([Vector2(84, 48), Vector2(80, 42), Vector2(80, 34)])
	_paso([Vector2(30, 72), Vector2(40, 67)], 2.6)
	_paso([Vector2(100, 77), Vector2(101, 88), Vector2(100, 102)])   # hacia el pantano
	elipse(24, 50, 6, 5, SENDA)
	elipse(84, 48, 7, 5, VERDE)
	elipse(84, 48, 4, 3, SENDA)
	elipse(85, 78, 11, 7, VERDE)
	elipse(84, 77, 6, 4, SENDA)
	elipse(45, 66, 11, 6.5, VERDE)
	elipse(114, 43, 5, 4, SENDA)
	# --- meseta del oeste (2,4)
	_paso([Vector2(24, 34), Vector2(24, 29), Vector2(37, 27), Vector2(38, 21)])
	_paso([Vector2(24, 29), Vector2(12, 25)], 2.6)
	elipse(10, 21, 7.5, 7, VERDE)
	elipse(10, 18, 4.6, 4.2, {"h": 4.8, "t": Terreno.LOSA, "p": Terreno.Pared.MURO})
	elipse(41, 29.5, 4, 3, VERDE)
	# --- claro de las campanas (4,8)
	elipse(50, 12, 14, 9.5, VERDE)
	elipse(50, 12, 7, 4.8, SENDA)
	_paso([Vector2(38, 22), Vector2(42, 17)])
	_paso([Vector2(56, 16), Vector2(61, 23)], 2.8)
	_paso([Vector2(66, 25), Vector2(61, 26.6)], 3.0)
	rect(65, 21, 69, 24, {"s": 1})
	rect(54, 23, 59, 25, {"s": 1})  # junto a la rampa no queda un hueco sin salida
	# --- orilla este del río, meseta del este y cornisa
	_paso([Vector2(80, 34), Vector2(80, 26), Vector2(73, 25)])
	_paso([Vector2(80, 27), Vector2(96, 28), Vector2(106, 28)], 2.6)
	elipse(118, 29, 13, 6.6, VERDE)
	_paso([Vector2(114, 36), Vector2(116, 28), Vector2(118, 20)])
	elipse(118, 14.6, 12, 6, {"s": 0, "t": Terreno.ROCA})
	rect(115, 3, 121, 10, {"h": 4.8, "s": 0, "t": Terreno.ROCA})  # la boca de la mina entra de verdad en la roca
	_paso([Vector2(118, 20), Vector2(118, 11)], 3.0)
	for x: float in [111, 116]:
		rect(x, 36, x + 1, 39, {"s": 1})  # a los lados de la cuesta no quedan huecos sin salida
	# --- hondonada: hueco que corta la cornisa
	rect(106, 22, 108, 36, {"s": 0, "h": -1.4, "t": Terreno.ROCA})
	rect(108, 23, 109, 33, {"s": 0})
	# --- rincones
	_paso([Vector2(41, 48), Vector2(41, 36)], 2.0)
	elipse(14, 86, 8.5, 6.5, VERDE)
	_paso([Vector2(56, 78), Vector2(56, 87)], 2.4)
	elipse(56, 90, 9.6, 7, VERDE)
	elipse(56, 90, 5, 3.2, SENDA)
	camino([Vector2(29, 78), Vector2(28.6, 85), Vector2(18, 85)], 4.0, {"s": 0, "t": Terreno.BOSQUE})
	rect(92, 63, 101, 71, {"h": 3.6, "s": 0, "t": Terreno.ROCA, "p": Terreno.Pared.NATURAL})
	rect(94, 65, 99, 71, {"h": 0.0, "t": Terreno.TIERRA})
	_paso([Vector2(96.5, 72), Vector2(92, 76)], 2.6)
	elipse(60.6, 35.8, 6.6, 3.4, {"s": 0, "h": 0.0, "t": Terreno.HIERBA})
	rect(54, 33, 68, 39, {"h": 0.0})
	# --- dos peñas altas
	rect(40, 61, 43, 63, {"h": 1.5, "s": 0, "t": Terreno.ROCA, "p": Terreno.Pared.NATURAL})
	rect(123, 25, 126, 27, {"h": 3.9, "s": 0, "t": Terreno.ROCA, "p": Terreno.Pared.NATURAL})
	# --- el río, de norte a sur
	for z in range(-6, 102):
		var x := 70.0 + sin(z * 0.09) * 1.0
		var medio := 3.6 if not (z >= 32 and z < 40) else 4.4
		rect(x - medio, z, x + medio, z + 1, {"h": -1.6, "s": 0, "t": Terreno.ROCA})
	# --- rincón de la orilla este, río arriba: solo se llega por el agua
	rect(73, 15, 80, 20, {"h": 0.0, "s": 0, "t": Terreno.HIERBA})
	# --- la orilla baja, frente al rincón de las piedras
	rect(73, 31, 77, 34, {"h": 0.0, "s": 0, "t": Terreno.HIERBA})
	rect(73, 34, 77, 39, {"h": 0.0, "s": 0, "t": Terreno.HIERBA})


func tinte_en(x: float, z: float) -> Color:
	if Vector2((x - 50) / 19, (z - 12) / 15).length() < 1.0:
		return Color(1.55, 0.78, 0.42)       # otoño alrededor del claro
	if x > 96 and z < 60:
		return Color(0.78, 0.86, 1.22)       # azulado cerca de la mina
	if x < 32 and z > 72:
		return Color(0.98, 0.78, 1.3)        # violeta en la hondonada del sur
	return Color.WHITE


func poblar() -> void:
	entrada(&"robleda", 1.5, 50, PI / 2)
	entrada(&"inicio", 1.5, 50, PI / 2)
	entrada(&"mina", 118, 12.6, 0)
	entrada(&"jardin", 40, 97.4, PI)
	entrada(&"pantano", 100.2, 97, PI)
	salida(100, 100.8, Vector2(7, 1.4), &"pantano", &"bosque")
	salida(-3.0, 50, Vector2(1.6, 7), &"robleda", &"bosque")
	anadir(Susurro.nuevo("bosque", ["Te hablarán de las campanas y de la bestia sin ojos. De quien las afinó, no.",
		"Llevaba un hierro de dos puntas que temblaba solo delante de algunas cosas. Nunca quiso decir de cuáles.",
		"Un día empezó a temblarle a él. Lo enterró, plantó setos encima y les enseñó a moverse. Los setos no han olvidado."]), 7, 50)
	salida(40, 100.6, Vector2(6, 1.4), &"jardin", &"bosque")
	_caminos()
	_cruce()
	_centinela()
	_claro()
	_rio()
	_campamento()
	_prado()
	_ladron()
	_mina()
	_secretos()
	_criaturas()
	_recursos()
	for g: String in Mundo.actual.cerrados:
		var q: Array = ZARZAS[g]
		var z := Zarza.new()
		z.ancho = q[3] + 2.0
		anadir(z, q[0], q[1], 0.0, q[2])
	arbolar()
	hierbas(0.55, 0.045)


func _caminos() -> void:
	agua(Rect2(64, -30, 12, 156), -0.45, Vector2(0.02, 0.6))
	agua(Rect2(105.6, 21, 2.8, 16), -0.6, Vector2(0.0, 0.2))
	puente(63.6, 76.4, 48, 3.6, 0.0)
	puente(63.4, 76.4, 78, 3.6, 0.0)
	puente(64.4, 76.4, 25, 3.2, 2.4)
	rampa(24, 38.4, 4.0, 2.4, 4.6)
	rampa(38, 27.0, 4.0, 2.4, 4.2)
	rampa(80, 40.4, 4.0, 2.4, 4.6)
	rampa(114, 40.6, 4.0, 2.4, 4.8)
	rampa(118, 26.4, 4.0, 2.4, 4.6)
	# del puente del norte al claro: subida hacia el oeste
	rampa(61, 27.0, 3.4, 2.4, 4.2)


func _farol(x: float, z: float) -> void:
	poner("entorno/farol", x, z)


func _cruce() -> void:
	cosa(Cosas.Letrero.nuevo("Poste del bosque", _cartel(), "objetos/cartel", 1.7), 27.4, 47.6, "poste")
	_farol(20.4, 47.4)
	_farol(6, 47.6)
	figura("objetos/estatua", 2.4, 19.4, 53.4, 0.5)
	poner("entorno/banco", 29.4, 53)
	cosa(Cosas.Escala.nueva("bosque_cruce", Vector3(41, 2.4, 32.6), Vector3(41, 0, 35.2)), 41, 32.6)


## En algunas vidas alguien ha dado la vuelta al poste.
func _cartel() -> PackedStringArray:
	if Mundo.actual.mienten.cartel:
		return ["Norte: campamento. Este: el Claro de la Bestia. Sur: Mina del Espejo.", "Alguien ha rayado debajo: «las zarzas se mueven cuando nadie mira». La madera está girada: los clavos son nuevos."]
	return ["Norte: el Claro de la Bestia. Este: Mina del Espejo. Sur: campamento.", "Alguien ha rayado debajo: «las zarzas se mueven cuando nadie mira»."]


func _centinela() -> void:
	escalera(10, 25.2, 3.0, 2.4, 0.0, 0.42)
	for a: Array in [[6.4, 16.2], [13.6, 16.2], [6.9, 20.2], [13.1, 20.2]]:
		figura("objetos/columna", 2.8, a[0], a[1], 0.4)
	muro_rompible(10, 14.6, Vector3i(9, 6, 1), 0.0, 0.6, 41)
	figura("objetos/estandarte", 2.6, 7.6, 15.3)
	figura("objetos/estandarte", 2.6, 12.4, 15.3)
	puntos["centinela"] = punto(10, 18)
	if not Partida.bandera("centinela"):
		var c: Esqueleto = criatura(Esqueleto, 10, 16.8, {"maestro": true, "correa": 11.0})
		c.derrotada.connect(func(_q: Criatura) -> void:
			Partida.marcar("centinela")
			_escudo_del_centinela(c.global_position))
	elif not Partida.tiene_escudo():
		_escudo_del_centinela(punto(10, 17.6))
	cosa(Cosas.Letrero.nuevo("Piedra del centinela", ["«No vence quien más golpea. Vence quien sigue en pie.»"], "objetos/tumba", 1.2), 14.8, 26.4, "piedra centinela")


func _escudo_del_centinela(p: Vector3) -> void:
	var h := Cosas.Hallazgo.nuevo("escudo", "objetos/escudo", func() -> void:
		Partida.aprender(&"bloquear")
		Juego.conversar("", ["Te ajustas el escudo al brazo. Las correas aún guardan la forma de otro.", "Con él aguantas más golpes al cubrirte. Lo tienes en el inventario, con %s. (Bloquear, mantener: %s.)" % [Controles.texto(&"inventario"), Controles.texto(&"bloquear")]], null, Callable(), false))
	add_child(h)
	h.global_position = p


func _claro() -> void:
	var sitios := [Vector2(40.5, 11), Vector2(46, 6.2), Vector2(54.5, 6.2), Vector2(60, 11)]
	for i in 4:
		var c := Campana.new()
		c.clase = Mundo.actual.sitio_campanas[i]
		anadir(c, sitios[i].x, sitios[i].y)
	for p: Vector2 in [Vector2(45, 16.6), Vector2(56.4, 9), Vector2(50.6, 5)]:
		figura("objetos/calaveras", 0.7, p.x, p.y)
	for q: Array in [[44.4, 14.4, 0.8, 2.3, 1.9], [56.2, 13.8, 0.8, 2.1, 2.1], [48.4, 9.0, 0.75, 2.0, 1.8], [51.1, 8.3, 1.5, 2.3, 2.0]]: # x, z, alto, ancho, fondo
		_rocas.append(_roca(q[0], q[1], q[2], q[3], q[4]))
	puntos["claro"] = punto(50, 12)
	cosa(Cosas.Veta.nueva("cristal"), 38.4, 8.4, "cristal claro")
	cosa(Cosas.Cofre.nuevo("pena_oeste", {"traje": "montero"}, ["Alguien subió esto hasta aquí, y no hay huellas de cómo.", "Un jubón verde de montero. Es exactamente de tu talla.", "Puedes cambiarte de ropa desde el inventario."]), 41.5, 61.9, "cofre peña oeste").alcance_y = 0.45 # no se abre desde abajo
	cosa(Cosas.Cofre.nuevo("pena_este", {"cristal": 4, "esencia": 6}, ["Lleva aquí más tiempo que el musgo."]), 124.5, 25.9, "cofre peña este").alcance_y = 0.45
	# la guarida
	if Partida.bandera("bestia_claro"):
		_guarida_vacia()
	else:
		_escucha = criatura(Escucha, 50, 12, {"rocas": _rocas})
		_escucha.derrotada.connect(func(_c: Criatura) -> void:
			Partida.marcar("bestia_claro")
			Remate.crecer("bestia_claro")
			_cascabel(_escucha.global_position + Vector3(0, 0, 1.6))
			_escucha = null
			_vuelven())


var _escucha: Escucha
var _rocas: Array[Node3D] = []     ## las del claro, a las que se puede subir


## Peña llana por arriba. A las bajas se sube de un salto; a la alta, desde otra.
func _roca(x: float, z: float, alto: float, ancho: float, fondo: float) -> Bloque:
	var b := bloque(x, suelo(x, z) + alto, z, Vector3(ancho, alto + 0.3, fondo), "borde", "losa")
	b.tile_arriba = Vector2(2.8, 2.8)
	b.tile_lado = Vector2(2.8, 2.8)
	b.material_lado = PiezasMina.piedra()
	b.material_arriba = b.material_lado
	add_child(Rocalla.alrededor(b, alto, Color(1.25, 1.25, 1.2), Vector2(0.02, 0.16)))
	return b


var _nido: Node3D
var _replicas := {}
var _hubo_pelea := false


## Un claro con trastos de otros y alguien que parece un jefe.
func _ladron() -> void:
	for p: Array in [["barril", 48.2, 86.6], ["caja", 49.3, 86.0], ["caja", 63.4, 86.2], ["barril", 64.4, 87.2]]:
		poner("entorno/" + p[0], p[1], p[2])
	figura("objetos/cofre", 0.9, 63.8, 93.0, 0.35)
	figura("objetos/estatua", 1.9, 48.0, 93.4, 0.4)
	figura("objetos/estandarte", 2.4, 61.0, 84.6)
	_farol(51.4, 84.8)
	puntos["ladron"] = punto(56, 90)
	despejado.append(Rect2(42, 90, 28, 20))
	if Partida.bandera("ladron_vencido"):
		Trofeos.poner(self, "saco", 59, 90)
		cosa(Cosas.Letrero.nuevo("Mirar los trastos", ["No ha vuelto. Los trastos siguen aquí, bien ordenados, cada uno con un papelito.", "En uno pone tu nombre. No hay nada debajo."], ""), 56, 88.6, "trastos")
		return
	var l: Ladron = criatura(Ladron, 56, 90)
	l.derrotada.connect(func(_c: Criatura) -> void: _vuelven())


func _guarida_vacia() -> void:
	_nido = cosa(Cosas.Letrero.nuevo("Guarida", ["Hierba aplastada en círculo. Ya está fría.", "Por primera vez, el claro está en silencio."], ""), 50, 12.0)
	_cascabel(punto(51.4, 13.4))
	Juego.campana_sonada.connect(_replica)


## Lo que la bestia llevaba dentro. Si ya se la había vencido, espera en la guarida vacía.
func _cascabel(p: Vector3) -> void:
	if Partida.sabe(&"doble"):
		return
	var c := VozDeHueso.new()
	add_child(c)
	c.global_position = p


## Con el claro vacío, las cuatro campanas seguidas la llaman otra vez, y viene ya furiosa.
func _replica(clase: String, donde: Vector3) -> void:
	if is_instance_valid(_escucha) or donde.distance_to(punto(50, 12)) > 30.0:
		return
	var ahora := Time.get_ticks_msec()
	_replicas[clase] = ahora
	if _replicas.size() < 4 or _replicas.values().any(func(q: int) -> bool: return ahora - q > 45000):
		return
	_replicas.clear()
	_nido.visible = false
	Juego.sacudir(0.6)
	Sonido.tocar("escucha_ruge", 1.1)
	Efectos.polvo(punto(50, 12), 40, 2.6, 1.4)
	Efectos.grava(punto(50, 12), 40, 7.0)
	_escucha = criatura(Escucha, 50, 12, {"rocas": _rocas})
	_escucha.furia_inicial = 2.0
	_escucha.derrotada.connect(func(_c: Criatura) -> void:
		_escucha = null
		_vuelven())
	_escucha.despertar.call_deferred()


func _vuelven() -> void:
	for v: Vecino in get_tree().get_nodes_in_group(&"vecinos"):
		v.reponer()


func _rio() -> void:
	var v := Vecino.new()
	v.id = "nico"
	v.nombre = "Nico, el pescador"
	v.modelo = "nico"
	v.alto = 1.85
	anadir(v, 79.6, 49.6)
	puntos["nico"] = v.position
	poner("entorno/barril", 80.2, 51.4)
	poner("entorno/caja", 81, 52, 0.3, {"guarda_corazon": true})
	_farol(77.4, 45.4)
	_farol(63.6, 45.4)
	cosa(Cosas.Veta.nueva("hierro"), 89.4, 45.2, "hierro río")
	# piedras para cruzar el río donde es más ancho
	for x: float in [67.45, 71.05]:
		bloque(x, 0.0, 36, Vector3(1.8, 2.0, 1.8), "borde", "losa")


func _campamento() -> void:
	cosa(Cosas.Hoguera.nueva("campamento", "Te calientas junto a la hoguera de Emi. Si caes, despertarás aquí."), 84, 77, "campamento")
	var v := Vecino.new()
	v.id = "emi"
	v.nombre = "Emi, el cazador"
	v.modelo = "emi"
	v.alto = 1.75
	v.paseo = 0.8
	anadir(v, 87.4, 76)
	puntos["emi"] = v.position
	poner("entorno/banco", 81, 80)
	poner("entorno/barril", 79.6, 74.4)
	poner("entorno/caja", 80.6, 74, 0.2)
	poner("entorno/caja", 80.4, 82, 0.5, {"guarda_corazon": true})
	add_child(Tienda.new().en(punto(90.4, 80.6)))
	muro_rompible(96.5, 71.4, Vector3i(9, 8, 1), 0.0, 0.0, 51)
	cosa(Cosas.Cofre.nuevo("campamento", {"esencia": 3, "cristal": 1}, ["Tres esencias de alma y un cristal, bajo una manta con el nombre de Emi bordado.", "Emi dice que esa manta no es suya."]), 96.5, 67, "cofre campamento")


func _prado() -> void:
	puntos["prado"] = punto(45, 66)
	criatura(Disfrazado, 50, 64)
	var m := Mundo.actual.mienten
	for i in 4:
		var p: Vector2 = [Vector2(38, 65), Vector2(42, 69.4), Vector2(46, 62.4), Vector2(53, 68)][i]
		criatura(Conejo, p.x, p.y, {"bestia": m["conejo%d" % i]})
	cosa(Cosas.Veta.nueva("hierro"), 54.4, 62.4, "hierro prado")


func _mina() -> void:
	var p := PiezasMina.new(self)
	p.boca(118, 9.6)
	p.via(118, 3.4, 16.6)
	p.vagoneta(113.4, 14.4, 0.9, 1)
	p.trastos(124.4, 11.6, 4)
	p.trastos(111.2, 12.0, 9)
	var m := muro_rompible(118, 10.9, Vector3i(6, 5, 1), 0.0, 0.45, 61)
	m.material = p.piedra()
	m.ladrillo = Vector3(0.92, 0.5, 0.9)
	p.derrumbe(m)
	for q: Vector3 in [Vector3(115.7, 12.0, 1.4), Vector3(117.0, 12.3, 0.8), Vector3(120.6, 12.0, 1.2)]:
		figura("objetos/rocas", q.z, q.x, q.y)
	salida(118, 7.4, Vector2(5.4, 1.4), &"mina", &"bosque")
	for x: float in [113.0, 123.0]:
		figura("objetos/antorcha", 1.5, x, 11.6, 0.2, {"brillo": 1.6})
	cosa(Cosas.Letrero.nuevo("Boca de la mina", ["Mina del Espejo. La entrada se vino abajo hace años.", "Entre las piedras sale aire frío. Y, si acercas el oído, alguien que respira al mismo tiempo que tú."], "objetos/cartel", 1.6), 122.4, 14, "mina")
	cosa(Cosas.Veta.nueva("hierro"), 109, 14.6, "hierro mina")
	cosa(Cosas.Veta.nueva("hierro"), 127, 15.6, "hierro mina 2")
	cosa(Cosas.Veta.nueva("cristal"), 128, 29, "cristal mina")
	# la sombra que repite su salto
	var e := Eco.new()
	e.hasta = punto(104.6, 28)
	anadir(e, 109.2, 28)
	puntos["eco"] = e.position


func _secretos() -> void:
	# árboles que no son árboles: ni se mueven con el viento ni dan sombra
	var falso := monton("arbol", 6.2, 0.0, false, Color(0.97, 0.78, 1.28))
	for p: Vector2 in [Vector2(21.4, 84), Vector2(23.4, 86), Vector2(25.6, 84.2), Vector2(22.6, 82.8), Vector2(25.0, 86.4), Vector2(27.2, 85.6), Vector2(27, 83), Vector2(28.4, 81.8), Vector2(29.8, 82.6), Vector2(27.4, 81.4), Vector2(30.0, 84.4), Vector2(28.8, 86.6), Vector2(20, 86.2), Vector2(20.2, 83.6)]:
		falso.poner(punto(p.x, p.y), azar.randf_range(0.9, 1.1) * (0.6 if p.y < 83.0 else 1.0)) # los de delante, bajos: que no tapen el camino
	_falso = falso
	cosa(Cosas.Cofre.nuevo("arboleda", {"cristal": 4, "esencia": 4}, ["Dentro hay cristales, almas que no hacen ruido... y una carta.",
		"«Si lees esto, ya has visto que los árboles mienten. La gente también. Y tú, cuando te miras al espejo.»"]), 12, 86, "cofre arboleda")
	for i in 9:
		var a := i * TAU / 9
		figura("objetos/setas", 0.8, 13 + cos(a) * 4.2, 86 + sin(a) * 3.2)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.5, 1.0)
	l.light_energy = 1.6
	l.omni_range = 9.0
	anadir(l, 13, 86, 2.0)
	cosa(Cosas.Cofre.nuevo("piedras", {"plata": 2, "esencia": 2}, ["Dos trozos de plata y dos almas, frías como el río."]), 58, 35, "cofre río")
	cosa(Cosas.Veta.nueva("cristal"), 62, 36.6)
	cosa(Cosas.Cofre.nuevo("orilla", {"plata": 3, "hierro": 3}, ["Plata y hierro, en una caja de aparejos.", "La caja tiene grabado un nombre: Nico. Él jura que nunca ha estado aquí."]), 77.4, 16.8, "cofre orilla")
	cosa(Cosas.Letrero.nuevo("Poste torcido", ["Sur: el agua. Alguien ha tachado el nombre del pueblo.", "Debajo, con otra letra: «ya no hay nadie». Y con otra más: «sí hay»."], "objetos/cartel", 1.6), 103.4, 90, "poste pantano")
	cosa(Cosas.Veta.nueva("cristal"), 98, 27, "cristal cornisa")


## Árboles sueltos junto a los caminos: estos sí se pueden talar. Y un mineral que cuesta.
func _recursos() -> void:
	var n := 0
	for p: Vector2 in [Vector2(9.8, 46.9), Vector2(14.4, 47.6), Vector2(34.6, 46.3), Vector2(58, 45.4), Vector2(21.6, 61.6), Vector2(38, 75.4),
			Vector2(47, 75.3), Vector2(39.4, 69.6), Vector2(90.6, 73), Vector2(82.8, 84), Vector2(102.4, 42.4), Vector2(116.6, 50), Vector2(124, 33), Vector2(21.4, 31)]:
		n += 1
		cosa(Recurso.nuevo("madera", 0.85 + 0.05 * (n % 5)), p.x, p.y, "árbol %d" % n)
	cosa(Recurso.nuevo("plata"), 111, 17.6, "plata mina")


func _criaturas() -> void:
	var m := Mundo.actual.mienten
	for p: Array in [[43, 49, "lobo0"], [103, 45, "lobo1"], [60, 78, "lobo2"], [122, 30, "lobo3"]]:
		criatura(Lobo, p[0], p[1], {"fanfarron": m[p[2]]})
	for p: Array in [[33, 78, true, false], [50, 78.4, false, true], [31, 27, true, false], [14, 50.6, false, false], [88, 58, false, true], [90, 28, true, false], [104, 77, true, false], [57, 47.6, false, false]]:
		criatura(Babosa, p[0], p[1], {"grande": p[2], "charco": p[3]})
	for p: Array in [[27.4, 66], [115.8, 58], [84.6, 57]]:
		criatura(Tocon, p[0], p[1])
	# tocones de verdad, para que no se sepa cuál es cuál
	for p: Array in [[21.6, 68], [58, 80.6], [36.6, 50.6], [112.4, 55], [92, 49.4], [43.4, 26.6], [74.8, 81.4], [99, 74.6]]:
		figura("criaturas/tocon", 0.8, p[0], p[1], 0.35)
	if Ambiente.es_de_noche(): # de noche el bosque es de otros
		for p: Array in [[26, 44], [64, 80], [92, 62], [110, 44]]:
			criatura(Esqueleto, p[0], p[1])


var _falso: Monton


## La luz del farol enseña lo que hay detrás de los árboles que no son.
func _process(delta: float) -> void:
	super(delta)
	if _falso:
		_falso.visible = Farol.alumbra(punto(25, 84)) < 0.3
	# si la bestia se vuelve a dormir, la gente sale de su escondite
	if is_instance_valid(_escucha):
		if _hubo_pelea and not _escucha.despierta():
			_vuelven()
		_hubo_pelea = _escucha.despierta()


## Delante del claro solo hay matas: en una pelea no puede haber copas tapando a la bestia.
func _tapa_algo(x: float, z: float) -> bool:
	return super(x, z) or (x > 35 and x < 65 and z > 14 and z < 28)
