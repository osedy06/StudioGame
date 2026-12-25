class_name Herreria
extends ZonaCueva
## La herrería de Bruno por dentro: la forja al fondo y Bruno en su yunque. Se entra desde Robleda.

const FORJA := Vector2(0, -1.7)


func _init() -> void:
	id = &"herreria"
	nombre = "La herrería"
	fuera = &"robleda"


func trazar() -> void:
	clase_pared = Terreno.Pared.MURO
	excavable(Vector2(-16, -16), 32, 32)
	terreno.suave = false
	sala(-6, -5, 6, 4, 0.0, Terreno.LOSA)
	sala(-1, 4, 1, 7, 0.0, Terreno.LOSA)
	levantar_roca()


func preparar_ambiente() -> void:
	luz_heroe = 0.6
	penumbra(Color(1.0, 0.76, 0.58), 0.46, Color(1.0, 0.76, 0.58), 0.28)


func poblar() -> void:
	super()
	entrada(&"inicio", 0, 3.2, PI)
	salida(0, 6.2, Vector2(2, 1.0), fuera, &"herreria")
	add_child(Forja.new().en(punto(FORJA.x, FORJA.y)))
	vecino("bruno", "Bruno, el herrero", "bruno", 1.9, FORJA + Forja.PUESTO, 0.0).yunque = punto(FORJA.x, FORJA.y) + Forja.YUNQUE
	cosa(HerramientaSuelta.nueva("pico"), 2.6, 0.9, "pico viejo")
	for x: float in [-5.2, -4.3]:
		poner("entorno/barril", x, 2.9)
	poner("entorno/caja", 5.0, 2.8, 0.3)
	poner("entorno/banco", 4.4, -0.4, -PI / 2)
	luz(3.6, 0.8, 2.6, Color(1.0, 0.72, 0.42), 1.1, 7.0)
	luz(-3.6, 1.6, 2.6, Color(1.0, 0.62, 0.32), 1.0, 7.0)


## Suena lo de fuera, a través de la pared.
func musica() -> String:
	return String(fuera)


func sonido_fondo() -> String:
	return "fondo_noche" if Ambiente.es_de_noche() else "fondo_dia"


## Una sola sala no necesita mapa: aquí dentro se mira el de fuera.
func guardar_mapa() -> void:
	pass
