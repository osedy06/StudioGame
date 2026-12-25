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

## Lo que dice el dueño de la casa atacada. Lo suyo pesa más que la simpatía.
const MI_CASA := {
	"marta": {"salvada": "Era mi taberna. Mi casa. Toqué la campanilla y viniste. Eso no se me olvida, ni a la hora de cobrar.",
		"tarde": "Se oye el viento por la pared del comedor. Pero lo echaste, y yo sigo aquí.",
		"huiste": "Te vi por la ventana de mi propia casa. Te vi darte la vuelta. La cama te va a costar lo que vale.",
		"ignorada": "Toqué hasta quedarme sin brazo. Mi taberna, %s. Donde has dormido tú.", "ausente": "Mira mi pared. No sabías nada, ya lo sé. Pero mírala."},
	"bruno": {"salvada": "Tengo la forja en pie por ti. Mientras yo tenga fuego, tú tienes precio de amigo.",
		"tarde": "La pared se arregla. El yunque no se ha movido. Hemos tenido suerte los dos.",
		"huiste": "La espada que llevas pasó por mis manos. Y la usaste para correr.",
		"ignorada": "Solté el martillo para tocar la campanilla. Tendría que haberme quedado con el martillo.", "ausente": "Hay un agujero en mi herrería. Entra el fresco. Eso es lo único bueno."},
	"tobias": {"salvada": "Setenta años en esa casa. Hoy pensé que era el último. Gracias, de verdad.",
		"tarde": "He barrido media pared de mi casa. La otra media sigue en su sitio, y eso es cosa tuya.",
		"huiste": "Soy viejo, no ciego. Te fuiste.", "ignorada": "A mi edad tocar esa campanilla cuesta. Pensé que serviría de algo.",
		"ausente": "Se me ha caído la casa a trozos y no había nadie. No es culpa tuya. Es que no había nadie."},
	"lia": {"salvada": "¡Salvaste mi casa! ¡La mía! ¡Toqué la campanilla y viniste corriendo!",
		"tarde": "Mi cama está llena de piedras, pero mi madre dice que estamos bien.",
		"huiste": "Yo toqué y toqué. Y tú me miraste. Y te fuiste.", "ignorada": "Toqué la campanilla muy fuerte. ¿No era para eso?",
		"ausente": "Rompieron mi casa. Mi madre lloró, pero dice que era el polvo."},
	"rosa": {"salvada": "Todo lo que tengo está en esa casa. Para ti, desde hoy, el pan al precio que me cuesta a mí.",
		"tarde": "Me falta una pared y me sobran castañas asadas. Bueno. Peor habría sido sin ti.",
		"huiste": "Mi casa por los suelos y tú con las piernas enteras. Ya haremos cuentas.",
		"ignorada": "Llevo treinta años contando monedas. También sé contar quién no vino.", "ausente": "Cuando vuelvas a irte tan lejos, avisa. Así sé que estoy sola."},
	"tomas": {"salvada": "Yo guardo la puerta y tú me has guardado la casa. Te debo una de las grandes.",
		"tarde": "Tengo goteras en una pared. Nunca había visto una gotera en una pared.",
		"huiste": "En mis tiempos, al que se iba así no se le abría la puerta.", "ignorada": "Tocar para avisar a los demás es mi oficio. Tocar para mí, y que no venga nadie, es otra cosa.",
		"ausente": "Me pilló en casa, sin lanza y sin ti. Así está la pared."},
	"ines": {"salvada": "Esa casa era de mi abuelo. Si hubiera caído, no me quedaba nada suyo de este lado.",
		"tarde": "Queda la mitad de la casa de mi abuelo. La mitad es más que nada.",
		"huiste": "Los del cementerio tampoco se movieron. Pero ellos tienen excusa.", "ignorada": "Toqué la campanilla de mi abuelo. Hacía años que no sonaba. No vino nadie.",
		"ausente": "La casa de mi abuelo tiene un agujero. Él habría sabido arreglarlo."}}

## Lo que grita al tocar la campanilla de su puerta.
const AUXILIO := ["¡Aquí! ¡A mi casa!", "¡Ayuda!", "¡Que se me cae la casa!", "¡Aquí, por favor!"]

## Lo que contesta desde dentro quien llama a su puerta de noche, según el trato.
const PUERTA := {"enfadado": "«Sé quién eres. No pienso abrir.»", "frio": "«Es tarde. Vuelve mañana, si acaso.»",
	"normal": "«¿Quién es? Ya estoy en la cama. Mañana hablamos.»", "amigo": "«¿Eres tú? Mañana sales con algo caliente en el estómago, prometido. Ahora, a dormir.»"}

## Lo que se vio desde las ventanas. Lo cuentan dos vecinos, cada uno con lo suyo.
const VISTO := {
	"madre": {"lia": "Se le caían trozos y luego se los comía. ¡Se los comía! Y se ponía gorda otra vez.", "tomas": "Le tiré una piedra y rebotó. Al rato le tiré otra y se le hundió. No me lo explico."},
	"manada": {"lia": "Había cuatro lobos en la calle, pero en el suelo yo solo contaba uno.", "tobias": "Le di con la escoba a uno y era humo. El de verdad estaba detrás. Casi no lo cuento."},
	"apagaluces": {"lia": "No le gustan los faroles. Cierra los ojos, como yo cuando me despiertan.", "rosa": "Se dio contra un farol y cayó como un trapo. El farol, por cierto, no lo pago yo."}}


static func tras_ataque(id: String, caso: String, tipo: String, aprecio: int, premia: bool, suya := false) -> PackedStringArray:
	var p: PackedStringArray = []
	if suya:
		p.append(MI_CASA[id][caso].replace("%s", Partida.nombre))
		if caso != "salvada" and VISTO[tipo].has(id):
			p.append(VISTO[tipo][id])
		return p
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
