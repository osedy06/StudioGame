class_name Voces
## Lo que cuentan los vecinos después de un ataque, según cómo acabó y lo que piensan del héroe.
## Cuando algo salió mal, alguno dice lo que vio: ahí está la pista para la próxima vez.

const PREMIO := {
	"marta": ["Hoy no pagas. Siéntate, come, y llévate esto, que no sé qué es pero brilla."],
	"bruno": ["He oído los golpes desde la forja. Trae esas herramientas, que te las dejo afiladas. Y toma hierro."],
	"tobias": ["Setenta años barriendo y nunca había barrido algo así. Esto salió entre los cascotes. Quédatelo."],
	"lia": ["¡Lo he visto todo por la rendija! Toma, es mi tesoro. No se lo digas a mi madre."],
	"rosa": ["Mira, yo no regalo nada. Esto es leña que me estorba. Y si te sirve, pues mejor."],
	"tomas": ["Yo habría salido, pero la rodilla. Ten, era de cuando la rodilla iba bien."],
	"ines": ["Pensé que esta vez nos tocaba a nosotros. Llévate esto, lo guardaba para mi abuelo."]}

const FRIO := {
	"marta": ["Ya, ya lo he oído. Que lo has echado. ¿Y quién crees que lo trajo? Antes de que llegaras no venía nada."],
	"bruno": ["Mucho ruido y poca maña. Me has espantado el fuego de la forja."],
	"tobias": ["Lo has dejado todo perdido. Muy valiente. ¿Quién lo barre?"],
	"lia": ["Mi madre dice que no hable contigo. Que donde vas tú, vienen ellos."],
	"rosa": ["Si esperas que te aplauda, ponte cómodo. Me has espantado a los clientes."],
	"tomas": ["Eso era trabajo mío. No te he pedido nada."],
	"ines": ["Los que hacen de héroe acaban ahí detrás, bajo una piedra. No me pidas que te dé las gracias."]}

const TARDE := {
	"marta": ["Lo echaste, sí. Pero esa casa ya no tiene pared."],
	"bruno": ["Llegaste. Tarde, pero llegaste. Los clavos los pongo yo."],
	"tobias": ["Mejor tarde que nunca, decía el que llegó tarde."],
	"lia": ["¡Le diste! Aunque la casa ya estaba rota."],
	"rosa": ["Medio trabajo, medias gracias."],
	"tomas": ["Una pared menos. Podría haber sido peor."],
	"ines": ["Nadie ha muerto. Hoy me basta con eso."]}

const HUISTE := {
	"marta": ["Te vi. Estabas ahí mismo, y la casa se vino abajo."],
	"bruno": ["Una espada en la mano y la casa en el suelo. No lo entiendo."],
	"tobias": ["Barrer una pared entera lleva su tiempo. Te lo digo por si te interesa."],
	"lia": ["Yo creía que ibas a ganar."],
	"rosa": ["Para mirar ya estábamos nosotros."],
	"tomas": ["Toqué la campana hasta que me dolió el brazo. ¿Para qué?"],
	"ines": ["No te culpo. Bueno, un poco."]}

const IGNORADA := {
	"marta": ["La campana se oye hasta en el bosque. No me digas que no."],
	"bruno": ["Sonó la campana y no vino nadie. Nadie."],
	"tobias": ["Tocaron a rebato. Los viejos sabemos lo que es. Los jóvenes, se ve que no."],
	"lia": ["Tomás tocó la campana muchísimo rato. ¿No la oíste?"],
	"rosa": ["Subió la bengala, sonó la campana, y tú de paseo."],
	"tomas": ["Cuando oigas esa campana, corre. Es lo único que te pido."],
	"ines": ["Miré al camino todo el rato. No venías."]}

const AUSENTE := {
	"marta": ["Ha venido algo mientras no estabas. Ya ves cómo ha quedado esa casa."],
	"bruno": ["Menudo destrozo. Estarías bajo tierra, porque la campana se oyó en todas partes."],
	"tobias": ["Hoy barro el doble. Vino algo grande y se fue tan tranquilo."],
	"lia": ["¡Vino un monstruo! Me escondí debajo de la cama."],
	"rosa": ["Te lo has perdido. Qué suerte la tuya."],
	"tomas": ["Atacaron. Toqué la campana, pero si andabas bajo tierra solo notarías temblar el suelo."],
	"ines": ["Ahí abajo no se oye nada, ¿verdad? Aquí arriba sí se oía."]}

## Lo que se vio desde las ventanas. Lo cuentan dos vecinos, cada uno con lo suyo.
const VISTO := {
	"madre": {"lia": "Se le caían trozos y luego se los comía. ¡Se los comía! Y se ponía gorda otra vez.", "tomas": "Le tiré una piedra y rebotó. Al rato le tiré otra y se le hundió. No me lo explico."},
	"manada": {"lia": "Había cuatro lobos en la calle, pero en el suelo yo solo contaba uno.", "tobias": "Le di con la escoba a uno y era humo. El de verdad estaba detrás. Casi no lo cuento."},
	"apagaluces": {"lia": "No le gustan los faroles. Cierra los ojos, como yo cuando me despiertan.", "rosa": "Se dio contra un farol y cayó como un trapo. El farol, por cierto, no lo pago yo."}}


static func tras_ataque(id: String, caso: String, tipo: String, aprecio: int, premia: bool) -> PackedStringArray:
	var p: PackedStringArray = []
	match caso:
		"salvada":
			p.append_array(PREMIO[id] if premia else FRIO[id])
		"tarde":
			p.append_array(TARDE[id] if aprecio >= 0 else FRIO[id])
			if premia:
				p.append("Pero toma. Te lo has ganado.")
		"huiste":
			p.append_array(HUISTE[id])
		"ignorada":
			p.append_array(IGNORADA[id])
		"ausente":
			p.append_array(AUSENTE[id])
	if caso != "salvada" and VISTO[tipo].has(id):
		p.append(VISTO[tipo][id])
	return p
