class_name Guardia
extends Node3D
## El favor de Tomás: guardar la puerta del bosque. Llega gente de uno en uno; a cada uno se le deja pasar o se le da el alto.
## Algunos no son quienes parecen: o lo que dicen no puede ser, o esa persona está ahora mismo dentro del pueblo. Al darles el alto, atacan.

const CAMINO: Array[Vector2] = [Vector2(64.0, 6.0), Vector2(59.0, 6.0)]
const DENTRO: Array[Vector2] = [Vector2(52.0, 6.4), Vector2(38.0, 6.4)]
const VISITAS := 5
const FALSOS := 2
const ESPERA := 30.0          ## lo que aguarda cada uno antes de pasar por su cuenta
const LEJOS := 17.0           ## más allá, la puerta está sola
const SOLA := 12.0

## Lo que dicen los de verdad.
const VERDAD := {
	"nico": ["Peces para la cocina de Marta. Si tardo, me los descuenta.", "Vengo a que Bruno me enderece los anzuelos. Los míos salen torcidos. Más."],
	"herborista": ["Traigo semillas para la huerta. Y tierra, por si la vuestra no quiere."],
	"peregrina": ["Voy a ver a los míos, al cementerio. Ellos no van a venir."],
	"rastreadora": ["Sigo un rastro que entra por aquí. Tranquilo, es de una vaca."],
	"bardo": ["¿En la taberna hay público? Con dos me apaño. Con uno también."],
	"forastero": ["Busco trabajo de martillo. Y ver con mis ojos esa forja de Bruno."],
	"mensajero": ["Cartas. Dos para el pueblo y una que nadie sabe leer."],
	"mercader": ["Género fino. Pregunta en el mercado, que Rosa me tiene ganas."],
	"emi": ["Traigo pieles para Rosa. Y me llevo castañas, que el bosque da hambre.", "Una noche en el Jarro Torcido y me vuelvo. En el campamento no hay techo."],
	"ines": ["He ido a por flores para las tumbas. En el cementerio no crecen, tiene gracia.", "Vuelvo al cementerio. Allí hablan menos."],
	"bruno": ["Leña para la forja. Abre, que pesa.", "Se me ha ido la mañana buscando carbón. El yunque se enfría."]}
## Lo que dicen los que solo se les parecen: hay algo que no cuadra con el pueblo.
const MENTIRA := {
	"nico": ["Peces para la cocina de Bruno. Si tardo, me los descuenta.", "Vengo a que Tobías me enderece los anzuelos en su yunque."],
	"herborista": ["Voy a la huerta. La de Robleda, la que está en lo alto de la muralla."],
	"peregrina": ["Voy a ver a los míos, al cementerio del norte del pueblo."],
	"rastreadora": ["Sigo un rastro. Me ha dicho Marta, la herrera, que entre."],
	"bardo": ["Me esperan para cantar en la taberna de Tobías."],
	"forastero": ["Vengo a aprender de la herrera, de Rosa."],
	"mensajero": ["Carta para Inés, la de la taberna. Es urgente."],
	"mercader": ["Tengo sitio guardado en el mercado, junto al puesto de Bruno."],
	"emi": ["Traigo pieles para Rosa, la de la forja.", "Una noche en el Jarro Torcido. ¿Sigue llevándolo Inés?"],
	"ines": ["He ido a por harina para la taberna. Ya sabes cómo se pone la gente si no hay pan.", "Vuelvo a mi puesto de castañas. Allí hablan menos."],
	"bruno": ["Flores para las tumbas. Abre, que se mustian.", "Voy a barrer la plaza. Lo de siempre."]}
## Estos viven dentro y están dentro: quien venga de fuera con su cara no es quien parece.
const DOBLE := {
	"marta": "Vengo de por harina. Abre, que tengo la olla al fuego.",
	"tobias": "He barrido hasta el bosque. Se me ha ido la mano. Abre.",
	"rosa": "Se me ha hecho tarde recogiendo castañas. Déjame pasar.",
	"lia": "Me he perdido un poquito. ¿Me abres? No se lo digas a mi madre."}

var vecino: Vecino
var toca: Array = []          ## quiénes faltan por llegar: {quien, falso, dice}
var visita: Visita
var falso := false
var bicho: Criatura
var fallos := 0
var colados := 0
var _espera := 3.0
var _aguarda := 0.0
var _sola := 0.0
var _toco := Vector2.ZERO


func _ready() -> void:
	name = "Guardia"
	var buenos := VERDAD.keys().filter(func(q: String) -> bool: return not Viajeros.esta(q)) # quien ya está dentro no vuelve a llegar
	_barajar(buenos)
	for i in VISITAS - FALSOS:
		toca.append({"quien": buenos[i], "falso": false, "dice": _una(VERDAD[buenos[i]])})
	# uno, con la cara de alguien que está dentro; otro, de fuera pero diciendo lo que no puede ser
	var dentro := DOBLE.keys().filter(func(q: String) -> bool:
		return get_tree().get_nodes_in_group(&"vecinos").any(func(v: Vecino) -> bool: return v.id == q and v.visible))
	if not dentro.is_empty():
		var q: String = _una(dentro)
		toca.append({"quien": q, "falso": true, "dice": DOBLE[q]})
	while toca.size() < VISITAS:
		var q: String = buenos[-1]
		buenos.pop_back()
		toca.append({"quien": q, "falso": true, "dice": _una(MENTIRA[q])})
	_barajar(toca)
	Juego.decir("Quédate junto a la puerta.", 4.0)


static func _barajar(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := Juego.azar.randi_range(0, i)
		var x: Variant = l[i]
		l[i] = l[j]
		l[j] = x


static func _una(l: Array) -> Variant:
	return l[Juego.azar.randi() % l.size()]


func _process(delta: float) -> void:
	if Juego.modo != Juego.Modo.JUGANDO:
		return
	var h := Juego.heroe.global_position
	if Vector2(h.x - 53.0, h.z - 6.0).length() > LEJOS:
		if _sola == 0.0:
			vecino._decir_al_aire("¿Y la puerta?")
			Juego.decir("La puerta se ha quedado sola.", 4.0)
		_sola += delta
		if _sola > SOLA:
			_irse_todos()
			Favores.acabar("tomas", ["Te pedí una puerta. Una. Ni siquiera se mueve.", "Déjalo. Ya la guardo yo, agarrado a ella."], 0)
		return
	_sola = 0.0
	if bicho:
		if is_instance_valid(bicho) and bicho.viva():
			return
		bicho = null
		_espera = 3.0
	if visita:
		if visita.al_hablar.is_valid():
			_aguarda += delta
			if _aguarda > ESPERA:
				visita.dice("Bueno, pues paso.")
				fallos += int(not falso)
				_pasar()
		return
	_espera -= delta
	if _espera > 0.0:
		return
	if toca.is_empty():
		_fin()
		return
	var t: Dictionary = toca.pop_front()
	falso = t.falso
	_aguarda = 0.0
	visita = Visita.llega(t.quien, CAMINO, func() -> void:
		visita.dice("¡Abre!")
		visita.al_hablar = _preguntar.bind(String(t.dice)))


func _preguntar(texto: String) -> void:
	var v := visita
	Juego.conversar(v.nombre, [texto], v.retrato(), func() -> void:
		Juego.elegir("¿Le abres?", [
			{"texto": "Adelante", "puede": true, "pega": "", "hace": _pasar},
			{"texto": "Alto. Tú no entras", "puede": true, "pega": "", "hace": _alto}]), false)


func _pasar() -> void:
	var v := visita
	visita = null
	_espera = 3.5
	colados += int(falso)
	v.al_hablar = Callable()
	v.ir(DENTRO, func() -> void: v.queue_free())


func _alto() -> void:
	var v := visita
	visita = null
	v.al_hablar = Callable()
	if not falso:
		fallos += 1
		_espera = 5.0
		v.dice(_una(["¿A mí? ¿En serio?", "Se lo pienso contar a Tomás.", "Muy bien. Duermo en el bosque. Gracias."]))
		v.ir([CAMINO[0]] as Array[Vector2], func() -> void: v.queue_free())
		return
	v.dice("...", 1.0)
	_espera = 3.0
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(v):
		return
	var p := v.position
	v.queue_free()
	Efectos.polvo(p + Vector3.UP * 0.9, 26, 1.0, 0.8, 1.5, Color(0.55, 0.55, 0.68))
	Sonido.en("lobo_grune", p, 0.9)
	bicho = Juego.zona.criatura(load(Asaltos.CLASES[_una(["esqueleto", "lobo"])]), p.x, p.z)
	Capas.separar_vivo(bicho)


func _irse_todos() -> void:
	if is_instance_valid(visita):
		visita.queue_free()


func _fin() -> void:
	set_process(false)
	var mal := fallos + colados
	var pasa: PackedStringArray
	if mal == 0:
		pasa = ["Ya se está quieto el suelo. ¿Cómo ha ido?", "Ni uno. No se te ha colado ni uno, y no has dejado fuera a nadie. A mí en mi primera guardia se me coló un caballo.", "Toma. Y la próxima vez que me veas comer setas, dime algo."]
	elif colados > 0:
		pasa = ["Ya se está quieto el suelo. ¿Cómo ha ido?", "Hm. Me dicen que falta una gallina. Y que alguien ha visto a uno que ya estaba en su casa.", "Pero la puerta sigue aquí, y tú también. Toma."]
	else:
		pasa = ["Ya se está quieto el suelo. ¿Cómo ha ido?", "Has dejado fuera a gente de bien. Mejor eso que lo otro. Ya les pediré perdón yo.", "Toma. Por el frío."]
	Favores.acabar("tomas", pasa, 3 if mal == 0 else 2 if mal == 1 else 1, {"moneda": 14 if mal == 0 else 9 if mal == 1 else 4})
