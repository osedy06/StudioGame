# Sala de prueba vista de lado

PROTOTYPE - NOT FOR PRODUCTION. Prueba corta para decidir la cámara de «Nada es lo que parece»
(se compara con la prueba en 2.5D). No toca el juego actual.

- Jugar: abrir `sala-de-lado.html` con doble clic.
- Rehacer: `python3 tools/build_art.py` (recorta las láminas de Edu, necesita pillow, numpy y scipy) y `python3 tools/build.py`.
- Todos los números de la sensación de juego están en `src/config.js`.
- Comprobar: `node tools/bots.js 24` (jugadores automáticos y recorrido completo) y `node tools/shots.js <carpeta>` (capturas).

## Qué se quería saber
¿Se siente bien moverse y pelear de lado, y obliga la pelea a pensar?

## Resultado de los jugadores automáticos (24 peleas cada uno)
- El que solo se acerca y pulsa golpear: 0 victorias.
- El que mira los avisos y reacciona 0,2 s después: 24 victorias. Conoce cada aviso de antemano, así que una persona lo tendrá más difícil.

## Provisional
El héroe no tiene dibujos de salto ni de carrera: sus piernas, cuerpo y capa se mueven por piezas sacadas de su lámina de ataque.
