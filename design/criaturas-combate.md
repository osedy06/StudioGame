# Criaturas y combate: cómo se comporta cada una

Referencia para llevar el combate a Godot (2.5D). Sale de la versión web
(`prototypes/nada-es-lo-que-parece/`, `game/actors.js` y `game/bosses.js`).
Todos los tiempos están en `config.js` y se escalan con `warnMult()` = 1 + percepción × 0.05.
Unidades: el mundo mide 426×240, un tile son 16.

## Reglas comunes

- **Ninguna criatura reacciona a la tecla al instante.** Cada esquiva, bloqueo o ataque va precedido de un gesto visible.
- **Cada una tiene una apertura que se aprende mirando.** No hay barras de vida ni cifras.
- **Golpe repetido = golpe leído.** Dos espadazos seguidos por el mismo lado, con menos de `mashGap` (0,6 s) entre ellos y llegando al cuerpo, cuentan como el mismo golpe. Con `mashRead` (2) la criatura lo "lee" y responde a su manera.
  - Antes de leerlo muestra un destello blanco en el ojo (`drawWary`).
  - Se evita esperando un momento o cambiando de lado.
- **Resultado de un golpe** (`guardOf`):
  - `hit`: entra.
  - `block`: chispa, sonido metálico, pausa corta, empuja un poco al héroe y gasta la espada.
  - `evade`: no entra; la criatura está en el aire o fuera de alcance.
  - La primera vez de cada criatura sale un texto ("Para el golpe con el escudo", "Lo esquiva", "Vuela fuera de tu alcance").
- **Animación por código sobre el arte de Flow** (`body()`):
  - Respiración: escala ±3 %.
  - Gesto: se encoge y se echa atrás.
  - Ataque: se estira hacia delante, con estelas fantasma.
  - Retroceso: se aplasta contra el golpe 0,18 s y se desliza hacia atrás.
  - Saltos: altura `z` con la sombra encogiéndose.
  - Muerte: se inclina, se aplasta y se desvanece en 0,45 s.
  - Polvo al correr y al aterrizar.
  - Sacudida de cámara moderada (0,06 a 0,3 s).

## Criaturas

| Criatura | Comportamiento | Gesto previo | Apertura (cómo se vence) | Si machacas |
|---|---|---|---|---|
| **Babosa** (vida 2) | Salta hacia ti cada `slimeHop` (1,2 s) + azar | Se aplasta 0,22 s antes de saltar | En el suelo. En el aire (z>3) no se le alcanza | Salta hacia atrás (10 de alto) |
| **Murciélago** (vida 1) | Vuela alto alrededor, fuera de alcance | Se queda quieto, sube y aletea rápido `batDiveWarn` (0,45 s) | Tras el picado queda aturdido en el suelo `batDaze` (0,7 s) | Solo se le alcanza en el picado o aturdido |
| **Esqueleto** (vida 3,5) | Escudo siempre de frente; gira despacio (`skeletonTurn` 0,45 s); en grupo, solo ataca uno a la vez y los demás rodean | Se echa atrás con "!" amarillo `skeletonWarn` (0,6 s) | Por la espalda, o mientras jadea tras su tajo `skeletonOpen` (0,8 s) | Tras 2 bloqueos o un golpe leído: empujón con escudo ("!" blanco, `skeletonBashWarn` 0,4 s) |
| **Lobo manso** (vida 6, el peligroso) | Te rodea `wolfStalk` (1,4 s); si te acercas salta atrás (agacharse 0,18 s, enfriamiento 0,9 s); 1 de cada 3 rugidos es un amago (salta de lado sin atacar) | Ruge y se agacha 0,65 s | Al frenar tras la carga `wolfSkid` (1,4 s). En carga y agachado no se le alcanza | Golpearlo mientras gruñe lo hace cargar al momento: 2 corazones |
| **Lobo fanfarrón** (vida 2) | Mucho ruido, sombra pequeña, cargas flojas | Ruge `wolfRoar` (1,1 s) | Siempre | Huye al quedarse sin vida |
| **Tocón** (vida 5) | Se hace el muerto; despierta a 30 | Ojos que parpadean | Mientras persigue, o mareado tras girar (0,8 s) | Dos golpes en 1,5 s o uno leído: se cierra `stumpHunker` (1,1 s, bloquea), tiembla `stumpSpinWarn` (0,5 s) y gira 0,5 s (radio 24) |
| **Bestia pálida** (el conejo que miente, vida 10) | Marca un círculo rojo bajo ti | Se agacha (40 % del aviso) y salta (`beastSlamWarn` 0,85 s) | Atascada tras aterrizar `beastStuck` (0,8 s). En el aire no se le alcanza | Adelanta el siguiente salto |

## Jefes (solo movimiento: acertijos y dificultad sin cambios)

- **Reina**: usa las seis poses.
  - Flotar, con respiración.
  - Lanzar: se eleva.
  - Grito: tiembla y late.
  - Estocada:
    - Antes, se echa atrás 5 y tiembla.
    - Al golpear, se lanza 9 con tres estelas, un tajo y una sacudida.
  - Arrodillarse y desvanecerse al final.
  - Al desaparecer se estira como humo.
- **El Que Escucha**:
  - Mientras escucha, respira y mueve la cabeza.
  - Antes de cargar se agacha y tiembla.
  - En la carga se estira, deja estelas y levanta polvo.
  - Contra la campana: onda, impacto y polvo.
- **Caballero del Espejo**:
  - Respira mientras te copia.
  - Antes de la estocada se echa atrás y tiembla.
  - En la estocada se estira con estelas.
  - Al morir se derrumba.

## Medido con el jugador automático (`tools/qa/human.js`, `tools/qa/qa5.js`)

- El estilo `learned` espera la apertura, a veces pega con impaciencia y falla el 30 % de las esquivas. Gana:
  - Babosa, esqueleto, fanfarrón, tocón, bestia pálida y murciélago, perdiendo 0 a 2 corazones.
  - Los tres jefes.
- Contra el lobo manso gana cuando lo alcanza; en una prueba se quedó atascado tras un árbol.
- El estilo `masher` (machaca y nunca esquiva):
  - Muere contra el lobo manso, el tocón y la bestia pálida.
  - Acaba con 1 corazón contra el esqueleto.
  - A veces muere contra el murciélago.
  - Contra la babosa (enemigo de inicio) aún gana.
