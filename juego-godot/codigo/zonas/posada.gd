class_name Posada
extends ZonaCueva
## El Jarro Torcido por dentro: una sala con chimenea, mostrador, mesas y camas. Aquí se descansa en vez de en una fogata.
## Otra posada hereda de esta y cambia sus datos en _init(). Su puerta se pone en la zona de fuera con puerta().

## Lo que añade Marta al precio según lo que piensa del héroe.
const DICE := {"enfadado": "Marta: «Por ser tú, más caro. Ya sabes por qué.»", "frio": "Marta: «Ha subido el precio. Para algunos.»", "amigo": "Marta: «A ti te lo dejo casi en nada.»"}

var casera := "marta"
var por := &"posada"               ## entrada de la zona de fuera a la que se sale
var cartel: PackedStringArray = ["«La cama, %s, y menos para los amigos. En el mostrador, junto a la jarra.»" % Recursos.lista(Recursos.ajustes.posada),
	"«Quien no traiga nada, que se eche en el banco. Aquí no se deja a nadie en la calle.» Firma Marta."]
var al_dormir := "Duermes en una cama de verdad, con el fuego encendido. Si caes, despertarás aquí."
var al_echarte := "El banco está duro, pero el fuego calienta. Descansas a medias. Si caes, despertarás aquí."
var manta := Color(0.62, 0.13, 0.12)
var lumbre := Color(1.0, 0.62, 0.32)
var aire := Color(1.0, 0.8, 0.62)


func _init() -> void:
	id = &"posada"
	nombre = "El Jarro Torcido"
	fuera = &"robleda"


## La puerta que se ve desde la calle, con su cartel al lado. (x, z) es el pie de la puerta.
static func puerta(z: ZonaMapa, x: float, zz: float, a: StringName, letrero: String, lado: float) -> void:
	z.cosa(Pasos.Bajada.nueva("Entrar en la posada", a, &"inicio"), x, zz, String(a))
	z.entrada(a, x, zz + 1.0, 0)
	z.cosa(Cosas.Letrero.nuevo("Posada", [letrero, "Una cama, %s. El banco, nada." % Recursos.lista(Recursos.ajustes.posada)]), x + lado, zz + 0.3)


func trazar() -> void:
	clase_pared = Terreno.Pared.MURO
	excavable(Vector2(-18, -16), 36, 32)
	terreno.suave = false
	sala(-7, -5, 7, 4, 0.0, Terreno.LOSA)
	sala(-1, 4, 1, 7, 0.0, Terreno.LOSA)
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 0.6
	penumbra(aire, 0.5, aire, 0.3)


func poblar() -> void:
	super()
	entrada(&"inicio", 0, 3.4, PI)
	salida(0, 6.2, Vector2(2, 1.0), fuera, por)
	bloque(0, 0.04, -0.5, Vector3(14, 0.3, 9), "tabla", "tabla")
	_chimenea(-1.2)
	_mostrador()
	_mesa(-4.0, 1.4)
	_mesa(3.8, 1.6)
	for x: float in [3.4, 5.7]:
		cosa(Cosas.Cama.nueva(String(id), al_dormir, al_echarte, manta, casera), x, -3.7, "cama %d" % x)
	figura("objetos/estandarte", 2.2, 4.5, -4.8)
	luz(4.5, -1.6, 2.6, lumbre, 1.2, 7.0)
	luz(-4.6, 0.6, 2.6, lumbre, 1.2, 7.0)


func _chimenea(x: float) -> void:
	for l: float in [-1.0, 1.0]:
		bloque(x + l * 1.05, 1.5, -4.55, Vector3(0.5, 1.5, 0.9), "muro", "losa")
	_madera(x, 2.0, -4.5, Vector3(3.0, 0.5, 1.1))
	bloque(x, 4.8, -4.65, Vector3(1.9, 2.8, 0.7), "muro", "losa")
	figura("objetos/hoguera", 0.9, x, -4.35, 0.5, {"brillo": 1.6})
	luz(x, -3.4, 1.1, lumbre, 2.6, 9.0)
	poner("entorno/banco", x, -1.6, PI)


func _mostrador() -> void:
	_madera(-5.6, 1.0, -2.2, Vector3(2.8, 1.0, 0.7))
	for x: float in [-6.4, -5.4]:
		poner("entorno/barril", x, -4.3)
	cosa(Cosas.Letrero.nuevo(nombre, cartel, ""), -5.2, -1.6, "mostrador")


func _mesa(x: float, z: float) -> void:
	_madera(x, 0.8, z, Vector3(1.9, 0.14, 1.0))
	for l: float in [-0.7, 0.7]:
		_madera(x + l, 0.7, z, Vector3(0.16, 0.7, 0.7))
	poner("entorno/banco", x, z - 1.1)


## Mueble de tablas, con la madera a su tamaño también por los lados.
func _madera(x: float, y: float, z: float, tam: Vector3) -> void:
	bloque(x, y, z, tam, "tabla", "tabla").tile_lado = Vector2(1.5, 0.27)


## Suena lo de fuera, a través de la pared.
func musica() -> String:
	return String(fuera)


func sonido_fondo() -> String:
	return "fondo_noche" if Ambiente.es_de_noche() else "fondo_dia"


## Una sola sala no necesita mapa: aquí dentro se mira el de fuera.
func guardar_mapa() -> void:
	pass
