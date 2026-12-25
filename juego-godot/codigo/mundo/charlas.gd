class_name Charlas
## Lo que cada vecino puede decir además de sus palabras de siempre (dialogos.gd). Quién lo dice y cuándo lo decide memoria.gd.
## Aquí solo hay textos: se pueden cambiar o añadir sin tocar nada más. Ninguno da la solución de nada.

## Al volver a hablar con alguien: [de día, de noche].
const SALUDOS := {
	"marta": ["Otra vez por aquí, %s. Hay caldo.", "A estas horas solo entran borrachos y tú, %s."],
	"bruno": ["Habla fuerte, que el yunque me ha dejado medio sordo.", "De noche se ve mejor el color del hierro. Por eso no duermo."],
	"tobias": ["Cuidado con el montón, que lo acabo de juntar.", "De noche también cae polvo, %s."],
	"lia": ["¡%s! ¡Has vuelto!", "Shhh. Se supone que estoy dormida."],
	"rosa": ["Mirar es gratis. Tocar, no.", "Está cerrado, %s."],
	"tomas": ["Alto ahí. Ah, eres tú.", "¿Quién va? Ya. Tú. Siempre tú."],
	"ines": ["Pisa por el camino, por favor. Los demás están descansando.", "De noche hay que hablar bajo aquí. No por respeto. Por prudencia."],
	"nico": ["Siéntate, pero no hagas sombra en el agua.", "De noche pican más. No siempre son peces."],
	"emi": ["¿Has venido por el camino? ¿Por cuál de ellos?", "Acércate al fuego. Más. Donde te vea."],
	"ubalda": ["Juncal te da los buenos días, %s.", "Las buenas gentes de Juncal ya duermen. Yo no duermo."],
	"cosme": ["No hagas ruido, que hoy pican.", "De noche la red pesa más. Vacía, pero pesa más."],
	"vera": ["¿Me has traído algo?", "Por la noche el agua habla. ¿Tú la entiendes?"],
	"fermin": ["Cuidado con esa tabla. Y con la otra.", "Siéntate, %s. A estas horas prefiero que haya alguien."],
}

## Si se le pregunta muchas veces seguidas.
const PESADO := {
	"marta": "Si vienes otra vez te pongo un delantal.", "bruno": "Cada vez que me paras, el hierro se enfría.", "tobias": "A este paso te barro a ti.",
	"lia": "¿Jugamos a que preguntas tú y contesto yo? Ah, ya estamos.", "rosa": "Preguntar también gasta el puesto.", "tomas": "Ya te he dicho lo que sé. Es poco.",
	"ines": "Aquí la gente suele hablar menos.", "nico": "Me espantas los peces.", "emi": "Tantas preguntas me ponen nervioso.",
	"ubalda": "Insistes mucho. En Juncal no insistimos.", "cosme": "Chsss.", "vera": "Ya te lo he dicho. ¿O se lo dije a otro?", "fermin": "El río también repite, y nadie se queja."}

## Conversación de cada uno. Se van diciendo de una en una y sin repetir. Con [bandera, texto], solo si eso ya ha pasado; con "!bandera", solo si no.
const FONDO := {
	"marta": ["El Jarro Torcido se llama así por el jarro. Lo hizo Bruno el día que se casó. No lo menciones.",
		"Guardo un plato en la mesa del fondo. No es para nadie. Es por si acaso.",
		"Rosa dice que mi pan es de ayer. El suyo es de anteayer, y yo no digo nada.",
		"Antes venía gente de la capital. Bebían mucho y preguntaban por la Reina muy bajito.",
		"Si oyes a Lía contar una historia, réstale la mitad. De la mitad que queda, fíate."],
	"bruno": ["El hierro del bosque sale con burbujas. Como si se hubiera enfriado deprisa. No sé qué pudo enfriarlo.",
		"Forjé la campana de la plaza. La primera se rajó sola, una noche, sin que nadie la tocara.",
		"Marta me sirve el caldo en un jarro que le hice yo. Está torcido. Nunca me ha dicho nada, y se lo agradezco.",
		"Una espada es una pregunta. Lo malo es que solo sabe hacer una.",
		"Tomás me trae la lanza todos los meses. No está mellada. Creo que viene a hablar."],
	"tobias": ["He barrido esta plaza cuando era cuadrada. Nadie se acuerda. Yo sí.",
		"La escoba es la misma de siempre. Le he cambiado el palo cuatro veces y la paja, doce.",
		"Las hojas caen siempre del mismo lado. Un día cayeron del otro. No salí de casa.",
		"Fui a la capital una vez. Está muy limpia. No me gustó nada.",
		"Lía me ayuda a barrer. Es decir, tengo que barrer dos veces."],
	"lia": ["Tomás ronca de pie. Lo he visto.", "Tengo una piedra que parece un perro. Se llama Piedra.",
		"Si te tapas un oído junto al pozo, oyes el mar. Nico dice que el mar no suena así.",
		"De mayor voy a ser como tú, pero sin caerme.", "Marta hace magdalenas los días que está triste. Hoy huele a magdalenas."],
	"rosa": ["Las castañas las cuento de noche. Siempre falta una. Siempre la misma.",
		"Bruno me debe tres panes desde la nevada. Yo no olvido. Él tampoco, que cruza por el otro lado.",
		"Mi marido fue al mercado de la capital. Vuelvo el martes, dijo. No dijo cuál.",
		"El precio es el precio. Pero si algún día tienes hambre de verdad, no mires el precio.",
		"Dicen que en Juncal hay un puesto como el mío, sin nadie. Así cualquiera no discute."],
	"tomas": ["Me dieron la lanza el día que se jubiló el otro guarda. El otro guarda era yo, pero más joven.",
		"En veinte años he dado el alto a once personas. Nueve eran Tobías.",
		"La puerta se cierra por dentro. Siempre me ha parecido raro que tenga marcas por dentro.",
		"Lía dice que ronco. Es para despistar.", "Echo de menos tener miedo de cosas pequeñas."],
	"ines": ["A mi abuelo le dejo castañas. A la mañana siguiente están las cáscaras.",
		"Me vine a vivir aquí porque es tranquilo. La gente, digo. El sitio no tanto.",
		"Hay flores que no planto yo. Las riego igual.",
		"Marta me guarda comida y no pregunta por qué no bajo al pueblo. Por eso bajo a verla."],
	"nico": ["Un pez muy viejo vive bajo el puente. Nos conocemos. No nos fiamos.",
		"Tuve una barca. Se fue sola río abajo, un día sin corriente.",
		"Todo lo que se cae en Robleda pasa por aquí tarde o temprano. Un sombrero, una puerta, una carta.",
		"Emi es buen chico. Caza fatal. Creo que los avisa."],
	"emi": ["Llevo tres semanas siguiendo unas huellas. Ayer me di cuenta de que son mías.",
		"No he matado nunca nada. No se lo digas a Nico.",
		"Por la noche oigo ramas. Me digo que es el viento. El viento me contesta que sí.",
		"La manta con mi nombre no la bordó nadie que yo conozca."],
	"ubalda": ["Aquí todas las casas tienen luz. Compruébalo. Todas las noches, la misma luz.",
		"El censo de Juncal es fácil. No nace nadie y no se va nadie. Un pueblo estable.",
		"El reloj está parado a la hora en que somos más felices."],
	"cosme": ["Mi mujer me espera para cenar. Llevo aquí desde esta mañana. O desde otra.",
		"Una vez saqué una puerta. La abrí. Daba al agua.", "Tengo las manos frías. Las he tenido siempre frías, creo."],
	"vera": ["Sé contar hasta cien. Después empieza otra vez el mismo día.", "Fermín se ha hecho viejo muy deprisa. Los demás no.",
		"¿En tu pueblo hay niños? ¿Juegan a esconderse? Yo soy muy buena."],
	"fermin": ["Cruzo a poca gente. A los de aquí nunca les ha hecho falta salir.", "Remo con el derecho porque el izquierdo recuerda cosas.",
		"Cuando llegué tenía el pelo negro. Vera me llegaba por aquí. Me sigue llegando por aquí.",
		"Le hablo al agua. No por loco. Por educación."],
}

## Noticias: lo que ha pasado de verdad. El testigo lo sabe enseguida; a los demás les va llegando en el orden escrito, y cada uno lo cuenta peor.
const NOTICIAS := {
	"bestia_plaza": {"tobias": "Así que has sacado aquello de las ruinas. Quedan tres carretas de cascotes. No es una queja. Bueno, sí.",
		"lia": "¡Tiraste al monstruo de las ruinas! Rosa dice que era como dos casas. ¿Era como dos casas?",
		"rosa": "Dicen que lo de las ruinas era como cuatro casas y que lo echaste a gritos. Desde luego, gritar gritaste.",
		"bruno": "Lo de las ruinas lo oí desde la forja. Esa espada no debería haber aguantado. Tú tampoco.",
		"tomas": "Me cuentan que en las ruinas había un dragón. No era un dragón, ¿verdad? Dime que no.",
		"ines": "Aquí llegó que habías derribado media plaza tú sol{o|a}. Pensé: otro para mi abuelo. Me alegro de verte."},
	"bestia_claro": {"nico": "Anoche silbé. Primera vez en doce años. No vino nadie, y me eché a llorar como un tonto.",
		"emi": "En el claro ya no hay nada, ¿no? He dormido sin botas. No sabes lo que es eso.",
		"tomas": "Han vuelto los pájaros por el lado del bosque. Llevaba tanto sin oírlos que les di el alto.",
		"lia": "Dicen que la bestia del bosque no tenía ojos. Entonces, ¿con qué lloraba?",
		"marta": "Cuentan que en el claro vencías a la bestia cantándole. Con la voz que tienes, me lo creo.",
		"bruno": "Los bichos del bosque le tenían miedo a la del claro. Ahora no le tienen miedo a nadie. Abre el ojo."},
	"reina_cripta": {"ines": "Las flores de esta mañana estaban abiertas. Todas. También las cortadas.",
		"tobias": "Setenta años con la misma historia, y ahora tiene final. Voy a tener que aprenderme otra.",
		"marta": "Me han dicho que la Reina descansa. He quitado el espejo del pasillo del trapo que lo tapaba.",
		"rosa": "Dicen que la Reina te dio la corona y que la has vendido. Si la has vendido, dime a quién.",
		"tomas": "Esta noche no he oído a nadie cantar bajo la muralla. No he pegado ojo del silencio.",
		"emi": "Antes venían de uno en uno. Desde lo de la cripta, vienen acompañados."},
	"caballero_mina": {"bruno": "La mina suena a mina otra vez. Agua, piedra y nada más. Ya se puede bajar a buscar a alguien.",
		"tobias": "Bruno ha limpiado la forja de arriba abajo. Solo lo hace cuando está contento o cuando ha llorado.",
		"lia": "¿Es verdad que en la mina había un señor hecho de espejo? ¿Y si te mirabas en él, quién ganaba?",
		"tomas": "Un caballero entero de cristal, dicen. Y yo aquí, con un casco que tiene un nido.",
		"nico": "Los que vuelven del camino dicen que las cosas de ahí fuera han aprendido. ¿De quién habrán aprendido?"},
	"ladron_vencido": {"tomas": "¿El de la capucha ha caído? Me habría gustado estar. Sentado, pero estar.",
		"rosa": "Se acabó el encapuchado, me dicen. Hoy he dejado el puesto solo un rato. Por probar.",
		"lia": "Dicen que el ladrón tenía cuatro brazos. Yo con cuatro brazos ayudaría en casa el doble."},
	"ladron_amigo": {"tomas": "Te han visto charlando con el de la capucha. No voy a preguntar. Pero si pregunta por mi casco, no lo he visto.",
		"marta": "Anoche dejaron en mi puerta una cuchara que perdí de niña. Tú de esto no sabes nada, claro."},
	"cofre_vertigo2": {"nico": "Bruno estuvo aquí ayer. Se sentó, no pescó nada y se fue sonriendo. ¿Qué le has dado?"},
	"templada": {"bruno": "¿Cómo se porta la hoja? No me lo digas. Se le nota en cómo la llevas.",
		"tomas": "Esa espada canta distinto. Bruno no templa para cualquiera. A mí me dijo que para la siesta me bastaba la lanza.",
		"lia": "¿Me dejas ver la espada? Solo verla. Bueno, y tocarla. Bueno, y ya."},
	"juncal_en_paz": {"nico": "Han bajado velas por el río. Muchas, encendidas, sin que las lleve nadie. Me quité el sombrero.",
		"emi": "Las luces del pantano ya no me llaman por mi nombre. No sabía que lo hacían hasta que han parado."},
}

## Lo que notan al mirarte. "otra" se repite cada vez que pasa; lo demás se dice una sola vez por vida.
const NOTAN := {
	"herido": {"otra": true, "marta": "Estás sangrando en mi suelo. Siéntate ahora mismo y come algo.", "bruno": "Eso no lo arregla un martillo. Ve a que te vea Marta.",
		"tobias": "Vas dejando un rastro rojo. Lo barro yo, no te preocupes. Preocúpate tú de lo otro.", "lia": "Tienes sangre. ¿Es tuya? ¿Te duele? ¿Me enseñas?",
		"rosa": "Cómete algo antes de caerte encima de la fruta.", "tomas": "He visto gente volver mejor que tú. En camilla.",
		"ines": "No. Todavía no. Aquí no hay sitio para ti, ¿me oyes?", "nico": "Lávate eso río abajo, que el agua se enseña a los de arriba.",
		"emi": "Échate junto al fuego. Yo vigilo. Lo digo en serio, vigilo.", "ubalda": "Qué color tan vivo. Hacía tiempo que no lo veía.",
		"cosme": "Gotea fuera de la red, si puedes.", "vera": "A mí ya no me sale de eso.", "fermin": "Aprieta ahí. Así. No dejes que toque el agua."},
	"ausente": {"otra": true, "marta": "Te daba por muert{o|a}. Tu caldo se lo comió Tomás.", "bruno": "Cuánto tiempo. Empezaba a pensar que habías bajado y no habías subido.",
		"tobias": "Han caído dos otoños de hojas desde que no te veo. O dos tardes, no sé.", "lia": "¡Has tardado muchísimo! Me ha dado tiempo a perder un diente.",
		"rosa": "Mira quién vive.", "tomas": "Iba a salir a buscarte. Iba.", "ines": "Todos los días miro si hay una piedra nueva. Hoy tampoco. Bien.",
		"nico": "Creí verte pasar flotando, pero era un tronco.", "emi": "Pensé que te habías perdido. Luego pensé que el perdido era yo.",
		"fermin": "Has vuelto. La gente que vuelve me gusta."},
	"espada": {"marta": "Oye, la espada fuera cuando haya gente cerca. Casi me dejas sin jarra.", "bruno": "El otro día blandiste eso a un palmo de mí. Yo doy golpes todo el día, pero mirando.",
		"tobias": "Con la espada cortas el aire, y el aire luego cae y hay que barrerlo.", "lia": "Rosa dice que apuntas a la gente con la espada. ¿Me enseñas?",
		"rosa": "Vuelve a sacar la espada delante de mi puesto y te cobro el susto.", "tomas": "Te vi sacar la espada en la plaza. Tuve que levantarme de la silla.",
		"ines": "Guarda eso aquí. A quien hay que asustar ya no se asusta.", "nico": "Tajos al aire. Así empezó mi primo, y ahora habla con los patos.", "emi": "Cuando sacaste la espada me metí en la tienda. No estaba escondido. Estaba en la tienda."},
	"noche": {"marta": "Siempre apareces de noche. Los que solo andan de noche huyen de algo o buscan algo. ¿Tú?", "tobias": "Tú y los búhos. Al menos los búhos no dejan pisadas.",
		"bruno": "Nos parecemos en eso. La noche no hace preguntas.", "tomas": "Tantas noches en vela. Podrías quedarte con mi turno.", "nico": "Los que vienen siempre a oscuras acaban viendo cosas. Yo dejé de contarlas."},
	"rico": {"rosa": "Oigo monedas. No, no, si no digo nada. Las oigo, nada más.", "marta": "Con esa bolsa podrías dormir en cama una semana. O invitar a la ronda.", "tomas": "Suenas como un campanario. Al sur del bosque hay quien tiene buen oído."},
	"cargado": {"bruno": "Vas cargado como una mula. Eso, bajo techo, estaría mejor.", "tobias": "Se te caen astillas a cada paso. Lo digo por decir.", "lia": "¿Vas a hacer una casa? ¿Puede tener un tobogán?"},
	"traje_montero": {"emi": "Ese jubón... Era de mi maestro. No, quédatelo. A él le quedaba peor.", "lia": "¡Pareces un arbusto valiente!", "marta": "Verde te sienta bien. Límpiate las botas igual."},
	"traje_luto": {"ines": "Esa ropa la cosieron para una boda. Se nota en las costuras, están dadas con ganas.", "tobias": "De negro no te vi llegar. Casi te barro.", "rosa": "¿Quién se ha muerto? Es por saber si pongo flores a la venta."},
	"traje_guarda": {"tomas": "¿De dónde has sacado ese uniforme? Yo tuve uno igual. Me cabía la vida entera dentro.", "lia": "¡Alto ahí! Je. Te toca decirlo a ti.", "bruno": "Buenas hombreras. Hierro de antes. Ya nadie martillea así."},
	"favorito": {"marta": "Mucho hablar con %s y a mí ni buenos días.", "bruno": "%s me dice que pasas mucho por allí. Yo también sé hablar. Un poco.", "tobias": "¿Qué te cuenta %s que no te cuente yo? Yo llevo más años.",
		"lia": "Tú eres más amig{o|a} de %s que mío. Ya lo sé. Da igual. No da igual.", "rosa": "Tanto ir a ver a %s. Será que allí no cobran.", "tomas": "%s te tiene todo el día de charla. A mí me vendría bien. Digo, por la guardia."},
}

## Preguntas que hacen cuando ya hay confianza. "cuenta" es lo que otro vecino dice después, según lo que se contestó.
const PREGUNTAS := {
	"marta": {"dice": "Oye, una cosa. Nunca te lo he preguntado.", "pregunta": "¿Te espera alguien en casa?", "opciones": ["Sí, alguien", "No, nadie", "No sé si hay casa"],
		"contesta": ["Entonces no te mueras ahí fuera. No es un consejo. Es una orden.", "Pues ahora sí. Aunque sea para cobrarte el caldo.", "Mientras sepas dónde está el Jarro, algo hay."],
		"cuenta": {"tobias": ["Dice Marta que alguien te espera en casa. Yo que tú andaba más despacio y miraba más el suelo.", "Dice Marta que no te espera nadie. Aquí se barre todos los días. Algo es algo.", "Dice Marta que no sabes si tienes casa. Yo tampoco lo supe hasta que me dieron la escoba."]}},
	"bruno": {"dice": "Déjame que te pregunte algo. Llevo veinte años preguntándomelo a mí.", "pregunta": "Si alguien no vuelve de la mina, ¿se baja a por él?", "opciones": ["Siempre", "Solo si se puede volver", "No, se le espera"],
		"contesta": ["Eso dije yo. Y luego me quedé en la puerta.", "Sensato. Odio lo sensato que suena.", "Esperar también cansa los brazos. No lo sabe nadie."],
		"cuenta": {"tomas": ["Bruno me ha contado lo que le dijiste, que tú bajarías siempre. Lleva dos días sin mirarme a la cara. Yo tampoco bajé.", "Bruno dice que hablas con cabeza. No sé si era un elogio.", "Bruno dice que hay que esperar a la gente. Le ha puesto un farol a la forja. Lo enciende y no dice por qué."]}},
	"lia": {"dice": "¿Te puedo preguntar una cosa de mayores?", "pregunta": "¿A ti te da miedo la oscuridad?", "opciones": ["Mucho", "No", "Me da miedo lo que hay dentro"],
		"contesta": ["¡A mí también! Pues ya somos dos, y dos dan menos miedo.", "Ya. Eso dice Tomás, y duerme con una vela.", "Yo creo que a lo que hay dentro le damos miedo nosotros."],
		"cuenta": {"rosa": ["Lía va diciendo que a ti también te da miedo la oscuridad. La niña ha dormido de un tirón. Toma mi sonrisa, que es gratis.", "Lía dice que no le tienes miedo a nada. Ahora ella tampoco, y se me ha subido al tejado del puesto.", "¿Qué le has dicho a la niña? Anoche dejó pan en el pozo, por si había alguien asustado."]}},
	"rosa": {"dice": "A ver, tú que andas por ahí.", "pregunta": "Te encuentras una bolsa llena sin dueño. ¿Qué haces?", "opciones": ["Buscar al dueño", "Quedármela", "Dejarla donde está"],
		"contesta": ["Ya. Y yo regalo el pan. Pero lo has dicho sin parpadear.", "Por fin alguien que no miente. Aléjate de mi caja.", "Eso no lo entiende nadie. Por eso me gusta."],
		"cuenta": {"marta": ["Rosa dice que eres de fiar. Lo dijo como si le doliera una muela.", "Rosa ha puesto un candado nuevo y se ríe sola. ¿Qué le has contado?", "Rosa lleva todo el día dándole vueltas a lo de tu bolsa. Hacía años que no la veía pensar en algo que no fuera el precio."]}},
	"tomas": {"dice": "Siéntate un momento. Bueno, me siento yo.", "pregunta": "¿Se puede guardar una puerta que nadie quiere cruzar?", "opciones": ["Alguien tiene que hacerlo", "No sirve de nada", "Depende de qué lado"],
		"contesta": ["Eso me digo. Suena mejor cuando lo dice otro.", "Ya. Pero si me voy, dejaría de ser una puerta. Sería un agujero.", "¿De qué lado? Mira. Eso no me lo había preguntado."],
		"cuenta": {"lia": ["Tomás está muy contento. Dice que alguien tiene que hacerlo. No sé qué, pero lo dice todo el rato.", "Tomás está triste. Le he prestado a Piedra.", "Tomás ha dado la vuelta a la silla. Ahora mira para dentro. Dice que es culpa tuya."]}},
	"ines": {"dice": "Hoy he estado pensando una cosa, y no se la puedo preguntar a mi abuelo.", "pregunta": "¿Tú crees que nos oyen?", "opciones": ["Sí", "No", "Espero que no"],
		"contesta": ["Entonces no le digas dónde escondo las tijeras de podar.", "Qué descanso sería. Pero mañana le hablaré igual.", "¿Tan mal hablas de ellos? Me he reído, y aquí no se ríe nadie."],
		"cuenta": {"marta": ["Inés ha bajado hoy. Dos veces. Dice que contigo se puede hablar de los suyos.", "Inés ha bajado hoy a cenar con gente. Con gente viva, quiero decir. Algo le habrás dicho.", "Inés se ha reído. Aquí, en la barra. Tobías dejó de barrer para mirarla."]}},
}

## Lo que dicen al verte pasar, sin que te pares. [de día, de noche]
const AL_PASAR := {
	"marta": ["¡Hay caldo!", "¿Aún despierto?"], "bruno": ["¿Esa hoja aguanta?", "Buena noche para el hierro."], "tobias": ["¡No pises lo barrido!", "Limpia te la dejo."],
	"lia": ["¡Hola, hola!", ""], "rosa": ["¡Pan y castañas!", ""], "tomas": ["Todo tranquilo. Creo.", "¿Quién va?"], "ines": ["Buenos días. Bajito.", "No te quedes mucho."],
	"nico": ["Chsss. Pican.", "Ten cuidado con la orilla."], "emi": ["¿Has oído eso?", "Hay sitio junto al fuego."], "ubalda": ["Bienvenid{o|a} a Juncal.", "Bienvenid{o|a} a Juncal."],
	"cosme": ["Mañana será mejor.", "Mañana será mejor."], "vera": ["¿Juegas?", "Ven."], "fermin": ["Con calma, con calma.", "No mires mucho el agua."]}
## Y si hay novedad, si vas herido o si te acaban de ver sacar la espada a su lado.
const AVISA := ["¿Es verdad lo que cuentan?", "¡Eh! Ven, que me he enterado.", "Oye, ¿tienes un momento?"]
const VE_SANGRE := ["¡Estás herid{o|a}!", "¡Esa sangre!", "¿Puedes andar?"]
const SE_ASUSTA := ["¡Eh, eh!", "¡Guarda eso!", "¡Que soy yo!"]
