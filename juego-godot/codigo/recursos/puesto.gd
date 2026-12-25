class_name Puesto
extends Interactivo
## Un puesto del mercado: vende comida por monedas. Lo comprado va a la bolsa y se come desde el inventario.
## Precios y corazones, en datos/ajustes_recursos.tres (comida).

var titulo := ""
var vende: Array = []
var frase := ""
var de := ""                        ## id del vecino que vende: su trato cambia el precio
var quien: Vecino                   ## quien atiende; si no está, el puesto está cerrado


## A quien dejó caer su casa no le venden.
const CERRADO := {"rosa": "Rosa tapa las castañas con el trapo al verte. A ti, hoy, no te vende.",
	"marta": "Alguien ha escrito tu nombre en el letrero y lo ha tachado. Aquí no te venden, de momento."}


static func nuevo(como: String, cosas: Array, dice: String) -> Puesto:
	var p := Puesto.new()
	p.titulo = como
	p.vende = cosas
	p.frase = dice
	return p


func _ready() -> void:
	accion = "Comprar comida"
	radio = 1.7


func usar() -> void:
	if quien and is_instance_valid(quien) and not quien.visible:
		Juego.conversar("", ["El toldo está atado y no hay nadie. Habrá que volver de día."], null, Callable(), false)
		return
	match Trato.de(de) if de != "" else "normal":
		"enfadado":
			Juego.conversar("", [CERRADO.get(de, "A ti no te venden.")], null, Callable(), false)
		"frio":
			_carta("Los precios han subido. Solo para ti, parece.")
		"amigo":
			_carta("Hay un cartelito nuevo: «A quien ayuda, casi regalado».")
		_:
			_carta(frase)


func _carta(dice: String) -> void:
	var opciones := []
	for que: String in vende:
		var c: Dictionary = Recursos.ajustes.comida[que]
		var precio := _precio(que)
		var llena := Recursos.raciones(que) >= Recursos.ajustes.comida_cabe
		opciones.append({"texto": "%s, %s (recupera %s)" % [Recursos.COMIDAS[que], Recursos.lista(precio), Inventario.corazones(int(c.cura))],
			"puede": not llena and Recursos.alcanza(precio), "pega": "No te cabe más de esto." if llena else Recursos.lo_que_tengo(precio),
			"hace": _vender.bind(que)})
	opciones.append({"texto": "Nada más", "puede": true, "pega": "", "hace": Callable()})
	Juego.elegir("%s\n%s" % [titulo, dice], opciones)


func _precio(que: String) -> Dictionary:
	var p := {"moneda": int(Recursos.ajustes.comida[que].precio)}
	return Trato.precio(de, p) if de != "" else p


func _vender(que: String) -> void:
	if not Recursos.comprar(que, _precio(que)):
		return
	Partida.guardar()
	Sonido.tocar("cofre", 0.6)
	_carta("%s, a la bolsa. Llevas %d. Se come desde el inventario." % [Recursos.COMIDAS[que], Recursos.raciones(que)])
