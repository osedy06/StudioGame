class_name Caracter
## Cómo es cada vecino: si busca conversación o la evita, y lo que dice según te trate. Lo decide memoria.gd y lo mueve vecino.gd.
## Aquí solo hay datos y textos: se pueden cambiar o añadir sin tocar nada más. Ninguno da la solución de nada.

## Quien busca conversación. "ve": a cuántos metros se fija en ti; "viene": cuánto se aleja de su sitio para alcanzarte (0, llama desde donde está);
## "anda": a qué paso; "calla": segundos de juego hasta que vuelve a buscarte. "timido": solo si le caes bien.
const GENIO := {
	"marta": {"ve": 9.0, "viene": 7.0, "anda": 1.9, "calla": 420.0},                   # madre de todos: manda, regaña y da de comer
	"bruno": {"ve": 5.0, "viene": 0.0, "anda": 0.0, "calla": 700.0},                   # callado: no deja el yunque
	"tobias": {"ve": 8.0, "viene": 6.0, "anda": 1.0, "calla": 480.0},                  # cascarrabias con cuerda para rato
	"lia": {"ve": 11.0, "viene": 11.0, "anda": 3.0, "calla": 260.0},                   # curiosa: te persigue con preguntas
	"rosa": {"ve": 7.0, "viene": 0.0, "anda": 0.0, "calla": 380.0},                    # comerciante: grita desde el puesto
	"tomas": {"ve": 9.0, "viene": 4.0, "anda": 1.2, "calla": 420.0},                   # fanfarrón de buen corazón y mala rodilla
	"ines": {"ve": 6.0, "viene": 4.0, "anda": 1.3, "calla": 600.0, "timido": true},    # reservada, con humor de cementerio
	"nico": {"ve": 6.0, "viene": 0.0, "anda": 0.0, "calla": 600.0},                    # tranquilo: que vengas tú
	"emi": {"ve": 9.0, "viene": 6.0, "anda": 2.2, "calla": 340.0},                     # asustadizo: no le gusta estar solo
	"ubalda": {"ve": 8.0, "viene": 5.0, "anda": 1.4, "calla": 500.0},                  # oficial: todo va bien, todo va muy bien
	"vera": {"ve": 10.0, "viene": 9.0, "anda": 2.4, "calla": 360.0},                   # juguetona, y algo no encaja
	"cosme": {"ve": 4.0, "viene": 0.0, "anda": 0.0, "calla": 900.0},                   # ido: vive en el mismo día
	"fermin": {"ve": 7.0, "viene": 0.0, "anda": 0.0, "calla": 500.0},                  # amable y cansado
}

## Lo que dicen al buscarte. "nueva": aún no te conocen; "herido": te ven mal; "pregunta": quieren preguntarte algo.
const BUSCA := {
	"marta": {"nueva": "¡Eh! Esa cara no la conozco. Ven, que te vea.", "herido": "¡Quiet{o|a} ahí! ¿Tú has visto cómo vienes?", "pregunta": "Espera. Llevo días queriendo preguntarte algo.",
		"rato": ["¿Has comido hoy? No me mientas.", "Ven un momento, que nadie me escucha.", "Tú. Sí, tú. ¿Adónde vas sin abrigo?", "Para un poco, que me mareas.", "Justo la persona que buscaba."]},
	"bruno": {"nueva": "Esa espada. Acércala.", "herido": "Siéntate en el yunque. Está frío.", "pregunta": "Oye. Una cosa.",
		"rato": ["Hm. Ven.", "Si tienes un minuto.", "Hoy no he hablado con nadie. Acércate.", "Deja que mire esa hoja."]},
	"tobias": {"nueva": "¡Tú! Los pies. Límpiatelos y luego te presentas.", "herido": "¡Que gotea! ¡Que alguien mire a est{e|a} pobre!", "pregunta": "Espera, que tengo una duda de viejo.",
		"rato": ["¿Te he contado lo del invierno largo?", "No corras, que levantas polvo.", "Ven, que me ha venido una historia.", "Tú tienes cara de saber escuchar.", "¡Alto! Pisas una hoja importante."]},
	"lia": {"nueva": "¡Hola! ¿Quién eres? ¿Esa espada es de verdad?", "herido": "¡Hala! ¿Te duele? ¿Llamo a Marta?", "pregunta": "¡Espera, espera! ¡Una pregunta!",
		"rato": ["¡Espérame!", "¿Adónde vas? ¿Puedo ir?", "¡Adivina lo que he encontrado!", "¡Te he pillado!", "¿Me cuentas algo? Lo que sea.", "¡Corre, ven, que se me olvida!"]},
	"rosa": {"nueva": "¡Cara nueva! ¡Primera vez, mirar es gratis!", "herido": "¡Come algo, alma de cántaro!", "pregunta": "¡Tú! Resuélveme una duda.",
		"rato": ["¡Eh! ¡Que tengo noticias frescas!", "¡Ven, que esto no se grita!", "¡Pasas de largo y me duele!", "¡Tengo castañas y un chisme!", "¡Eh, buena persona! ¡Sí, tú, no hay otra!"]},
	"tomas": {"nueva": "¡Alto! ¿Nombre, oficio y si traes comida?", "herido": "¡Herid{o|a} a la vista! ¡Que vengo! Despacio, pero vengo.", "pregunta": "Oye, tú que has visto mundo.",
		"rato": ["¡Alto! No, si es para charlar.", "¿Tienes un rato? Yo tengo la tarde.", "Informe de la guardia. ¿Quieres oírlo?", "¡Eh! ¿Me ves la lanza torcida?", "Ven, que te cuento la del oso."]},
	"ines": {"nueva": "Perdona. ¿Buscas a alguien? A alguien de aquí, digo.", "herido": "Espera. No te me quedes aquí, por favor.", "pregunta": "¿Puedo preguntarte una cosa rara?",
		"rato": ["Hoy tengo ganas de hablar con alguien que conteste.", "Tengo un momento. Aquí siempre hay un momento.", "¿Me acompañas un poco?", "No hace falta que digas nada."]},
	"nico": {"nueva": "Buenas. Hay sitio en la orilla.", "herido": "Eh. Ven, que esa sangre se lava.", "pregunta": "Oye, y dime una cosa.",
		"rato": ["Hoy no pica nada. Cuéntame algo.", "Siéntate, que el río invita.", "Pst. Aquí."]},
	"emi": {"nueva": "¡Ah! Eres una persona. Qué alivio.", "herido": "¿Qué te ha hecho eso? ¿Sigue cerca?", "pregunta": "¿Puedo preguntarte algo sin que te rías?",
		"rato": ["¡Espera! No me dejes sol... O sea, hola.", "¿Eso lo has oído tú también?", "Voy contigo un trocito. Hasta ahí.", "Menos mal que eres tú.", "¿Vienes del camino? ¿Seguía ahí?"]},
	"ubalda": {"nueva": "Un visitante. Qué ocasión tan señalada.", "herido": "En Juncal nadie sangra. Permíteme.", "pregunta": "Una formalidad.",
		"rato": ["Un momento, por el registro.", "¿Todo a tu gusto en Juncal?", "Permíteme acompañarte unos pasos.", "La Regidora saluda a sus visitantes."]},
	"vera": {"nueva": "Tú no estabas ayer.", "herido": "Se te sale el rojo.", "pregunta": "¿Jugamos a las preguntas?",
		"rato": ["Te toca.", "Te he visto antes que tú.", "¿A que no me oías venir?", "Te he guardado el sitio.", "Uno, dos, tres... ¡tú!"]},
	"cosme": {"nueva": "Chsss. Buenas.", "herido": "Eso escuece con la sal.", "pregunta": "Oye.", "rato": ["¿Ya es la hora de cenar?", "Hoy casi pica."]},
	"fermin": {"nueva": "Alguien de fuera. De fuera de verdad.", "herido": "Ven aquí. Despacio.", "pregunta": "Si tienes un momento.",
		"rato": ["Acércate, que hace días que no oigo una voz nueva.", "¿Un rato de compañía?", "Ven, que la barca no se mueve sola."]},
}

## Más saludos, para que no sea siempre el mismo. "frio" y "calido" según lo que piense de ti.
const SALUDA := {
	"marta": {"rato": ["Entra, sal o quédate, pero cierra la puerta.", "Tienes ojeras. Yo también, pero las mías son del oficio.", "Mira qué horas. Da igual qué hora sea."],
		"frio": ["Ah. Tú.", "Paga antes de sentarte.", "Hoy no queda caldo. Para ti."], "calido": ["Tu sitio está libre. Siempre está libre.", "Ya iba a salir a buscarte con el cucharón.", "Ay, qué alegría. Límpiate los pies."]},
	"bruno": {"rato": ["Hm.", "Llegas con el fuego a punto.", "Un segundo, que esto se enfría. Ya."], "frio": ["Estoy trabajando.", "¿Qué quieres?"],
		"calido": ["Pasa. Contigo no me importa parar.", "Sabía que eras tú. Pisas como quien ha aprendido."]},
	"tobias": {"rato": ["Otra vez tú, y otra vez con barro.", "Espera que apoye la escoba. O que ella me apoye a mí.", "¿Ya es hoy?"], "frio": ["Donde tú pisas, barro yo.", "No me distraigas."],
		"calido": ["Para ti dejo de barrer. No se lo digas a nadie.", "Mira quién ensucia por aquí. Me alegro."]},
	"lia": {"rato": ["¡Has tardado tres eternidades!", "Hoy soy un caballo. Habla con el caballo.", "¡Hola otra vez! Es que me gusta decirlo."], "frio": ["No te ajunto.", "Mi madre me ha dicho que no. Pero hola."],
		"calido": ["¡Eres tú, eres tú, eres tú!", "¡He ganado una apuesta! Dije que venías hoy."]},
	"rosa": {"rato": ["Compra o conversa, pero no me tapes el género.", "¿Qué se cuenta por ahí? Yo te cambio un chisme por otro.", "Hoy todo está más caro. Menos hablar."], "frio": ["Para ti, el doble.", "Los clientes hacen cola detrás. Los demás, también."],
		"calido": ["A ti te hago precio. El mismo, pero con cariño.", "Ven aquí, que contigo sí da gusto discutir."]},
	"tomas": {"rato": ["Sin novedad. Bueno, me ha picado un mosquito.", "Santo y seña. No, da igual, yo tampoco me acuerdo.", "Descansen. Eso va por mí."], "frio": ["Circula.", "Te tengo echado el ojo. El bueno."],
		"calido": ["¡Mi gente! ¿Te guardo la lanza y das una vuelta?", "Contigo aquí, la puerta se guarda sola."]},
	"ines": {"rato": ["Hoy están todos muy callados. Es broma. Mala, pero broma.", "Justo hablaba de ti. No preguntes con quién.", "Cuidado, que ahí acabo de plantar."], "frio": ["El horario de visita es corto.", "Ellos no te esperan. Yo tampoco."],
		"calido": ["Me alegra que vengas andando.", "He cortado flores de sobra. Toma una con la vista."]},
	"nico": {"rato": ["El río va despacio. Haz como él.", "Ni una escama en toda la mañana.", "Pasa por detrás, que por delante me lo cuentan los peces."], "calido": ["Te he guardado la piedra buena para sentarse."]},
	"emi": {"rato": ["¡Ay! Ah, hola.", "He contado doce ruidos hoy. Trece contigo.", "Todo controlado. ¿Se me nota que no?"], "calido": ["Contigo aquí hasta me atrevo a mirar atrás."]},
	"ubalda": {"rato": ["Hoy es un buen día en Juncal. Como ayer.", "Las cuentas cuadran. Siempre cuadran.", "Pasa, pasa. Aquí las puertas no se cierran."], "calido": ["Juncal te cuenta ya entre los suyos. No te asustes."]},
	"vera": {"rato": ["Hoy eres tú otra vez.", "Has parpadeado. Pierdes.", "Estaba jugando a que eras un árbol."], "calido": ["Eres mi amig{o|a} de hoy. Mañana te lo vuelvo a preguntar."]},
	"cosme": {"rato": ["Buenas. ¿Es por la mañana?", "La red bien, gracias.", "Ah, creí que eras el agua."]},
	"fermin": {"rato": ["Buenas. El río sigue ahí, yo también.", "Hoy he remado sin ir a ningún sitio.", "Oí tus pasos. Aquí se agradecen unos pasos."], "calido": ["Contigo el agua parece menos honda."]},
}

## Más cosas que contar, de una en una y sin repetir. "confia" solo sale con quien le cae bien.
const CUENTA := {
	"marta": {"mas": ["Tobías me ayuda a cerrar todas las noches. Barre lo que ya está barrido y se bebe lo que queda.", "Tengo una lista de lo que me debe cada uno. La uso para encender el fuego.",
		"La receta del caldo es de mi abuela. La he cambiado tanto que ya solo queda el agua.", "Un cliente me pagó una vez con una canción. No me la sé entera y me da mucha rabia.",
		"A Tomás le sirvo doble y cobro uno. Él cree que no lo sé contar.", "Las sillas las pongo patas arriba de noche. Por la mañana hay una que siempre está bien puesta."],
		"confia": ["El plato de la mesa del fondo era de mi hija. Se fue a la capital. Escribe poco, y siempre dice que está bien.", "Cuando sales por esa puerta cuento hasta cien. Tonterías mías. Luego sigo contando."]},
	"bruno": {"mas": ["El fuego de esta forja no se apaga desde antes de mí. Una vez se apagó. Tardé en volver a hablar.", "Un clavo bien hecho no lo nota nadie. Es lo mejor que se puede decir de un clavo.",
		"Lía quiere que le haga una corona. Le hice un cucharón. Lo lleva en la cabeza.", "Rosa cruza la calle para reclamarme tres panes. Yo cruzo antes.", "El hierro avisa antes de romperse. La gente no.",
		"Me gusta la lluvia en el tejado. Suena a que otro trabaja."],
		"confia": ["Guardo los guantes de mi maestro. Me quedan pequeños. Me los pruebo todos los años.", "Dicen que hablo poco. Es que lo que digo luego está dicho."]},
	"tobias": {"mas": ["Hubo un invierno tan largo que el calendario se cansó y volvió a empezar.", "Conocí al abuelo de Tomás. También guardaba la puerta. También dormía.",
		"Una vez encontré un diente de oro barriendo. Lo dejé donde estaba. Al día siguiente había dos.", "La gente mira al cielo para ver qué tiempo hará. Yo miro el suelo, que no miente.",
		"El pozo se barre por fuera. Por dentro, que lo barra quien viva ahí.", "Marta dice que me repito. Marta dice que me repito."],
		"confia": ["Cada hoja que guardo es de un año. Tengo setenta en un cajón. Hoy he guardado una por ti.", "Me da miedo que un día la plaza esté limpia. ¿Qué hago yo entonces?"]},
	"lia": {"mas": ["Rosa cuenta las castañas y siempre le falta una. Yo no digo nada. Estaba muy rica.", "Bruno me ha hecho una corona. Tiene mango.", "Ayer fui invisible toda la tarde. Nadie me vio. Bueno, Marta me dio pan.",
		"Tobías dice que cuando él era niño las piedras eran más pequeñas y han crecido.", "He puesto nombre a todas las gallinas. Todas se llaman Gallina, para no equivocarme.", "¿Sabías que si corres muy rápido la sombra se cansa?",
		"Hoy he pensado una pregunta tan difícil que se me ha olvidado."],
		"confia": ["Te voy a enseñar a Piedra. No la toques, que es tímida. Mira. Ya.", "Cuando sea mayor voy a buscar al marido de Rosa. No se lo digas, que es sorpresa."]},
	"rosa": {"mas": ["Marta y yo no nos hablamos los lunes. No sé por qué, pero lo respetamos.", "Un cliente me regateó tanto que acabé pagándole yo. No volvió a pasar. A él.",
		"Las mejores castañas están abajo. Las de arriba son para quien tiene prisa.", "Tomás viene a proteger el puesto. Lo protege de las manzanas, que desaparecen.", "Me pagaron con una moneda que tenía mi cara. Más joven. La gasté enseguida.",
		"El Tobías ese me barre el puesto con mercancía y todo."],
		"confia": ["Todos los martes pongo dos sillas. Llevo así nueve años. Los miércoles quito una.", "Te cobro porque si te regalo algo se nota que me caes bien. Y eso aquí se sabe en una hora."]},
	"tomas": {"mas": ["La del oso es corta. Vi un oso. El oso me vio. Los dos nos fuimos a casa.", "La lanza me sirve de perchero, de bastón y, una vez, de lanza.", "Los turnos de noche los hago con un ojo abierto. El otro descansa por los dos.",
		"Marta me sirve doble y cree que no me doy cuenta. No digo nada, no sea que pare.", "En la academia de guardas saqué la mejor nota en estar de pie. Mira cómo hemos acabado.", "Una vez detuve a un sospechoso toda la noche. Al amanecer era un arbusto."],
		"confia": ["Lo de la rodilla no fue peleando. Fue bailando. Contigo no me da vergüenza decirlo.", "Me siento de cara al bosque para verte volver. Digo que es la guardia."]},
	"ines": {"mas": ["Hay una lápida que limpio cada semana. Cada semana está limpia antes de que llegue.", "Los que vienen a pedir perdón vienen tarde. Los que vienen a contar cosas del día vienen siempre.",
		"Tobías quiere que lo entierren mirando a la plaza. Le he dicho que hay cola.", "Las ovejas no pasan de la verja. Los gatos, sí. Yo me fío de los gatos.", "Me preguntan si no me da miedo. Me da más miedo el mercado."],
		"confia": ["Le he hablado de ti a mi abuelo. Le has caído bien. O eso, o hacía viento.", "He empezado a dejar una ventana encendida. Para que sepas que aquí hay alguien despierto."]},
	"nico": {"mas": ["La caña es de un árbol que ya no está. A veces se dobla hacia donde estaba.", "Los peces listos no pican. Los que saco son buena gente.", "Mi primo habla con los patos. Lo malo es que le han cogido confianza.",
		"El agua de hoy no es la de ayer, dicen. Yo a esa ola la conozco.", "Una vez pesqué una bota. Al día siguiente, la otra. Las llevo puestas."],
		"confia": ["Pesco sin anzuelo desde hace años. Me gusta la compañía."]},
	"emi": {"mas": ["Un búho me siguió dos días. Al tercero lo seguí yo, por educación.", "Duermo con las botas puestas y un cuchillo de untar. El otro lo perdí.", "Nico me enseñó a encender fuego. Tardé cuatro horas. Él ya había cenado.",
		"Tengo un mapa del bosque. Lo hice yo. No coincide con nada.", "Hay un árbol que se parece a mi tío. Le doy los buenos días por si acaso.", "Si me oyes cantar es para que las cosas sepan que voy."],
		"confia": ["No me perdí. Me fui de casa. Decir que me perdí queda mejor."]},
	"ubalda": {"mas": ["Este año no ha habido entierros en Juncal. El pasado tampoco. No recuerdo ninguno.", "La lluvia aquí es muy considerada. Llega cuando ya está todo mojado.", "Mandé hacer un cartel de bienvenida. Lo leemos nosotros.",
		"El tejado del ayuntamiento lo arreglamos mañana. Está en el orden del día. Siempre está."]},
	"vera": {"mas": ["Me sé un secreto, pero me dijeron que lo olvidara y casi me sale.", "Mi muñeca no se moja nunca. Yo tampoco.", "Cuando me escondo, tardan mucho en encontrarme. La última vez aún no han venido.",
		"Cosme huele a río. Todos olemos a río. Tú hueles a camino.", "¿Me enseñas tu sombra? La mía está abajo."]},
	"cosme": {"mas": ["Este nudo lo aprendí de mi padre. O se lo enseñé yo.", "El pez que busco es grande. Me lo dijo el agua.", "Dejé la cena en el fuego. Seguirá caliente.", "Hay días en que la red tira de mí. Suelto un poco y ya."]},
	"fermin": {"mas": ["La barca se llama Mañana. Le puse el nombre el primer día.", "Vera me cuenta siempre el mismo sueño. Yo hago como que es nuevo.", "He aprendido a no preguntar la hora. Me miran con pena.",
		"Una noche conté las ventanas encendidas. Otra noche conté a la gente. No salía la misma cuenta."],
		"confia": ["Si algún día sales de aquí del todo, di mi nombre en algún sitio seco."]},
}

## Charla de cada día, cuando ya ha contado lo suyo: una de la primera lista con una de la segunda. Cualquiera va con cualquiera.
const HOY := {
	"marta": [["Hoy el caldo lleva nabo.", "Se me ha roto otra jarra.", "Hoy ha venido Tomás dos veces antes del mediodía.", "He fregado el suelo y ya no se nota.", "El pan ha subido más de la cuenta.", "Hoy he encontrado una bota en la despensa.", "Me ha sobrado una silla y no sé de dónde."],
		["Tú come y no preguntes.", "Así que hoy no me toques las narices. A ti te lo digo con cariño.", "Luego dicen que me quejo.", "Ya me dirás tú si esto es vida. Pues lo es.", "Si ves a Tobías, que venga con la escoba.", "En fin. Abrígate."]],
	"bruno": [["Hoy, herraduras.", "El carbón viene húmedo.", "He roto un martillo.", "Hoy el hierro obedece.", "Me han encargado una veleta.", "Llevo tres clavos torcidos."], ["Pasa.", "Mañana, más.", "No es grave. Nada lo es, a su temperatura.", "Se arregla golpeando.", "No se lo cuentes a Marta.", "Eso es todo. Hoy ha sido un día largo de hablar."]],
	"tobias": [["Hoy he llenado cuatro cubos.", "El viento ha cambiado de esquina.", "Me ha crujido la espalda y ha contestado la escoba.", "Hoy hay una paloma nueva.", "He encontrado un botón que no es de nadie.", "Esta mañana la plaza estaba más grande."],
		["En mis tiempos eso traía nieve.", "Lo apunto y luego no encuentro dónde.", "Nadie se fija en estas cosas. Por eso las digo.", "A los setenta y nueve ya nada te pilla barriendo.", "Mira por dónde pisas cuando te vayas.", "Y así llevamos setenta años."]],
	"lia": [["Hoy he saltado once veces sin parar.", "He visto una nube con forma de Rosa.", "Me he comido una castaña del suelo.", "Hoy soy capitana.", "Tengo un moratón que parece un pez.", "He hecho una casa para un caracol.", "Se me mueve otro diente."],
		["¿Tú sabes hacer eso?", "Es un secreto. Bueno, ya no.", "Marta dice que ya vale. Pero no vale.", "Te dejo contarlo, pero di que fui yo.", "¡Mañana, el doble!", "¿A que es lo mejor que te han dicho hoy?"]],
	"rosa": [["Hoy, castañas gordas.", "He vendido tres panes y medio.", "Un señor me ha preguntado si esto era fresco.", "Se me ha escapado una manzana cuesta abajo.", "Hoy no ha regateado nadie.", "Me falta una castaña."],
		["Y así no hay quien se haga rica.", "Esto antes no pasaba. Pasaba otra cosa peor.", "Tú no sabrás nada, claro.", "Si vas a comprar, compra. Si no, quédate, que hace frío.", "El precio sigue siendo el precio.", "Se lo he contado a todos y tú eres la última persona en enterarse."]],
	"tomas": [["Hoy ha pasado un carro.", "Se me ha dormido una pierna.", "He dado el alto a una cabra.", "Hoy la silla cojea.", "He pulido el casco por un lado.", "Me ha parecido ver algo entre los árboles. Era un árbol."],
		["Todo queda en el informe. Si alguien lo pide.", "La frontera, segura.", "No me des las gracias. Bueno, si quieres.", "Son muchos años de oficio.", "¿Qué hora es? ¿No es ya la hora de Marta?", "Podría haber sido un dragón. No lo fue."]],
	"ines": [["Hoy he cortado las zarzas de la verja.", "Han salido setas junto a un señor muy serio.", "Hoy he hablado sola un rato.", "Se ha posado un cuervo en la cruz grande.", "He cambiado el agua de los jarrones.", "Hoy ha venido una visita y no ha dicho a quién."],
		["Aquí eso es mucho movimiento.", "A mi abuelo le habría hecho gracia.", "No es triste. Es tranquilo, que es otra cosa.", "Luego he cenado bien.", "Los de dentro no se han quejado.", "Y ya ha pasado el día."]],
	"nico": [["Hoy ha bajado una rama con nido.", "Ha picado uno y nos hemos arrepentido los dos.", "El corcho lleva quieto desde el alba.", "Hoy el agua huele a lluvia de otro sitio.", "Un pato me ha mirado mal."], ["No hay prisa.", "Eso significa algo, pero no sé qué.", "Mañana le pregunto a mi primo.", "Yo aquí sigo.", "El río sabrá."]],
	"emi": [["Hoy he andado en círculo, pero más grande.", "He encontrado una huella pequeñísima.", "Se me ha apagado el fuego dos veces.", "He visto un ciervo. Él me vio antes.", "Hoy he subido a un árbol. Bajé de noche."], ["Estoy bien. ¿Por qué lo preguntas?", "No le cuentes esto a Nico.", "Mañana saldrá mejor. O igual.", "¿Eso ha sido una rama? Ha sido una rama.", "Voy aprendiendo. Despacio y con miedo, pero voy."]],
	"ubalda": [["Hoy hemos aprobado el acta de ayer.", "La campana está en perfecto estado.", "Los vecinos están contentos.", "He pasado revista a las pasarelas.", "Hoy hay sopa para todos."], ["Como siempre.", "Consta en acta.", "Nada que declarar.", "Mañana lo repetiremos.", "Puedes contarlo en tu pueblo."]],
	"vera": [["Hoy he contado ranas.", "He ganado al escondite otra vez.", "Hoy el agua está contenta.", "He dibujado una casa sin puerta.", "Me he peinado con el río."], ["¿Y tú?", "No lo digas alto.", "Ayer también.", "Te dejo jugar mañana, que es hoy.", "Se me ha olvidado el final."]],
	"cosme": [["Hoy he cosido la red.", "El agua viene mansa.", "Se me ha ido uno enorme.", "Tengo hambre de hace mucho."], ["Mañana será mejor.", "Ya casi es la hora.", "Chsss, que se espantan.", "Díselo a mi mujer, si la ves."]],
	"fermin": [["He achicado la barca.", "Hoy no ha cruzado nadie.", "Hay niebla baja.", "He afilado un remo, por hacer algo.", "Vera me ha ganado al escondite."], ["Con calma se llega. O no se llega, pero con calma.", "Aquí los días no pesan. Eso es lo malo.", "Tú sigue pisando firme.", "Mañana remaré al revés, a ver.", "Gracias por preguntar. Nadie pregunta."]],
}

## Lo que has hecho en esta vida y ha llegado a sus oídos. Cada cosa se dice una vez. Qué significa cada clave está en memoria.gd.
const VIVIDO := {
	"defendio": {"marta": "Desde lo del ataque duermo con una zapatilla puesta. Desde que estabas tú, solo con una.", "tomas": "He puesto tu nombre en el informe de la guardia. Lo he escrito bien y todo.", "lia": "Estoy haciendo un dibujo de cuando echaste a aquello. Tú eres el grande.",
		"rosa": "He vendido más desde que defiendes el pueblo. El miedo quita el hambre. Tú la das.", "bruno": "Vi cómo lo echabas. Bien.", "tobias": "Lo que dejaste tirado lo he barrido con gusto. Con un poco de gusto.", "ines": "Aquel día preparé un hueco. Lo he vuelto a tapar. Gracias por el trabajo doble."},
	"defendio3": {"marta": "En el Jarro ya hay un guiso con tu nombre. Lleva mucha pimienta.", "tomas": "He pensado en jubilarme y dejarte la silla. Es buena silla.", "lia": "Ahora todos los niños juegan a ser tú. Todos soy yo.", "rosa": "Ya no digo «el pueblo». Digo «el pueblo de ahí donde vive quien lo defiende». Es largo, pero vende.",
		"bruno": "He forjado la campana más fuerte. Para que te llegue.", "tobias": "De ti se hablará cuando yo no esté. Y yo llevo setenta años sin irme.", "ines": "Hace tiempo que no me encargan una lápida. No me acostumbro. No quiero acostumbrarme."},
	"huyo": {"marta": "Aquel día te esperé con la puerta abierta. Hacía frío.", "tomas": "Yo tampoco salí aquella vez. Por eso no te digo nada. Pero no se me olvida, ni lo tuyo ni lo mío.", "lia": "Cuando vino aquello, ¿tenías miedo? Yo sí. Se puede decir.",
		"rosa": "La gente habla de aquel día. Yo no. Yo solo te miro y cobro.", "bruno": "Una espada colgada también se oxida.", "tobias": "Aquella vez barrí solo. Es lo normal. Pero lo barrí todo.", "ines": "Correr no es malo. Ahí dentro hay muchos que no corrieron."},
	"obra": {"bruno": "He visto lo que levantaste. Los clavos, derechos. No me lo esperaba.", "tobias": "Pared nueva, polvo nuevo. Está bien hecha. Lo digo una vez.", "rosa": "Dicen que reconstruyes gratis. Tengo una balda que cojea.", "lia": "¿La pared la hiciste tú? He escrito mi nombre detrás. Pequeñito.", "marta": "Romper sabe cualquiera. Lo de levantar me ha gustado más."},
	"otra_vida": {"marta": "Me suena tu forma de coger la cuchara. ¿Has trabajado aquí?", "bruno": "Hay una muesca en el mostrador a la altura de tu mano. No sé quién la hizo.", "tobias": "Tengo una hoja guardada con un nombre. Es el tuyo. No la guardé yo.", "lia": "He soñado contigo antes de conocerte. Te caías.",
		"rosa": "Mi cuaderno dice que me debes una castaña. La letra es mía. La fecha, no.", "tomas": "Te di el alto y me contestaste antes de que preguntara. Curioso.", "ines": "Hay una piedra sin nombre al fondo. Cuando pasas, el musgo se aparta. Será el viento.",
		"nico": "El río trajo ayer una bota de tu número.", "emi": "Vi tus huellas en un camino al que aún no habías ido.", "fermin": "Yo a ti ya te crucé. No me hagas caso. O hazme."},
	"almacen": {"bruno": "La casa de pizarra vuelve a tener luz. Buen tejado.", "tobias": "Por fin alguien abre esa casa. Veinte años barriéndole la puerta a nadie.", "marta": "Ya tienes casa en Robleda. Pequeña y llena de trastos, como todas.", "rosa": "¿Ahora tienes dónde guardar? Pues ya no hay excusa para no comprar."},
	"hacha": {"emi": "Los árboles te miran distinto desde que llevas hacha. A mí también me miraban, y era para reírse.", "tobias": "Cada árbol que cortas son mil hojas menos. No sé qué sentir.", "lia": "¿Me haces una espada con un palito? Uno pequeño."},
	"pico": {"bruno": "¿Cómo va ese pico? Era feo ya cuando lo hice.", "tomas": "Un pico al hombro impone más que una lanza. No se lo digas a mi lanza."},
	"zona_bosque": {"tomas": "Has cruzado mi puerta y has vuelto. Eso lo cuento como victoria mía también.", "lia": "¿El bosque es muy grande por dentro? ¿Más que por fuera?", "marta": "Traes agujas de pino en el pelo. Al bosque se va con gorro.", "rosa": "Si vuelves del bosque con setas, primero las pruebas tú."},
	"zona_cementerio": {"marta": "¿Has visto a Inés? Dile que coma. Que coma algo que no sea callada.", "tobias": "Vienes del camposanto. Se nota porque no levantas polvo.", "lia": "¿Es verdad que Inés habla con su abuelo? ¿Y qué le dice él?"},
	"zona_cripta": {"ines": "Hueles a piedra cerrada. No me cuentes. O cuéntame solo si había flores.", "tobias": "Si has bajado ahí, sacúdete antes de pisar la plaza. Ese polvo no lo quiero.", "marta": "Tienes las manos heladas. Hay fríos que no se quitan con caldo, pero se intenta."},
	"zona_mina": {"bruno": "Llevas polvo de la mina en los hombros. Conozco ese polvo. No te lo sacudas aquí.", "tomas": "¿La mina? Yo bajé una vez hasta el primer escalón. Era un escalón muy serio.", "rosa": "Vienes brillando. Cristal, ¿no? Aquí se paga bien, si no preguntas cuánto."},
	"zona_jardin": {"emi": "¿Has entrado donde los setos? Yo entré a por una pelota. No era mía. Aún no he vuelto a entrar.", "lia": "Un jardín donde te pierdes a propósito. Es la mejor idea que ha tenido nadie.", "tobias": "Tanto seto y ningún jardinero. Eso no se cuida solo. O sí, y es peor."},
	"zona_salas": {"nico": "Vienes de un sitio sin ruido. Se te ha quedado en la ropa.", "ines": "Dicen que hay salas donde no suena nada. Me habría gustado criarme allí.", "tobias": "Ahí abajo no hay polvo, ¿verdad? Eso me contaron. No me lo creí."},
	"zona_pantano": {"nico": "Hueles a pantano. El río de aquí viene de allí. No se lo digas a nadie que lo beba.", "marta": "¿De dónde sale ese barro? Fuera. Las botas, fuera. Tú, dentro.", "rosa": "¿Has estado en Juncal? ¿Y es verdad que no regatean? Qué sitio tan triste.", "emi": "Yo llegué hasta donde empieza el barro. Había una luz muy amable. Por eso me fui."},
	"zona_hondo": {"fermin": "Has bajado. Se te ve en los ojos, que miran un poco más abajo que antes.", "nico": "Tienes agua en los oídos que no es de ningún río que yo conozca."},
	"juncal_en_paz": {"marta": "Ha venido por el camino un viento con olor a vela. He puesto un plato más. No sé por qué.", "fermin": "Hoy ha amanecido. Ya sé que amanece siempre. Aquí no."},
}
