class_name Avance
## Cuánto lleva hecho el jugador, por región y en total. Cuenta lo andado y lo conseguido; nunca dice qué falta.
## El total es de lo que hay construido: al añadir una región, se añade aquí y en CASILLAS (pruebas/avance.tscn lo comprueba).

## Lo que se puede conseguir en cada región: [peso, banderas...]. Con varias banderas vale cualquiera de ellas,
## porque hay cosas que se resuelven de más de una manera. "sabe:x" es una habilidad.
const HECHOS := {
	"robleda": [[1, "cofre_muralla"], [1, "cofre_plaza"], [1, "cofre_tapiado"], [1, "cofre_estanque"], [3, "bestia_plaza"]],
	"cementerio": [[1, "cofre_tumba"], [1, "verja_cripta"]],
	"bosque": [[1, "cofre_pena_oeste"], [1, "cofre_pena_este"], [1, "cofre_campamento"], [1, "cofre_arboleda"], [1, "cofre_piedras"], [1, "cofre_orilla"],
		[2, "centinela"], [2, "bestia_claro"], [2, "sabe:dash"], [2, "sabe:doble"], [3, "ladron_amigo", "ladron_socio", "ladron_vencido"], [1, "susurro_bosque"]],
	"cripta": [[1, "cofre_osario"], [1, "cofre_capilla"], [1, "cofre_tribuna"], [3, "reina_cripta"], [1, "susurro_cripta"]],
	"mina": [[1, "cofre_lago"], [1, "cofre_sima"], [1, "cofre_cristales"], [1, "cofre_espejo"], [2, "cofre_vertigo2"], [2, "farol"], [3, "caballero_mina"], [1, "susurro_mina"]],
	"jardin": [[2, "acertijo_jardin"], [1, "cofre_setos"], [1, "cofre_jardin"]],
	"salas": [[2, "acertijo_piedras_2"], [2, "acertijo_voces"], [2, "acertijo_losas"], [2, "acertijo_luz_2"], [1, "cofre_salas"]],
	"pantano": [[1, "cofre_mogote"], [1, "cofre_islote"], [1, "cofre_torre"], [1, "hallazgo_ojo"], [1, "zapato_devuelto"], [2, "estacas"],
		[2, "juncal_en_paz", "juncal_callado"], [3, "caminante_pantano"], [1, "susurro_pantano"]],
	"hondo": [[1, "cofre_hondo"], [2, "sabe:ligero"], [2, "juncal_visto"]]}
## Casillas del mapa que se llegan a ver andando por toda la región.
const CASILLAS := {"robleda": 1015, "cementerio": 238, "bosque": 1417, "cripta": 389, "mina": 733, "jardin": 333, "salas": 484, "pantano": 1483, "hondo": 296}
const BASTA := 0.85           ## con ver esta parte del mapa ya cuenta como andado entero
const ANDAR := 0.35           ## cuánto pesa lo andado; el resto es lo conseguido


static func hecho(que: Array) -> bool:
	for b: String in que.slice(1):
		if Partida.habilidades.has(b.trim_prefix("sabe:")) if b.begins_with("sabe:") else Partida.bandera(b):
			return true
	return false


## De 0 a 1.
static func andado(z: String) -> float:
	var visto: String = Partida.mapas.get(z, {}).get("visto", "")
	return minf(1.0, (visto.length() - visto.count("0")) / (CASILLAS[z] * BASTA))


## De 0 a 1.
static func de(z: String) -> float:
	var todo := 0.0
	var lleva := 0.0
	for q: Array in HECHOS[z]:
		todo += q[0]
		if hecho(q):
			lleva += q[0]
	return andado(z) * ANDAR + lleva / todo * (1.0 - ANDAR)


## Cada región pesa según lo que hay en ella.
static func total() -> float:
	var todo := 0.0
	var lleva := 0.0
	for z: String in HECHOS:
		var peso := 0.0
		for q: Array in HECHOS[z]:
			peso += q[0]
		todo += peso
		lleva += de(z) * peso
	return lleva / todo


## En número redondo. El 100 solo sale con todo hecho, y el 0 solo sin nada.
static func ciento(k: float) -> int:
	return 100 if k > 0.9999 else clampi(roundi(k * 100.0), 1 if k > 0.0 else 0, 99)
