# Game Brief: Mi Nombre es Jefe

## In your words
"dame ideas que no existam y que se puede viralizar"

"podemos ir el 1, combinado con el 2 unos son los jefes y lo otros los heroes uno debe ser fuerte para no dejarse derrotar y el hereo quiere derrotar al jefe"

(The ideas picked: 1 "El jefe eres tú: idle RPG al revés, eres el jefe final y miles de héroes vienen solos a matarte; cada uno deja su equipo y una última frase ridícula." 2 "Tu nombre es tu héroe: escribes cualquier nombre y nace un guerrero único, siempre el mismo para ese nombre.")

Then: "a mi me gustan los juegos que sea equitativos nada de p2w"

Earlier: "me gustaria crear algo idle similar a TBH steam , pero similar a mir4 :D" · "no de pesca XD"

**Pitch:** Escribe cualquier nombre y nace un jefe final único que debe aguantar oleadas de héroes; comparte el enlace y tus amigos escriben su nombre para que nazca el héroe que intentará derrotarlo.

**Genre:** idle RPG al revés (idle-incremental + auto-combate)

**Controls:** ratón o toque: escribir un nombre, clic en un héroe para un golpe extra del jefe, botones para mejorar, compartir y retar.

**Question:** ¿da ganas de probar con más nombres y de mandar el enlace a un amigo?

**Hooks:** el nombre decide el personaje (siempre el mismo); jefes contra héroes, cada bando de una persona; las últimas frases ridículas de los héroes.

**Intent:** payoff builds *(provisional)*

## Look and references
- Look: pixel art 2D de fantasía oscura con oro, en una franja ancha y baja (estilo barra de tareas) donde el jefe espera a la derecha en su guarida y los héroes llegan caminando desde la izquierda; números de daño saltan. Debajo, un panel oscuro con marcos dorados y colores de rareza (gris, verde, azul, morado, naranja). Paleta: fondo morado noche, piedra gris azulada, oro para poder y monedas, rojo para daño. Detalle propio: el nombre escrito en letras de fuego sobre la cabeza del jefe. Every figure drawn, no emoji, no plain circles.
- References: TBH: Task Bar Hero (la franja compacta y el combate automático); MIR4 (Poder de combate, rarezas, mejoras). Solo valores y sensación, nada copiado.
- View: 2D · Camera: static.

## First minute
Pantalla de título: "Escribe un nombre". Escribes uno y nace tu jefe con su clase, estadísticas, Poder y una frase. Al momento llega el primer héroe (nombre generado), choca con el jefe y cae: suelta oro y su última frase en un bocadillo. Si haces clic en un héroe, el jefe lo golpea extra. A los ~20 s tienes oro para la primera mejora (Fuerza) y el Poder sube en dorado. Al minuto, el contador muestra "Héroe 10: llega un Campeón".

## Challenge
Los héroes crecen con cada número; el primer Campeón (héroe 10) es una pelea real a los 1-2 minutos. Si el jefe cae, la run termina: guardas el oro de reliquias (bonus permanente) y el récord, y el jefe renace (soft failure). Cada 10 héroes un Campeón más duro.

## Core loop
- Los héroes llegan solos y luchan contra el jefe
- Vencerlos da oro, a veces botín con rareza y una última frase
- El oro compra Fuerza, Vida, Armadura y Guarida (más oro por héroe), con coste creciente
- Si el jefe cae: récord y reliquias que hacen la siguiente vida más fuerte; vuelve a empezar
- Compartir el jefe por enlace: el amigo crea su héroe con su nombre, lo entrena y lo lanza contra tu jefe

## Goal & fail state
- Meta: aguantar 50 héroes, hasta el Gran Campeón *(provisional)*; récord para presumir.
- Fallo: el jefe cae, la run se reinicia con reliquias (soft).

## Features
- [ ] Nombre → jefe determinista (clase, aspecto, stats, frase)
- [ ] Oleadas idle de héroes con nombres generados, Campeón cada 10
- [ ] Últimas frases ridículas de los héroes
- [ ] Mejoras con coste creciente y Poder visible
- [ ] Botín con 5 rarezas que el jefe equipa
- [ ] Caída del jefe → reliquias (prestige) y récord
- [ ] Ganancias con el juego cerrado
- [ ] Retar por enlace: héroe del amigo nacido de su nombre contra tu jefe

## Your systems
- jefes · in the slice
- héroes que quieren derrotar al jefe · in the slice
- nombre que crea el personaje · in the slice
- retar a otra persona · thin stand-in (por enlace, sin servidor) *(guessed)*

## Keep
-

## Avoid
- pagar para ganar (p2w): el nombre cambia aspecto y estilo, nunca el poder inicial; nada se compra con dinero
- pesca
- nombre, arte, personajes y UI de TBH o MIR4

## Out of scope
- modo en línea con jefes y héroes de todo el mundo: needs a server
- clanes, gacha, minería: grow it
- logros: change it after play
- app de escritorio en la barra de tareas: grow it

## Build order
1. El jefe nacido del nombre aguantando oleadas hasta el Gran Campeón o caer, con mejoras y reliquias.
2. Retar por enlace con el héroe del amigo.

---
**Kill condition:** si tras jugar nadie quiere probar otro nombre.

**Who it's for / what they feel:** gente que comparte cosas graciosas con amigos; risa y pique.

**Games you love / don't:** Love TBH: Task Bar Hero, MIR4.
