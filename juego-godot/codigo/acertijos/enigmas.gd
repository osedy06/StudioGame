class_name Enigmas
## Inventa los laberintos y acertijos de cada vida y comprueba que se pueden resolver. Solo cuentas: no dibuja nada.
## Aviso: este archivo cuenta soluciones.

const N := Vector2i(0, -1)
const S := Vector2i(0, 1)
const O := Vector2i(-1, 0)
const E := Vector2i(1, 0)
const LADOS: Array[Vector2i] = [E, O, S, N]

const NOMBRES := ["losas", "luz", "piedras", "voces"]  ## los cuatro que abren la puerta de las Salas


static func _azar(vida: int, que: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d" % [que, vida])
	return r


static func barajar(a: Array, r: RandomNumberGenerator) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b


static func resuelto(que: String) -> bool:
	return Partida.bandera(bandera(que))


## La luz y las piedras se hicieron más difíciles después de la 0.25: quien ya resolvió las de antes tiene estas por resolver.
static func bandera(que: String) -> String:
	return "acertijo_" + que + ("_2" if que in ["luz", "piedras"] else "")


# ---- Laberinto de setos ------------------------------------------------------------------------------
# Celdas unidas por pasos. Algunos pasos tienen un seto rojo o azul: cuando los rojos están fuera, los azules están
# hundidos, y al pisar una losa se cambian.

const SETOS := Vector2i(8, 6)
const PUERTA_SETOS := Vector2i(3, 0)


## {pasos: {[a, b]: true}, setos: {[a, b]: 0 rojo | 1 azul}, losas: [celdas], meta: celda, pisadas: int, ruta: [[celda, pisa]]}
static func setos(vida: int) -> Dictionary:
	var aj := AjustesAcertijos.leer()
	var r := _azar(vida, "setos")
	var mejor := {}
	for intento in 3000:
		var l := _setos_al_azar(r, aj)
		var s := resolver_setos(l, [PUERTA_SETOS, 0], l.meta)
		if s.is_empty():
			continue
		if mejor.is_empty() or s.pisadas > mejor.pisadas:
			mejor = l.merged(s)
		if mejor.pisadas >= aj.setos_pisadas_minimas:
			break
	return mejor


static func clave_paso(a: Vector2i, b: Vector2i) -> Array:
	return [a, b] if a.y < b.y or (a.y == b.y and a.x < b.x) else [b, a]


static func _dentro_setos(c: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, SETOS).has_point(c)


static func _setos_al_azar(r: RandomNumberGenerator, aj: AjustesAcertijos) -> Dictionary:
	var pasos := {}
	var visto := {PUERTA_SETOS: true}
	var pila: Array[Vector2i] = [PUERTA_SETOS]
	while not pila.is_empty():
		var c := pila[-1]
		var libres := LADOS.filter(func(d: Vector2i) -> bool: return _dentro_setos(c + d) and not visto.has(c + d))
		if libres.is_empty():
			pila.pop_back()
			continue
		var n: Vector2i = c + libres[r.randi_range(0, libres.size() - 1)]
		pasos[clave_paso(c, n)] = true
		visto[n] = true
		pila.append(n)
	var meta := Vector2i(r.randi_range(0, SETOS.x - 1), SETOS.y - 1)
	# en el camino a la meta se alternan los colores: cada seto obliga a buscar otra losa
	var ruta: Array = resolver_setos({"pasos": pasos, "setos": {}, "losas": []}, [PUERTA_SETOS, 0], meta).ruta
	var tramo := []
	for i in ruta.size() - 1:
		tramo.append(clave_paso(ruta[i][0], ruta[i + 1][0]))
	var setos_l := {}
	var cuenta := [0, 0]
	var trozo := tramo.size() / aj.setos_pisadas_minimas
	for i in aj.setos_pisadas_minimas:
		if trozo > 0:
			setos_l[tramo[i * trozo + r.randi_range(0, trozo - 1)]] = i % 2
			cuenta[i % 2] += 1
	for i in 2: # algunas vueltas, para que no todo sea ir y volver
		var c := Vector2i(r.randi_range(0, SETOS.x - 2), r.randi_range(0, SETOS.y - 2))
		pasos[clave_paso(c, c + (E if r.randf() < 0.5 else S))] = true
	for k: Array in barajar(pasos.keys(), r):
		var color := 0 if cuenta[0] < cuenta[1] else 1
		if not setos_l.has(k) and not k in tramo and cuenta[color] < aj.setos_por_color:
			setos_l[k] = color
			cuenta[color] += 1
	var losas_l: Array[Vector2i] = []
	while losas_l.size() < aj.losas_del_jardin:
		var c := Vector2i(r.randi_range(0, SETOS.x - 1), r.randi_range(0, SETOS.y - 1))
		if c != PUERTA_SETOS and not c in losas_l:
			losas_l.append(c)
	return {"pasos": pasos, "setos": setos_l, "losas": losas_l, "meta": meta}


## El camino con menos pisadas desde un estado [celda, qué color está hundido] hasta una celda. Vacío si no hay.
## Todo se puede desandar, así que nunca hay un sitio del que no se pueda volver.
static func resolver_setos(l: Dictionary, desde: Array, meta: Vector2i) -> Dictionary:
	var coste := {desde: 0}
	var de := {}
	var capa := [desde]
	var pisadas := 0
	while not capa.is_empty():
		var sigue := []
		var i := 0
		while i < capa.size(): # con las mismas pisadas, todo lo que se alcanza andando
			var e: Array = capa[i]
			i += 1
			if e[0] == meta:
				var ruta := [e]
				while de.has(ruta[0]):
					ruta.push_front(de[ruta[0]])
				return {"pisadas": pisadas, "ruta": ruta}
			for d in LADOS:
				var n: Vector2i = e[0] + d
				var k := clave_paso(e[0], n)
				if not l.pasos.has(k) or (l.setos.has(k) and l.setos[k] == e[1]):
					continue # el color 0 está fuera en el estado 0, y el 1 en el estado 1
				var q := [n, e[1]]
				if not coste.has(q):
					coste[q] = pisadas
					de[q] = e
					capa.append(q)
			if e[0] in l.losas:
				var q := [e[0], 1 - e[1]]
				if not coste.has(q):
					sigue.append([q, e])
		capa = []
		pisadas += 1
		for s: Array in sigue:
			if not coste.has(s[0]):
				coste[s[0]] = pisadas
				de[s[0]] = s[1]
				capa.append(s[0])
	return {}


# ---- El suelo que cede ---------------------------------------------------------------------------------

const LOSAS := Vector2i(7, 6)


## {camino: [celdas]}
## Se entra por el este. El camino nunca se toca a sí mismo de lado: solo se puede leer de una manera.
static func losas(vida: int) -> Dictionary:
	var aj := AjustesAcertijos.leer()
	var r := _azar(vida, "losas")
	while true:
		var c := Vector2i(LOSAS.x - 1, r.randi_range(0, LOSAS.y - 1))
		var camino: Array[Vector2i] = [c]
		while c.x > 0:
			var libres := LADOS.filter(func(d: Vector2i) -> bool:
				var n := c + d
				if not Rect2i(Vector2i.ZERO, LOSAS).has_point(n) or n in camino or (n.x == LOSAS.x - 1):
					return false
				return LADOS.filter(func(q: Vector2i) -> bool: return n + q in camino).size() == 1)
			if libres.is_empty():
				break
			c += libres[r.randi_range(0, libres.size() - 1)]
			camino.append(c)
		if c.x == 0 and camino.size() >= aj.camino_minimo and camino.size() <= aj.camino_maximo:
			return {"camino": camino}
	return {}


# ---- La luz y los espejos ----------------------------------------------------------------------------------

const LUZ := Vector2i(7, 5)


## Los espejos van en cadenas: al girar uno gira también el siguiente de la suya. Así no vale seguir el rayo y arreglarlos
## de uno en uno: hay que saber cómo tienen que quedar todos y pensar cuáles se tocan.
## {entra: columna, espejos: {celda: 0 "\\" | 1 "/"}, arrastra: {celda: celda}, mentiroso: celda, cristales: [celdas],
## solucion: {celda: 0|1}, toca: [celdas que hay que girar], giros: int}
static func luz(vida: int) -> Dictionary:
	var aj := AjustesAcertijos.leer()
	var r := _azar(vida, "luz")
	var todas := []
	for x in LUZ.x:
		for y in LUZ.y:
			todas.append(Vector2i(x, y))
	while true:
		var entra := r.randi_range(1, LUZ.x - 2)
		var sitio := barajar(todas, r).slice(0, aj.espejos)
		var esp := {}
		for c: Vector2i in sitio:
			esp[c] = r.randi_range(0, 1)
		var mentiroso: Vector2i = sitio[0]
		var rayo := trazar_luz(entra, esp, mentiroso)
		if not mentiroso in rayo.pasa or rayo.rebotes < aj.rebotes_minimos:
			continue
		var unicas := []
		for c: Vector2i in rayo.pasa:
			if not esp.has(c) and not c in unicas:
				unicas.append(c)
		if unicas.size() < aj.cristales_de_luz * 2:
			continue
		var cris := []
		for i in aj.cristales_de_luz:
			cris.append(unicas[(i + 1) * unicas.size() / aj.cristales_de_luz - 1])
		# cadenas: cada espejo arrastra al más cercano de los que quedan
		var orden := [sitio[r.randi_range(0, sitio.size() - 1)]]
		var quedan := sitio.filter(func(c: Vector2i) -> bool: return c != orden[0])
		while not quedan.is_empty():
			var de: Vector2i = orden[-1]
			quedan.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return [(a - de).length_squared(), a] < [(b - de).length_squared(), b])
			orden.append(quedan.pop_front())
		var arrastra := {}
		for i in orden.size() - 1:
			if i % aj.cadena_de_espejos != aj.cadena_de_espejos - 1:
				arrastra[orden[i]] = orden[i + 1]
		# todas las formas de dejarlos: cuántas valen
		var buenas := []
		var m := orden.find(mentiroso)
		for n in 1 << orden.size():
			if n >> m & 1: # el mentiroso da igual cómo esté
				continue
			var prueba := {}
			for i in orden.size():
				prueba[orden[i]] = (n >> i) & 1
			var t := trazar_luz(entra, prueba, mentiroso)
			if cris.all(func(c: Vector2i) -> bool: return c in t.pasa):
				buenas.append(n)
				buenas.append(n | 1 << m)
				if buenas.size() > 4:
					break
		if buenas.size() > 4:
			continue
		for intento in 40:
			var n := r.randi_range(0, (1 << orden.size()) - 1)
			var toca := []
			var cual := 0
			for b: int in buenas:
				var estos := _que_tocar(orden, arrastra, b ^ n)
				if toca.is_empty() or estos.size() < toca.size():
					toca = estos
					cual = b
			var ini := {}
			var sol := {}
			for i in orden.size():
				ini[orden[i]] = (n >> i) & 1
				sol[orden[i]] = (cual >> i) & 1
			var ya := trazar_luz(entra, ini, mentiroso)
			if toca.size() < aj.giros_minimos or cris.filter(func(c: Vector2i) -> bool: return c in ya.pasa).size() > 1:
				continue
			return {"entra": entra, "espejos": ini, "arrastra": arrastra, "mentiroso": mentiroso, "cristales": cris, "solucion": sol, "toca": toca, "giros": toca.size()}
	return {}


## Qué espejos hay que girar para que cambien justo los de `cambian` (un bit por espejo, en el orden de las cadenas).
static func _que_tocar(orden: Array, arrastra: Dictionary, cambian: int) -> Array:
	var toca := []
	var viene := 0
	for i in orden.size():
		var si := ((cambian >> i) & 1) ^ viene
		if si:
			toca.append(orden[i])
		viene = si if arrastra.has(orden[i]) else 0
	return toca


## Por qué celdas pasa la luz, que entra por el norte. puntos: esquinas del rayo; el último ya está fuera de la cuadrícula.
static func trazar_luz(entra: int, esp: Dictionary, mentiroso: Vector2i) -> Dictionary:
	var c := Vector2i(entra, -1)
	var d := S
	var pasa: Array[Vector2i] = []
	var esquinas: Array[Vector2i] = [c]
	var rebotes := 0
	for i in 200:
		c += d
		if not Rect2i(Vector2i.ZERO, LUZ).has_point(c):
			break
		pasa.append(c)
		if esp.has(c) and c != mentiroso:
			d = Vector2i(d.y, d.x) if esp[c] == 0 else Vector2i(-d.y, -d.x)
			esquinas.append(c)
			rebotes += 1
	esquinas.append(c)
	return {"pasa": pasa, "puntos": esquinas, "rebotes": rebotes}


# ---- Piedras que se empujan ------------------------------------------------------------------------------------

## "#" columna, "P" piedra, "o" hueco del suelo. Se entra por arriba a la derecha. Buscados por ordenador probando todas
## las jugadas: todos tienen solución y ninguno sale en menos de 24 empujones.
const PIEDRAS := ["o....../....#P#/o#..P../.#.P.../o..#..#", ".##..../..##.o./.P.#o../..P..../.o.P...", "...#.../.o....#/o.#..P#/...#P../.oP....",
	"#.#..../....PP./...#.P#/.#.o.../o.o.#..", "..P..o./o.P..../##.P#.o/.....#./.....#.", "....#../..#.PP#/....P../o..##../o...o.#",
	"o...#../.....P#/..#.P../o.#..P./.o#....", ".#o..#./oo...../...##P./..P..P./.##...#", "o....P./#P...../...#.#./..P#..o/...#.#o",
	".###.../.P.P.P./ooo.#../#....../.......", "#.o..../.P..#o./.P###.#/....P.o/...#...", "...o.o./..###../.P...../.PP#.o./....#..",
	"......./..o#PP#/.....P./..#.##./.....oo", "o.#..#./o....../..#..P#/...#PP./.....o."]


static func piedras(vida: int) -> Dictionary:
	return leer_piedras(PIEDRAS[barajar(range(PIEDRAS.size()), _azar(0, "piedras"))[vida % PIEDRAS.size()]])


static func leer_piedras(nivel: String) -> Dictionary:
	var d := {"columnas": [], "piedras": [], "huecos": [], "tamano": Vector2i.ZERO}
	var filas := nivel.split("/")
	d.tamano = Vector2i(filas[0].length(), filas.size())
	for y in filas.size():
		for x in filas[y].length():
			match filas[y][x]:
				"#": d.columnas.append(Vector2i(x, y))
				"P": d.piedras.append(Vector2i(x, y))
				"o": d.huecos.append(Vector2i(x, y))
	return d


static func puerta_piedras(d: Dictionary) -> Vector2i:
	return Vector2i(d.tamano.x - 1, -1)


## Celdas a las que se llega andando desde la puerta con las piedras puestas así.
static func anda_piedras(d: Dictionary, piedras_en: Array) -> Dictionary:
	var ini := puerta_piedras(d)
	var visto := {ini: true}
	var pila := [ini]
	while not pila.is_empty():
		var c: Vector2i = pila.pop_back()
		for l in LADOS:
			var n := c + l
			if visto.has(n) or n in piedras_en or n in d.columnas or not Rect2i(Vector2i.ZERO, d.tamano).has_point(n):
				continue
			visto[n] = true
			pila.append(n)
	return visto


## ¿Se puede empujar esta piedra hacia ahí? Nunca se deja que alguien se emparede: tiene que poder volver a la puerta.
static func empuja(d: Dictionary, piedras_en: Array, cual: Vector2i, hacia: Vector2i) -> bool:
	var a := cual + hacia
	if not Rect2i(Vector2i.ZERO, d.tamano).has_point(a) or a in piedras_en or a in d.columnas:
		return false
	var luego := piedras_en.duplicate()
	luego[luego.find(cual)] = a
	return anda_piedras(d, luego).has(cual)


## Los empujones [piedra, hacia] que lo resuelven, con los menos posibles. Solo lo usan las pruebas.
static func resolver_piedras(d: Dictionary) -> Array:
	var ordena := func(a: Array) -> Array:
		var b := a.duplicate()
		b.sort()
		return b
	var meta: Array = ordena.call(d.huecos)
	var ini: Array = ordena.call(d.piedras)
	var de := {ini: null}
	var cola := [ini]
	var i := 0
	while i < cola.size():
		var e: Array = cola[i]
		i += 1
		if e == meta:
			var pasos := []
			while de[e] != null:
				pasos.push_front(de[e].slice(1))
				e = de[e][0]
			return pasos
		var anda := anda_piedras(d, e)
		for p: Vector2i in e:
			for l in LADOS:
				if anda.has(p - l) and empuja(d, e, p, l):
					var s := e.duplicate()
					s[s.find(p)] = p + l
					s = ordena.call(s)
					if not de.has(s):
						de[s] = [e, p, l]
						cola.append(s)
	return []


# ---- Las voces ---------------------------------------------------------------------------------------------------

const VOCES := 5


## {tono: [nota de cada cristal, por tamaño], cantos: [[notas] por ronda]}. El tamaño no dice cómo suena.
static func voces(vida: int) -> Dictionary:
	var r := _azar(vida, "voces")
	var tono := barajar(range(VOCES), r)
	while tono == range(VOCES) or tono == [4, 3, 2, 1, 0]:
		tono = barajar(range(VOCES), r)
	var cantos := []
	for cuantas: int in AjustesAcertijos.leer().notas_por_ronda:
		var canto := []
		while canto.size() < cuantas:
			var n := r.randi_range(0, VOCES - 1)
			if canto.is_empty() or canto[-1] != n:
				canto.append(n)
		cantos.append(canto)
	return {"tono": tono, "cantos": cantos}


# ---- Los cruces --------------------------------------------------------------------------------------------------

const SALIDAS: Array[Vector2i] = [N, E, O]


## Una pareja por cruce: [por dónde entra el aire, por dónde se va]. Hay que ir contra el aire: viene de fuera.
static func cruces(vida: int) -> Array:
	var r := _azar(vida, "cruces")
	var s := []
	while s.size() < AjustesAcertijos.leer().cruces:
		var q := barajar(SALIDAS, r)
		if s.size() > 1 and s[-1][0] == q[0] and s[-2][0] == q[0]:
			continue
		s.append([q[0], q[1]])
	return s


# ---- La estatua que pregunta ------------------------------------------------------------------------------------------

## Pregunta, respuesta y tres que no son.
const PREGUNTAS := [
	["Cuanto más me quitas, más grande soy.", "Un agujero", "El hambre", "Una deuda", "El miedo"],
	["Con el sol voy pegada a ti. Al mediodía me escondo debajo. De noche me voy con otra.", "Tu sombra", "Tu capa", "La luna", "Tu espada"],
	["Me rompes con solo decir mi nombre.", "El silencio", "Una promesa", "El hielo", "Un hechizo"],
	["Tengo ríos sin agua, bosques sin leña y pueblos sin nadie.", "Un mapa", "Un sueño", "El invierno", "La otra orilla"],
	["Si me guardas, existo. Si me compartes, dejo de serlo.", "Un secreto", "Un tesoro", "El pan", "Una herida"],
	["Es tuyo y casi nunca lo usas. Los demás lo gastan sin pedirte permiso.", "Tu nombre", "Tu dinero", "Tu casa", "Tu tiempo"],
	["Siempre estoy a punto de llegar y nadie me ha visto nunca.", "Mañana", "La muerte", "El viento", "La lluvia"],
	["Lleno la cueva entera y no peso nada. Una vela me echa.", "La oscuridad", "El aire", "El eco", "El agua"],
	["Contesto a todo el mundo y nunca he empezado una conversación.", "El eco", "El tabernero", "El espejo", "Un loro"],
	["Quien me hace no me quiere. Quien me compra no me usa. Quien me usa no lo sabe.", "Un ataúd", "Una cuna", "Una mentira", "Una trampa"],
	["Cuantas más das, más dejas atrás.", "Pisadas", "Monedas", "Gracias", "Órdenes"],
	["Digo la verdad al revés, y aun así me crees cada mañana.", "El espejo", "El gallo", "Un vecino", "El sol"]]


## Las preguntas de un intento: {texto, opciones, buena}. Si se falla, la próxima vez son otras.
static func preguntas(vida: int, intento: int) -> Array:
	var r := _azar(vida * 1000 + intento, "preguntas")
	var cuantas := AjustesAcertijos.leer().preguntas_seguidas
	var orden := barajar(range(PREGUNTAS.size()), _azar(vida, "orden"))
	var s := []
	for i in cuantas:
		var p: Array = PREGUNTAS[orden[(intento * cuantas + i) % orden.size()]]
		s.append({"texto": p[0], "buena": p[1], "opciones": barajar(p.slice(1), r)})
	return s
