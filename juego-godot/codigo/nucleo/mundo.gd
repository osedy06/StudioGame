class_name Mundo
## El mundo de cada vida. Al caer se baraja: zarzas, vecinos, pistas y qué criaturas engañan.
## Cada baraja se comprueba: siempre hay camino a todas partes y las pistas tienen una sola solución.
## Aviso: este archivo cuenta soluciones.

const LLAMAS := ["sol", "luna", "rosa", "corona"]
const DE_LLAMA := {
	"sol": ["quien le daba la luz del día", "el que calentaba sus mañanas"],
	"luna": ["la que velaba sus noches", "la pálida compañera de la oscuridad"],
	"rosa": ["la flor de su jardín", "la que escondía espinas"],
	"corona": ["el oro que pesaba en su frente", "lo que llevaba sobre la cabeza"]}
const CAMPANAS := ["bronce", "plata", "hierro", "hueso"]

## Caminos del bosque que una zarza puede cerrar, y qué lugares une cada uno.
const PASOS := {"G1": ["cruce", "claro"], "G2": ["cruce", "rio"], "G3": ["cruce", "campamento"], "G4": ["rio", "mina"],
	"G5": ["campamento", "mina"], "G6": ["rio", "campamento"], "G7": ["rio", "claro"]}

static var actual: Mundo

var vida := 0
var cerrados: Array = []         ## zarzas de esta vida
var orden_reina: Array = []
var sitio_llamas: Array = []     ## qué dibujo hay en cada pebetero de su sala
var grietas_espejo: Array[Vector2] = [] ## suelo flojo en la sala del Caballero, medido desde su centro
var pista_reina := {}            ## por vecino
var campanas_buenas: Array = []
var pista_campana := {}
var sitio_campanas: Array = []
var casas := {}                  ## vecino -> número de sitio en Robleda
var mienten := {}                ## criatura -> si engaña
var _r := RandomNumberGenerator.new()


static func crear(n: int) -> Mundo:
	var m := Mundo.new()
	m._preparar(n)
	actual = m
	return m


func _preparar(n: int) -> void:
	vida = n
	_r.seed = n * 7919 + 101
	_reina()
	_campanas()
	var aparte := RandomNumberGenerator.new() # con su propio azar, para no cambiar lo demás
	aparte.seed = n * 6151 + 29
	sitio_llamas = LLAMAS.duplicate()
	for i in range(3, 0, -1):
		var j := aparte.randi_range(0, i)
		var x: String = sitio_llamas[i]
		sitio_llamas[i] = sitio_llamas[j]
		sitio_llamas[j] = x
	grietas_espejo = _grietas(aparte)
	cerrados = ["G3", "G5"] if n == 0 else []
	while cerrados.is_empty():
		var c := _barajar(PASOS.keys()).slice(0, 2)
		if todo_unido(c):
			cerrados = c
	var sitios := range(8) if n == 0 else _barajar(range(8))
	sitios.erase(7) # uno menos que antes, y el azar de lo demás no cambia
	for i in 3:
		casas[["marta", "tobias", "lia"][i]] = sitios[i]
	for i in 6:
		mienten["lobo%d" % i] = i % 2 == 0 if n == 0 else _r.randf() < 0.5
		mienten["conejo%d" % i] = i % 2 == 0 if n == 0 else _r.randf() < 0.5
	mienten["cartel"] = n > 0 and _r.randf() < 0.5


func _barajar(a: Array) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := _r.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b


## ¿Se llega a todos los lugares del bosque con estos pasos cerrados?
static func todo_unido(cierra: Array) -> bool:
	var vistos := {"cruce": true}
	var pila := ["cruce"]
	while not pila.is_empty():
		var v: String = pila.pop_back()
		for g: String in PASOS:
			var p: Array = PASOS[g]
			if g in cierra or not v in p:
				continue
			var otro: String = p[1] if p[0] == v else p[0]
			if not vistos.has(otro):
				vistos[otro] = true
				pila.append(otro)
	return vistos.size() == 5


# ---- La Reina: tres pistas, un solo orden --------------------------------------------------------

func _cumple(f: Array, o: Array) -> bool:
	var i := o.find(f[1])
	match f[0]:
		"primera": return i == 0
		"ultima": return i == 3
		"no_primera": return i != 0
		"no_ultima": return i != 3
		"sigue": return o.find(f[2]) == i + 1
		"antes": return i < o.find(f[2])
	return false


func _ordenes(a: Array) -> Array:
	if a.size() < 2:
		return [a]
	var s := []
	for x: String in a:
		var resto := a.filter(func(y: String) -> bool: return y != x)
		for r: Array in _ordenes(resto):
			s.append([x] + r)
	return s


func _reina() -> void:
	orden_reina = ["sol", "rosa", "luna", "corona"] if vida == 0 else _barajar(LLAMAS)
	var ciertas := []
	for a: String in LLAMAS:
		for t: String in ["primera", "ultima", "no_primera", "no_ultima"]:
			ciertas.append([t, a])
		for b: String in LLAMAS:
			if a != b:
				ciertas.append(["sigue", a, b])
				ciertas.append(["antes", a, b])
	ciertas = ciertas.filter(func(f: Array) -> bool: return _cumple(f, orden_reina))
	var todos := _ordenes(LLAMAS)
	var tres := [["primera", "sol"], ["ultima", "corona"], ["sigue", "rosa", "luna"]] if vida == 0 else []
	while tres.is_empty():
		var p := _barajar(ciertas).slice(0, 3)
		if todos.filter(func(o: Array) -> bool: return p.all(func(f: Array) -> bool: return _cumple(f, o))).size() == 1:
			tres = p
	var quien := ["marta", "bruno", "tobias"] if vida == 0 else _barajar(["marta", "bruno", "tobias"])
	for i in 3:
		pista_reina[quien[i]] = _decir_llama(tres[i])


func _decir_llama(f: Array) -> String:
	var a: String = DE_LLAMA[f[1]][_r.randi_range(0, 1)]
	var b: String = DE_LLAMA[f[2]][_r.randi_range(0, 1)] if f.size() > 2 else ""
	var mayus := func(t: String) -> String: return t[0].to_upper() + t.substr(1)
	match f[0]:
		"primera": return "Mi abuela cantaba: «Antes que nadie, %s le dio la espalda»." % a
		"ultima": return "Dicen que %s fue lo último que le quedó... y lo último que la traicionó." % a
		"sigue": return "%s nunca hacía nada sola: esperaba a que %s diera el primer paso, y entonces la seguía." % [mayus.call(b), a]
		"antes": return "De algo estoy seguro: %s la traicionó antes que %s." % [a, b]
		"no_primera": return "%s no fue la primera traición. Tardó en llegar." % mayus.call(a)
	return "%s no fue la última traición. Hubo quien esperó más." % mayus.call(a)


# ---- Las campanas del claro: dos hieren, dos alimentan ---------------------------------------------

func _suena(f: Array, buenas: Array) -> bool:
	var a: bool = f[1] in buenas
	match f[0]:
		"odia": return a
		"ama": return not a
		"igual": return a == (f[2] in buenas)
	return a != (f[2] in buenas)


func _campanas() -> void:
	var parejas := []
	var ciertas := []
	for i in 4:
		ciertas.append(["odia", CAMPANAS[i]])
		ciertas.append(["ama", CAMPANAS[i]])
		for j in range(i + 1, 4):
			parejas.append([CAMPANAS[i], CAMPANAS[j]])
			ciertas.append(["igual", CAMPANAS[i], CAMPANAS[j]])
			ciertas.append(["distinta", CAMPANAS[i], CAMPANAS[j]])
	campanas_buenas = ["hierro", "hueso"] if vida == 0 else parejas[_r.randi_range(0, 5)]
	ciertas = ciertas.filter(func(f: Array) -> bool: return _suena(f, campanas_buenas))
	var tres := []
	while tres.is_empty():
		var p := _barajar(ciertas).slice(0, 3)
		if p.filter(func(f: Array) -> bool: return f[0] == "odia").size() > 1:
			continue
		if parejas.filter(func(c: Array) -> bool: return p.all(func(f: Array) -> bool: return _suena(f, c))).size() == 1:
			tres = p
	var quien := ["nico", "emi", "disfrazado"] if vida == 0 else _barajar(["nico", "emi", "disfrazado"])
	for i in 3:
		pista_campana[quien[i]] = _decir_campana(tres[i])
	sitio_campanas = _barajar(CAMPANAS)


func _decir_campana(f: Array) -> String:
	match f[0]:
		"odia": return "En una aldea que ya no existe clavaban %s en las puertas las noches sin luna. Esas fueron las únicas que amanecieron sin arañazos." % f[1]
		"ama": return "A un viejo pastor lo enterraron con su cencerro de %s. Por la mañana la tierra estaba abierta, y el cencerro, lamido." % f[1]
		"igual": return "Dos hermanas cruzaron el claro cantando, una con un collar de %s y la otra de %s. Unos cuentan que volvieron las dos, y otros, que ninguna. Nadie cuenta otra cosa." % [f[1], f[2]]
	return "Dos hermanos cruzaron el claro de noche, uno con un amuleto de %s y el otro de %s. Al día siguiente su madre puso un solo plato en la mesa." % [f[1], f[2]]


## Cinco al fondo de la sala y tres del lado de la puerta. Desde donde hay que ponerse para llevarlo a una del fondo
## (justo enfrente, o en la esquina contraria) nunca se pisa otra.
func _grietas(r: RandomNumberGenerator) -> Array[Vector2]:
	var q: Array[Vector2] = []
	var intentos := 0
	while q.size() < 8:
		intentos += 1
		if intentos > 600: # se quedó sin sitio: vuelve a empezar
			q.clear()
			intentos = 0
		var fondo := q.size() < 5
		var p := Vector2(r.randf_range(-8.6, 8.6), r.randf_range(-5.4, -1.9) if fondo else r.randf_range(1.2, 4.8))
		var vale := not (not fondo and absf(p.x) < 1.8 and p.y > 2.5) # delante de la puerta, no
		for o in q:
			vale = vale and p.distance_to(o) > 2.7
			if not fondo and o.y < 0.0:
				vale = vale and p.distance_to(Vector2(o.x, -o.y)) > 1.7 and p.distance_to(-o) > 1.7
		if vale:
			q.append(p)
	return q
