class_name Trato
## Cómo trata cada vecino al héroe por lo que ha hecho por él en esta vida: lo que le cobra y si le atiende.
## No es la simpatía secreta (Asaltos.aprecio), que en cada vida toca a gente distinta: aquí todos empiezan igual.
## Siempre tiene arreglo: defender el pueblo, levantar una casa rota o hacer un favor. Los números, en datos/ajustes_asaltos.tres.

const TOPE := 3


## De -3 a 3: lo malo y lo bueno que el héroe ha hecho por ese vecino.
static func hecho(vecino: String) -> int:
	return int(Asaltos.al_dia().get("hecho", {}).get(vecino, 0))


static func apuntar(vecino: String, cuanto: int) -> void:
	var c := Asaltos.al_dia()
	if not c.has("hecho"): # partidas de antes de la 0.40.0
		c.hecho = {}
	c.hecho[vecino] = clampi(hecho(vecino) + cuanto, -TOPE, TOPE)


## "enfadado", "frio", "normal" o "amigo".
static func de(vecino: String) -> String:
	var n := hecho(vecino)
	return "enfadado" if n <= -TOPE else "frio" if n < 0 else "amigo" if n >= 2 else "normal"


## El precio que le pone ese vecino. Nunca sale gratis ni baja por enfado.
static func precio(vecino: String, base: Dictionary) -> Dictionary:
	var k: float = Asaltos.ajustes.precios[de(vecino)] * Gobierno.tasa()
	var p := {}
	for m: String in base:
		p[m] = maxi(1, ceili(base[m] * k) if k > 1.0 else roundi(base[m] * k))
	return p
