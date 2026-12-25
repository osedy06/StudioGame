# Laberintos y acertijos

> **Aviso: cuenta todas las soluciones.** Edu quiere resolverlos él: no lo abras si quieres jugarlos.

✅ Pedido por Edu (23-12-2026): laberintos y acertijos que hagan pensar en cómo se desbloquea cada cosa, sin pistas.
💡 Lectura de Claude: el juego no explica ni marca nada, pero todo se puede deducir mirando, oyendo y probando.

Reglas comunes: ninguno deja encerrado al jugador, fallar no quita corazones, cambian en cada vida mientras no se resuelven y, una vez resueltos, así se quedan. Los números están en `juego-godot/datos/ajustes_acertijos.tres`; el código, en `codigo/acertijos/`; `enigmas.gd` los inventa y comprueba.

## Jardín de los Setos (al sur del bosque, sendero desde (40, 78))

- **La estatua** abre la verja tras tres respuestas buenas seguidas. Si se falla, se calla hasta que el jugador se aleja más de 9 metros, y entonces pregunta otras cosas.
- **El laberinto** (8x6 celdas) tiene setos con flores rojas y setos con setas moradas. Pisar una losa hunde los de un color y saca los del otro. Hacen falta al menos 3 pisadas. Hundidos, se ve dónde están por lo que asoma.
- **El seto que no se mueve con el viento** (lado oeste) es mentira: detrás hay un cofre.
- Al fondo: cofre, palanca y un pasillo que vuelve a la entrada. El laberinto no se dibuja en el mapa.

## Las Salas Calladas (ataúd abierto en la tribuna de la cripta)

Cuatro salas en cualquier orden; cada una enciende un cuenco del patio, y con los cuatro se levanta la verja.

- **Suelo que cede** (✅ cambiado a petición de Edu, 24-12-2026): la maqueta enseña las losas buenas orientada igual que el suelo de verdad. El camino tiene de 17 a 22 losas y hay que memorizarlo: al pisar la primera buena la cámara sube, mira desde arriba y no se puede girar. 💡 Mientras se cruza, la maqueta se tapa y las losas pisadas quedan encendidas; si se cae, se apagan.
- **Luz** (✅ Edu lo encontró el más fácil, 25-12-2026; 💡 rehecho): nueve espejos en cadenas de tres; al girar uno gira también el siguiente, hacia donde se estrecha la acanaladura de cobre. El rayo tiene que pasar por los cuatro cristales a la vez, con 5 giros como poco. Un espejo no refleja. Se resuelve pensando primero cómo deben quedar los espejos y luego cuáles tocar, empezando por la cabeza de cada cadena. Un jugador que solo sigue el rayo necesitaba 5 giros de mediana; ahora, 335.
- **Piedras** (💡 endurecido el 25-12-2026): tres piedras a tres huecos, solo empujando. De 24 a 29 empujones como poco (antes de 13 a 18). La palanca las devuelve.
- **Voces** (✅ rondas y colores pedidos por Edu, 24-12-2026): tres rondas de 4, 5 y 6 notas, cada una con un canto nuevo (💡); fallar repite solo esa ronda (💡). La bola se pone verde al acertar y roja al fallar. Hay que devolver el canto de la luz golpeando cristales. El tamaño no dice la nota; la altura a la que salta la luz, sí (sirve sin sonido).
- **El cruce que se repite**: cinco veces. El aire entra por una boca y sale por otra: hay que ir contra él. Equivocarse vuelve al principio; los cuencos cuentan los aciertos.

## Pruebas

- `pruebas/enigmas.tscn -- [vidas] [desde]`: todos tienen solución (240 vidas comprobadas).
- `pruebas/acertijos.tscn -- <vida> [jardin|salas]`: los juega enteros andando, equivocándose aposta. Pasadas las vidas 0 a 9 del jardín y 0 a 13 de las salas.
- Sin comprobar: si a una persona le resultan difíciles pero justos.
