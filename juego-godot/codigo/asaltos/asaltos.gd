class_name Asaltos
extends Node
## Los ataques a Robleda. Viven en la partida (Partida.ciudad) y no en la zona cargada: siguen pasando aunque el héroe
## esté lejos, y cada zona lo cuenta a su manera (senales.gd). Lo pone principal.gd una sola vez.
## También lleva lo que cada vecino piensa del héroe. Nunca se enseña: se nota en cómo hablan y en si premian.
## Aviso: los archivos de esta carpeta cuentan cómo se vence a cada mini jefe.

const VECINOS := ["marta", "bruno", "tobias", "lia", "rosa", "tomas", "ines"]
const MONSTRUOS := {"madre": "res://codigo/asaltos/madre.gd", "manada": "res://codigo/asaltos/manada.gd", "apagaluces": "res://codigo/asaltos/apagaluces.gd"}
## Los que pueden acompañar al mini jefe, y con cuál no van: con esos taparían la pista de su truco.
const ESCOLTA := {"esqueleto": "", "tocon": "", "babosa": "madre", "murcielago": "apagaluces", "lobo": "manada"}
const CLASES := {"esqueleto": "res://codigo/criaturas/esqueleto.gd", "tocon": "res://codigo/criaturas/tocon.gd", "babosa": "res://codigo/criaturas/babosa.gd",
	"murcielago": "res://codigo/criaturas/murcielago.gd", "lobo": "res://codigo/criaturas/lobo.gd"}
## Dónde atacan: casa, quien vive en ella, sitio desde el que la golpean y pared que golpean.
const SITIOS := {
	"taberna": {"casa": &"taberna", "vive": "marta", "en": Vector2(-5.6, -6.7), "pared": Vector2(-5.6, -9.3)},
	"plaza": {"casa": &"cabana", "vive": "tobias", "en": Vector2(10.6, -6.7), "pared": Vector2(10.6, -9.3)},
	"sureste": {"casa": &"casa_plaza_sur", "vive": "rosa", "en": Vector2(11.4, 15.6), "pared": Vector2(14.0, 15.6)},
	"forja": {"casa": &"herreria", "vive": "bruno", "en": Vector2(32.0, 4.8), "pared": Vector2(32.0, 2.2)},
	"norte": {"casa": &"casa_norte_2", "vive": "", "en": Vector2(21.0, -10.4), "pared": Vector2(21.0, -13)},
	"noroeste": {"casa": &"casa_norte_1", "vive": "ines", "en": Vector2(-29.0, -11.4), "pared": Vector2(-29.0, -14)},
	"oeste": {"casa": &"casa_oeste_2", "vive": "lia", "en": Vector2(-27.0, 4.2), "pared": Vector2(-27.0, 1.5)},
	"este": {"casa": &"casa_este_1", "vive": "tomas", "en": Vector2(33.0, 24.6), "pared": Vector2(33.0, 22.0)}}
## Segundos desde que empieza en que se repiten las señales. Pocas: nada de ruido constante.
const TOQUES := [0.0, 14.0, 42.0, 90.0, 150.0]

static var ajustes: AjustesAsaltos = load("res://datos/ajustes_asaltos.tres")

var bicho: MiniJefe
var barra := BarraCasa.new()
var escolta: Array[Criatura] = []
var _zona: Zona
var _en_zona := 0.0
var _antes := -1.0
var _rotos := {}          ## faroles rotos en la pelea -> segundos para volver


# ---- Aprecio -------------------------------------------------------------------------------------------

## Deja lista la ciudad de esta vida: en cada una caes bien a gente distinta, y a uno no hay quien lo convenza.
static func al_dia() -> Dictionary:
	var c := Partida.ciudad
	if c.has("aprecio") and int(c.vida) == Partida.vida:
		return c
	for casa: String in c.get("danos", {}):
		Partida.poner_estado_edificio(StringName(casa), Edificio.Estado.ENTERO)
	var r := RandomNumberGenerator.new()
	r.seed = Partida.vida * 4409 + 17
	var gente := VECINOS.duplicate()
	for i in range(gente.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x: String = gente[i]
		gente[i] = gente[j]
		gente[j] = x
	var aprecio := {}
	for i in gente.size():
		aprecio[gente[i]] = [1, 1, 0, 0, -1, -1, -3][i]
	Partida.ciudad = {"vida": Partida.vida, "aprecio": aprecio, "terco": gente[-1], "proximo": Partida.tiempo + ajustes.primero,
		"ultimo": c.get("ultimo", ""), "hecho": {}, "espera": false, "activo": {}, "danos": {}, "dicen": {},
		"historia": c.get("historia", {})}   # lo que el pueblo ha vivido contigo no se borra al cambiar de vida
	return Partida.ciudad


static func aprecio(vecino: String) -> int:
	return int(al_dia().aprecio.get(vecino, 0))


## Cambia lo que un vecino piensa del héroe. Sirve para cualquier cosa que haga en el juego, no solo los ataques.
static func caer_mejor(vecino: String, cuanto: int) -> void:
	var c := al_dia()
	Trato.apuntar(vecino, cuanto)
	if c.aprecio.has(vecino):
		c.aprecio[vecino] = clampi(int(c.aprecio[vecino]) + cuanto, -3, -1 if c.terco == vecino else 3)


## Lleva la cuenta de lo que ha hecho el héroe por el pueblo ("salvada", "tarde", "huiste", "ignorada", "ausente", "reconstruidas").
static func apuntar(que: String) -> void:
	var h: Dictionary = al_dia().historia
	h[que] = int(h.get(que, 0)) + 1


## Lo que dice un vecino al hablar con él tras un ataque. Se llama desde dialogos.gd y devuelve {paginas, al_acabar}.
static func al_hablar(id: String, v: Vecino, paginas: PackedStringArray, al_acabar: Callable) -> Dictionary:
	var c := al_dia()
	if not c.dicen.has(id):
		return {"paginas": paginas, "al_acabar": al_acabar}
	var d: Dictionary = c.dicen[id]
	c.dicen.erase(id)
	var quiere := aprecio(id)
	var suya: bool = d.get("suya", false)   # era su casa: eso pesa más que la simpatía
	var premia: bool = (suya and d.caso == "salvada") or (d.caso == "salvada" and quiere >= ajustes.premia) or (d.caso == "tarde" and quiere >= ajustes.premia_tarde)
	var todas := Voces.tras_ataque(id, d.caso, d.tipo, quiere, premia, suya)
	todas.append_array(paginas)
	if not premia:
		return {"paginas": todas, "al_acabar": al_acabar}
	# El premio queda dado desde ya: cerrar el juego a media charla no lo pierde.
	return {"paginas": todas, "al_acabar": func() -> void:
		_premiar(id, v)
		if al_acabar.is_valid():
			al_acabar.call()}


static func _premiar(id: String, v: Vecino) -> void:
	if id == "marta":
		Juego.heroe.curar(99)
	if id == "bruno":
		for que: String in Partida.herramientas:
			Partida.herramientas[que].uso = 0.0
	var donde := v.global_position if is_instance_valid(v) else Juego.heroe.global_position
	for clase: String in ajustes.premios[id]:
		var cuantos: int = ajustes.premios[id][clase]
		var caben := mini(cuantos, Recursos.hueco(clase))
		if caben > 0:
			Cosas.dar(clase, caben, donde)
		for i in cuantos - caben: # lo que no cabe en la bolsa se queda en el suelo
			Botin.soltar(clase, donde)
	Partida.guardar()


# La barra va con lo demás de la pantalla; sin interfaz (en alguna prueba) no se ve.
func _ready() -> void:
	var hud: Variant = get_parent().get(&"hud")
	if hud:
		hud.juego.add_child(barra)
	else:
		add_child(barra)


# ---- El reloj de los ataques --------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not Juego.en_mundo or Juego.modo != Juego.Modo.JUGANDO or not Partida.hay() or not Juego.zona is ZonaMapa or not is_instance_valid(Juego.heroe):
		return
	var c := al_dia()
	var salto := _antes >= 0.0 and Partida.tiempo - _antes > 30.0   # ha dormido: el mundo no espera
	_antes = Partida.tiempo
	if Juego.zona != _zona:
		_cambia_zona(c, salto)
	_en_zona += delta
	_arreglar(c)
	_faroles(delta)
	if c.activo.is_empty():
		if Partida.tiempo >= c.proximo:
			_quiza_empieza(c)
	elif salto:
		_perder(c)
	else:
		_seguir(c, delta)


func _en_robleda() -> bool:
	return Juego.zona is Robleda


func _cambia_zona(c: Dictionary, _salto: bool) -> void:
	var estaba := is_instance_valid(_zona) or bicho != null
	_zona = Juego.zona
	_en_zona = 0.0
	_rotos.clear()
	bicho = null
	escolta.clear()
	if _en_robleda():
		for casa: String in c.danos:
			_humear(StringName(casa))
	if c.activo.is_empty():
		return
	if _en_robleda():
		var falta: float = (c.activo.hasta - Partida.tiempo) / ajustes.aguanta_lejos
		c.activo.dano = clampf(1.0 - falta, c.activo.dano, 0.75) # siempre queda un rato para salvarla
		_aparecer(c.activo, false)
	elif estaba and c.activo.has("visto"):
		c.activo.hasta = Partida.tiempo + maxf(20.0, (1.0 - c.activo.dano) * ajustes.aguanta_lejos)


func _quiza_empieza(c: Dictionary) -> void:
	var h := Juego.heroe
	if not h.vivo or Juego.en_pelea() or Patio.ocupado or Favores.ocupado():
		return
	if _en_robleda():
		if _en_zona < 15.0 or not h.is_on_floor():
			return
		if is_instance_valid(Juego.zona._bestia) and Robleda.ARENA_BESTIA.grow(5.0).has_point(Vector2(h.global_position.x, h.global_position.z)):
			return # no dos peleas a la vez
		empezar()
	elif not c.espera:
		if Juego.azar.randf() < ajustes.sin_heroe:
			empezar()
		else:
			c.espera = true # aguardan a que vuelva


## Cuál toca y dónde: nunca el mismo monstruo dos veces seguidas ni al lado del héroe. Vacío si no queda casa en pie.
static func elegir(tipo := "", sitio := "") -> Dictionary:
	var c := al_dia()
	var aqui := Juego.zona is Robleda
	if tipo == "":
		var cuales := ["madre", "manada"]
		if aqui and Partida.hora > 0.6 and Partida.hora < 0.88:
			cuales.append("apagaluces")
		cuales.erase(c.ultimo)
		tipo = cuales[Juego.azar.randi_range(0, cuales.size() - 1)]
	if sitio == "":
		var cuales := SITIOS.keys().filter(func(s: String) -> bool: return not c.danos.has(String(SITIOS[s].casa)))
		if cuales.is_empty():
			return {}
		if aqui:
			var p := Vector2(Juego.heroe.global_position.x, Juego.heroe.global_position.z)
			var lejos := cuales.filter(func(s: String) -> bool: return p.distance_to(SITIOS[s].en) > 18.0)
			if not lejos.is_empty():
				cuales = lejos
		if cuales.size() > 1:
			cuales.erase(c.get("ultimo_sitio", ""))
		sitio = cuales[Juego.azar.randi_range(0, cuales.size() - 1)]
	return {"tipo": tipo, "sitio": sitio}


## Empieza un ataque. Sin decir cuál ni dónde, los elige.
func empezar(tipo := "", sitio := "") -> void:
	var c := al_dia()
	var aqui := _en_robleda()
	var toca: Dictionary = c.get("previsto", {}) if tipo == "" and sitio == "" else {}   # el que ya ha visto venir la rastreadora
	c.erase("previsto")
	if toca.is_empty():
		toca = elegir(tipo, sitio)
	if toca.is_empty():
		c.proximo = Partida.tiempo + 120.0
		return
	tipo = toca.tipo
	sitio = toca.sitio
	c.ultimo = tipo
	c.ultimo_sitio = sitio
	c.espera = false
	c.dicen = {}
	c.activo = {"tipo": tipo, "sitio": sitio, "dano": 0.0, "desde": Partida.tiempo, "hasta": Partida.tiempo + ajustes.aguanta_lejos, "toques": 0,
		"escolta": _quien_acompana(tipo)}
	if aqui:
		_aparecer(c.activo, true)


## Los dos primeros ataques vienen solos; después traen compañía, más según los jefes vencidos, y nunca dos iguales.
func _quien_acompana(tipo: String) -> Array:
	var h: Dictionary = al_dia().historia
	var vividos := 0
	for caso: String in ["salvada", "tarde", "huiste", "ignorada", "ausente"]:
		vividos += int(h.get(caso, 0))
	var cuantos := 0 if vividos < 2 else mini(1 + Peligro.nivel(), ajustes.escolta_tope)
	var clases := ESCOLTA.keys().filter(func(k: String) -> bool: return ESCOLTA[k] != tipo)
	var van := []
	while van.size() < cuantos:
		van.append(clases.pop_at(Juego.azar.randi_range(0, clases.size() - 1)))
	return van


## Los acompañantes esperan junto a la casa, a los lados del que la golpea.
func _acompanar(a: Dictionary, en: Vector2, pared: Vector2) -> void:
	escolta.clear()
	var fuera := (en - pared).normalized()
	var lado := fuera.orthogonal()
	var i := 0
	for que: String in a.get("escolta", []):
		var p := en
		for k in 12: # el primer hueco donde se pueda estar de pie
			var q := en + lado * (3.4 + 0.6 * (k / 2)) * (1.0 if (i + k) % 2 == 0 else -1.0) + fuera * (1.6 + i * 0.9)
			if Juego.zona.libre(q.x, q.y) and absf(Juego.zona.suelo(q.x, q.y) - Juego.zona.suelo(en.x, en.y)) < 0.3:
				p = q
				break
		var b: Criatura = Juego.zona.criatura(load(CLASES[que]), p.x, p.y)
		b.vida_maxima *= ajustes.escolta_vida
		b.vida = b.vida_maxima
		Capas.separar_vivo(b)
		b.derrotada.connect(func(_b: Criatura) -> void: a.escolta.erase(que))
		escolta.append(b)
		i += 1


## Sin el que los trajo, los demás se deshacen en humo.
func _retirar() -> void:
	for b in escolta:
		if is_instance_valid(b) and b.viva():
			Efectos.polvo(b.global_position + Vector3.UP * 0.9, 14, 0.9, 0.8, 1.4, Color(0.55, 0.55, 0.68))
			b.queue_free()
	escolta.clear()


func _aparecer(a: Dictionary, llega: bool) -> void:
	var s: Dictionary = SITIOS[a.sitio]
	a.visto = true
	bicho = load(MONSTRUOS[a.tipo]).new()
	bicho.pared = Juego.zona.punto(s.pared.x, s.pared.y)
	Juego.zona.anadir(bicho, s.en.x, s.en.y, 0.05)
	Capas.separar_vivo(bicho)
	bicho.ir(&"llega" if llega else &"asedia")
	bicho.derrotada.connect(func(_b: Criatura) -> void: _ganar())
	bicho.ahuyentada.connect(_ganar)
	bicho.farol_roto.connect(func(f: Figura) -> void: _rotos[f] = 25.0)
	_acompanar(a, s.en, s.pared)
	_humear(s.casa, bicho)
	barra.empezar(bicho, a.dano, _reforzada(s.casa))
	Juego.pelea_empezada.emit()   # los vecinos se esconden, menos los que tocan las campanas
	(Juego.zona as Robleda).pedir_ayuda(s.vive, s.casa)


func _seguir(c: Dictionary, delta: float) -> void:
	var a: Dictionary = c.activo
	if int(a.toques) < TOQUES.size() and Partida.tiempo - a.desde >= TOQUES[int(a.toques)]:
		while int(a.toques) < TOQUES.size() and Partida.tiempo - a.desde >= TOQUES[int(a.toques)]:
			a.toques = int(a.toques) + 1
		if Senales.avisar(SITIOS[a.sitio].en):
			a.oido = true
	if not _en_robleda():
		if Partida.tiempo >= a.hasta:
			_perder(c)
		return
	if not is_instance_valid(bicho) or not bicho.viva():
		return
	if a.has("rota"):
		a.rota += delta
		if a.rota > ajustes.se_queda and not bicho.despierta():
			_perder(c)
	elif bicho.estado == &"asedia":
		a.dano += delta / (ajustes.aguanta * (ajustes.reforzada if _reforzada(SITIOS[a.sitio].casa) else 1.0) * Gobierno.resiste())
		barra.poner(a.dano, bicho.acaba_de_golpear() or a.dano >= 1.0)
		if a.dano >= 1.0:
			a.rota = 0.0
			_romper_casa(c, a)


func _reforzada(casa: StringName) -> bool:
	return Partida.estado_edificio(casa, Edificio.Estado.ENTERO) == Edificio.Estado.REFORZADO


func _romper_casa(c: Dictionary, a: Dictionary) -> void:
	var casa: StringName = SITIOS[a.sitio].casa
	c.danos[String(casa)] = Partida.tiempo + ajustes.arreglo
	Partida.poner_estado_edificio(casa, Edificio.Estado.DANADO)
	if _en_robleda():
		var p: Vector2 = SITIOS[a.sitio].pared
		var donde: Vector3 = Juego.zona.punto(p.x, p.y) + Vector3.UP * 1.6
		Sonido.tocar("derrumbe", clampf(1.4 - donde.distance_to(Juego.heroe.global_position) / 40.0, 0.2, 1.0))
		Efectos.polvo(donde, 26, 1.6, 0.9)
		Efectos.tablas(Juego.zona, donde, 9, load("res://materiales/tabla.tres"), Vector3(0, 2, 0) + Vector3(SITIOS[a.sitio].en.x - p.x, 0, SITIOS[a.sitio].en.y - p.y).normalized() * 4.0)
		_humear(casa)


func _ganar() -> void:
	var c := al_dia()
	if c.activo.is_empty():
		return
	var tarde: bool = c.activo.has("rota")
	for v: String in VECINOS:
		if v == _dueno(c):
			caer_mejor(v, ajustes.casa_salvada if not tarde else 0)
		elif not tarde or aprecio(v) >= 0:
			caer_mejor(v, 1)
	_acabar(c, "tarde" if tarde else "salvada")
	Sonido.tocar("victoria", 0.7)


func _perder(c: Dictionary) -> void:
	var a: Dictionary = c.activo
	if not a.has("rota"):
		_romper_casa(c, a)
	# quien estaba o lo oyó y no hizo nada, cae peor; de quien no pudo enterarse nadie se queja tanto
	var caso := "huiste" if a.has("visto") else "ignorada" if a.has("oido") else "ausente"
	if caso != "ausente":
		for v: String in VECINOS:
			caer_mejor(v, ajustes.casa_perdida if v == _dueno(c) else -1)
	if is_instance_valid(bicho) and bicho.viva():
		bicho.ir(&"marcha")
	_acabar(c, caso)


func _dueno(c: Dictionary) -> String:
	return SITIOS[c.activo.sitio].vive


func _acabar(c: Dictionary, caso: String) -> void:
	_retirar()
	for v: String in VECINOS:
		c.dicen[v] = {"caso": caso, "tipo": c.activo.tipo, "suya": v == _dueno(c)}
	apuntar(caso)
	c.activo = {}
	c.proximo = Partida.tiempo + Juego.uno_de(ajustes.entre.x, ajustes.entre.y)
	bicho = null
	Partida.guardar()
	if _en_robleda():
		var z := Juego.zona
		await get_tree().create_timer(4.0).timeout
		if is_instance_valid(z) and al_dia().activo.is_empty():
			z._vuelven()


# ---- Lo que queda después ------------------------------------------------------------------------------------

func _arreglar(c: Dictionary) -> void:
	for casa: String in c.danos.keys():
		if Partida.tiempo >= c.danos[casa]:
			c.danos.erase(casa)
			Partida.poner_estado_edificio(StringName(casa), Edificio.Estado.ENTERO)


func _faroles(delta: float) -> void:
	for f: Figura in _rotos.keys():
		if not is_instance_valid(f):
			_rotos.erase(f)
			continue
		_rotos[f] -= delta
		if _rotos[f] <= 0.0:
			_rotos.erase(f)
			f.reponer()


func _humear(casa: StringName, mientras: MiniJefe = null) -> void:
	for e: Edificio in Juego.zona.find_children("*", "Edificio", true, false):
		if e.id == casa:
			e.add_child(Senales.Humo.new(casa, mientras))
			if not mientras:
				e.add_child(Destrozo.new(e))
