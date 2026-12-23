<!-- PROTOTYPE - NOT FOR PRODUCTION -->
# Nada es lo que parece

**Qué es:** un RPG de acción en pixel art visto desde arriba, para un jugador, inspirado en los
Zelda de Super Nintendo (solo inspiración). Cada jefe se vence con una idea distinta, nunca a
espadazos. Nadie te dice adónde ir: se avanza explorando, escuchando y anotando.

**Las reglas de Edu que manda este juego:**
- Acertijos antes que fuerza bruta; cada jefe con una mecánica distinta.
- Sin misiones marcadas. Libertad total: se puede ir a por cualquier jefe desde el principio.
- Experiencia y estados ocultos: nunca se ve una cifra de fuerza o nivel.
- Criaturas que engañan: débiles que se hacen los fuertes y fuertes que parecen débiles.
- El equipo se gasta; los materiales se forjan en la herrería.
- Al morir vuelves a tu último descanso y el mundo cambia.
- Nada de pagar para ganar. Arte original de Edu.

**Contenido:** Robleda (plaza, vecinos, forja, posada), Bosque de las Campanas (rutas que cambian,
campamento, prado, arboleda escondida), Mina del Espejo (oscura, con agujeros, un objeto que abre
atajos y secretos), y tres salas de jefe: Cripta de la Reina, Claro de la Bestia, Sala del Espejo.
Mapa que se dibuja al explorar, plumas con notas, cuaderno, guardado en el navegador.

**Cómo se juega:** abre `dist/nada-es-lo-que-parece.html`. Flechas o WASD, Espacio atacar,
Shift o K esquivar, E hablar/usar, Q cuaderno, M mapa, C crecer, F pluma, L farol, Esc pausa.

**Archivos:** `config.js` guarda todos los valores de ajuste. `game/*.js` es el código.
`tools/build.py` genera `assets.js` y el HTML único. Pruebas automáticas: el juego expone
`window.game` (`step`, `tap`, `hold`, `type`, `go`, `state`); con `?manual=1` el reloj solo
avanza con `game.step`.

Diseño completo: `design/diseno-del-juego.md`. No contiene soluciones de acertijos.
