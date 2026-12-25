class_name Memoria
## La vida propia de los vecinos: recuerdan lo que ya te han dicho, se enteran de lo que pasa y se lo cuentan unos a otros,
## aprenden tus costumbres y se acuerdan de lo que les contestaste. Todo sale de reglas y de la partida guardada:
## no hace falta internet ni pagar a nadie. Los textos están en charlas.gd.

const TARDA := 45.0          ## segundos de juego que tarda una noticia en pasar de un vecino al siguiente
const AUSENTE := 1500.0      ## sin verte este tiempo, te echan en falta
const SALUDA := 240.0        ## si acaba de hablar contigo, no te saluda otra vez
const PESADO := 4            ## veces seguidas antes de cansarse
const CONFIANZA := 2         ## charlas antes de hacerte su pregunta
const RICO := 20
const CARGADO := 15


## Lo que recuerda el mundo en esta vida. Al caer, empiezan de nuevo: nadie te conoce.
static func _todo() -> Dictionary:
	if Partida.vecinos.is_empty() or int(Partida.vecinos.vida) != Partida.vida:
		Partida.vecinos = {"vida": Partida.vida, "gente": {}, "noticias": {}, "respuestas": {}, "noches": 0, "charlas": 0}
	return Partida.vecinos


static func de(id: String) -> Dictionary:
	var g: Dictionary = _todo().gente
	if not g.has(id):
		g[id] = {"veces": 0, "ultima": -1.0, "seguidas": 0, "dicho": []}
	return g[id]


static func _dicho(ficha: Dictionary, texto: String) -> bool:
	return ficha.dicho.has(str(texto.hash()))


static func _decir(ficha: Dictionary, texto: String) -> void:
	if not _dicho(ficha, texto):
		ficha.dicho.append(str(texto.hash()))


## Apunta cuándo empezó a saberse cada cosa. Se llama al entrar en una zona y al hablar.
static func enterarse() -> void:
	var n: Dictionary = _todo().noticias
	for que: String in Charlas.NOTICIAS:
		if not n.has(que) and (Partida.espada == "templada" if que == "templada" else Partida.bandera(que)):
			n[que] = Partida.tiempo


## Le ha pasado algo con el héroe (de momento, "espada": la sacó a su lado).
static func apuntar(id: String, que: String) -> void:
	de(id)[que] = true


# ---- Qué tiene que contar --------------------------------------------------------------------------------

## Lo siguiente que contar: {texto}. Vacío si no hay nada nuevo.
static func novedad(id: String) -> String:
	var ficha := de(id)
	for clave: String in _lo_que_nota(id, ficha):
		var lista: Dictionary = Charlas.NOTAN[clave]
		if not lista.has(id):
			continue
		var t: String = lista[id]
		if lista.has("otra"):
			if ficha.get("nota_" + clave, -999.0) + 240.0 < Partida.tiempo:
				return t
		elif not _dicho(ficha, t):
			return t
	var cuando: Dictionary = _todo().noticias
	for que: String in cuando:
		var quienes: Dictionary = Charlas.NOTICIAS.get(que, {})
		if quienes.has(id) and not _dicho(ficha, quienes[id]) and Partida.tiempo >= cuando[que] + quienes.keys().find(id) * TARDA:
			return quienes[id]
	for otro: String in _todo().respuestas:
		var r: Dictionary = _todo().respuestas[otro]
		var cuenta: Dictionary = Charlas.PREGUNTAS[otro].cuenta
		if cuenta.has(id) and Partida.tiempo >= r.cuando + TARDA * 2.0 and not _dicho(ficha, cuenta[id][int(r.cual)]):
			return cuenta[id][int(r.cual)]
	return ""


static func _lo_que_nota(id: String, ficha: Dictionary) -> Array:
	var s := []
	var todo := _todo()
	if is_instance_valid(Juego.heroe) and Juego.heroe.corazones <= 2:
		s.append("herido")
	if ficha.veces > 0 and Partida.tiempo - ficha.ultima > AUSENTE:
		s.append("ausente")
	if ficha.get("espada", false):
		s.append("espada")
	if Partida.traje != "viaje":
		s.append("traje_" + Partida.traje)
	if ficha.veces == 0: # lo demás es para quien ya te conoce
		return s.filter(func(q: String) -> bool: return Charlas.NOTAN.has(q))
	if todo.charlas >= 6 and todo.noches > todo.charlas * 0.6:
		s.append("noche")
	if int(Partida.materiales.moneda) >= RICO:
		s.append("rico")
	if int(Partida.materiales.madera) >= CARGADO:
		s.append("cargado")
	if favorito(id) != "":
		s.append("favorito")
	return s.filter(func(q: String) -> bool: return Charlas.NOTAN.has(q))


## El vecino con el que más habla, si le saca mucha ventaja a este.
static func favorito(id: String) -> String:
	var g: Dictionary = _todo().gente
	for otro: String in g:
		if otro != id and Asaltos.VECINOS.has(otro) and g[otro].veces >= 5 and g[otro].veces >= de(id).veces * 2 + 2:
			return otro
	return ""


static func _fondo(id: String, ficha: Dictionary) -> String:
	var quedan: Array = Charlas.FONDO.get(id, []).filter(func(t: String) -> bool: return not _dicho(ficha, t))
	return quedan[0] if not quedan.is_empty() else ""


static func _con_nombre(t: String) -> String:
	return t % Partida.nombre if t.contains("%s") else t


# ---- La conversación ----------------------------------------------------------------------------------------

## Convierte lo de siempre ("fijas") en lo que dice hoy. "clave" es la frase que importa: si no hay nada nuevo, la repite.
static func charlar(id: String, fijas: PackedStringArray, clave: String) -> PackedStringArray:
	enterarse()
	var ficha := de(id)
	var s: PackedStringArray = []
	var hace: float = Partida.tiempo - ficha.ultima
	ficha.seguidas = int(ficha.seguidas) + 1 if ficha.veces > 0 and hace < 60.0 else 0
	var nuevas := PackedStringArray(Array(fijas).filter(func(t: String) -> bool: return not _dicho(ficha, t)))
	var algo := novedad(id)
	if ficha.veces > 0:
		if ficha.seguidas >= PESADO and algo == "" and Charlas.PESADO.has(id):
			s.append(Charlas.PESADO[id])
			ficha.seguidas = 0
		elif hace >= SALUDA and algo == "" and Charlas.SALUDOS.has(id):
			s.append(_con_nombre(Charlas.SALUDOS[id][1 if Ambiente.es_de_noche() else 0]))
	if algo != "":
		for q: String in ["herido", "ausente"]:
			if Charlas.NOTAN[q].get(id, "") == algo:
				ficha["nota_" + q] = Partida.tiempo
		_decir(ficha, algo)
		if algo == Charlas.NOTAN.espada.get(id, ""):
			ficha.erase("espada")
		s.append(algo % String(_como_se_llama(favorito(id))) if algo.contains("%s") else algo)
	for t in nuevas:
		s.append(t)
		_decir(ficha, t)
	if ficha.veces == 0 and algo != "" and algo != Charlas.NOTAN.herido.get(id, ""): # primero se presenta
		s.remove_at(0)
		s.append(algo)
	if nuevas.is_empty():
		var f := _fondo(id, ficha)
		if algo == "" and f != "":
			s.append(f)
			_decir(ficha, f)
		if clave != "" and (ficha.seguidas > 0 or s.is_empty()): # quien insiste es que quiere oírla otra vez
			s.append(clave)
	if s.is_empty():
		s.append_array(fijas)
	ficha.veces = int(ficha.veces) + 1
	ficha.ultima = Partida.tiempo
	var todo := _todo()
	todo.charlas = int(todo.charlas) + 1
	todo.noches = int(todo.noches) + int(Ambiente.es_de_noche())
	return s


static func _como_se_llama(id: String) -> String:
	return {"tobias": "Tobías", "lia": "Lía", "tomas": "Tomás", "ines": "Inés"}.get(id, id.capitalize())


## Si ya hay confianza y no ha preguntado, tras la charla hace su pregunta. "luego" es lo que venía después.
static func preguntar(id: String, v: Vecino, luego: Callable) -> Callable:
	var ficha := de(id)
	if not Charlas.PREGUNTAS.has(id) or _todo().respuestas.has(id) or ficha.veces <= CONFIANZA or ficha.get("espera", 0) > ficha.veces:
		return luego
	ficha.espera = ficha.veces + 3 # si no contesta, lo deja estar un tiempo
	var p: Dictionary = Charlas.PREGUNTAS[id]
	var nombre := v.nombre
	var cara := v.retrato()
	return func() -> void:
		Juego.conversar(nombre, [p.dice], cara, func() -> void:
			var opciones := []
			for i in p.opciones.size():
				opciones.append({"texto": p.opciones[i], "puede": true, "pega": "", "hace": func() -> void:
					_todo().respuestas[id] = {"cual": i, "cuando": Partida.tiempo}
					Asaltos.caer_mejor(id, 1) # que contestes ya es algo; no hay respuesta mala
					Partida.guardar()
					Juego.conversar(nombre, [p.contesta[i]], cara, luego, false)})
			Juego.elegir(p.pregunta, opciones), false)


# ---- Al pasar ---------------------------------------------------------------------------------------------------

## Lo que dice cuando el héroe pasa cerca sin pararse. Vacío, nada.
static func al_pasar(id: String) -> String:
	if not Charlas.AL_PASAR.has(id):
		return ""
	enterarse()
	if Juego.heroe.corazones <= 2:
		return Charlas.VE_SANGRE[Juego.azar.randi() % Charlas.VE_SANGRE.size()]
	if de(id).veces > 0 and novedad(id) != "":
		return Charlas.AVISA[Juego.azar.randi() % Charlas.AVISA.size()]
	return Charlas.AL_PASAR[id][1 if Ambiente.es_de_noche() else 0]
