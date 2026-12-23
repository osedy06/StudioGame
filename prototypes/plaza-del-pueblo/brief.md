# Game Brief: Plaza de Robleda (muestra de aspecto)

## In your words
"y un RPG" · "algo asi no ?" (with a screenshot of Drakantos: a medieval town in detailed pixel art, seen from above)

**Pitch:** Una muestra pequeña del pueblo de un RPG en pixel art: caminas por la plaza al atardecer y hablas con los vecinos.

**Genre:** RPG (muestra de aspecto, sin mecánica principal)

**Controls:** flechas o WASD para caminar, E o Espacio para hablar, clic o toque para ir a un sitio.

**Question:** ¿El pueblo en pixel art visto desde arriba tiene el aspecto y el ambiente que Edu quiere para su RPG?

**Hooks:** el ambiente: plaza empedrada, taberna, faroles encendidos al atardecer.

**Intent:** no goal to reach *(provisional)*

## Look and references
- Look: pixel art detallado, vista desde arriba en 3/4; casas de entramado de madera con tejados de teja roja y azul, plaza empedrada, taberna con cartel colgante, pozo, puestos de mercado, faroles; atardecer con luz cálida en ventanas y faroles. Every figure drawn, no emoji, no plain circles.
- References: Drakantos (captura de Edu): solo el tipo de vista y el ambiente; arte, nombres y mapa propios.
- View: 2D · Camera: top-down 3/4 que sigue al personaje.

## First minute
Apareces en la plaza al atardecer. Caminas, ves la taberna y los faroles, y te acercas a un vecino: aparece "E: hablar" y te cuenta algo del pueblo.

## Challenge
Ninguno: es una muestra de aspecto.

## Core loop
- Caminar por la plaza y hablar con los vecinos

## Goal & fail state
- Sin meta ni fallo: una muestra de aspecto para elegir el estilo del RPG.

## Features
- [x] Plaza con taberna, casas, pozo, puestos, faroles y árboles
- [x] Personaje que camina en 4 direcciones y choca con los edificios
- [x] 3 vecinos con diálogo; cuaderno que guarda lo oído y leído, palabra por palabra
- [x] Luz de atardecer con faroles y ventanas encendidas
- [x] La Reina Sin Vida: sin barra de vida; se vence apagando 4 llamas en el orden que dan las pistas (Sol, Rosa, Luna, Corona); un error las enciende todas y la enfurece
- [x] Combate de acción desde arriba: tajo, esquiva, ataques con aviso, reintento inmediato en la fogata
- [x] Espada que se desgasta, vetas de hierro y cristal, esencia de alma, forja de Bruno (reparar, espada templada, apagallamas)
- [x] Experiencia y crecimiento ocultos (brazos, piernas, aguante, ojos), sin cifras a la vista
- [x] Un lobo que se hace el fuerte (tiembla, sombra pequeña) y un conejo que es una bestia (hierba muerta, brillo rojo)

After play decisions (Edu, 2026-12-23): un jugador; difícil pero justo; cada jefe con mecánica distinta; acertijos como lo principal; explorar y aprender; nada señala las misiones; libertad total para ir al jefe; experiencia y estados ocultos; el aspecto no siempre es lo que parece; vista desde arriba como los clásicos de exploración.

## Avoid
- arte, nombres, personajes, mapa o UI de Drakantos
- pagar para ganar

## Out of scope
- la mecánica principal del RPG: Edu aún la está eligiendo
- combate, inventario, misiones: grow it

## Build order
1. La plaza caminable con vecinos.

## Versión "Mundo cambiante" (2026-12-23)
Decisión de Edu: al morir despiertas en la última posada o fogata donde descansaste, y todo cambia.
- Cada vida genera un mundo nuevo desde su número: orden y sitio de las llamas, pistas, quién sabe qué, dónde está cada vecino, y qué criatura engaña (o ninguna).
- Se conservan experiencia, equipo y cuaderno; las notas de vidas anteriores salen marcadas "(antes de morir)".
- Las pistas se comprueban contra los 24 órdenes posibles: cada mundo tiene una sola solución deducible (barrido de 2000 mundos sin fallos).
- Descanso: posada de El Jarro Torcido (E en la puerta) y fogata de la cripta.
- Archivo: dist/robleda-mundo-cambiante.html. La versión anterior sigue en dist/robleda-la-reina-sin-vida.html.
