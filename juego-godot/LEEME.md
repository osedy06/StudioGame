# Nada es lo que parece, en Godot 2.5D

Versión 0.45.0: Robleda, el Bosque de las Campanas, la cripta, la Mina del Espejo, un jardín de setos, unas salas bajo tierra y el Pantano de Juncal, unidos y abiertos para explorar, con partida guardada. Los tres jefes ya están en su sitio: en el claro de las campanas, en la cripta y en la mina. Y al sur del bosque espera alguien más.

## Cómo abrirlo

1. Descarga **Godot 4.8 para Windows, versión estándar** (no la .NET) en https://godotengine.org/download/windows/. No se instala: es un programa suelto.
2. Ábrelo, pulsa **Importar** y elige el archivo `project.godot` de esta carpeta. La primera vez tarda un poco en preparar las imágenes.
3. Pulsa **F5** (o el triángulo de arriba a la derecha) para jugar.

## Controles

| Acción | Teclado y ratón | Mando |
|---|---|---|
| Moverse | WASD o flechas | Palanca izquierda |
| Espada (tres golpes seguidos) | Clic o J | X |
| Golpe cargado (con la espada templada) | Mantener el ataque y soltar | Igual, con X |
| Correr | Mantener Shift | Gatillo derecho |
| Bloquear (gasta aguante; justo a tiempo deja contragolpear) | Mantener clic derecho o L | L1 o gatillo izquierdo |
| Caminar en sigilo | Mantener Ctrl | Pulsar la palanca izquierda y mantener |
| Dash (hay que aprenderlo) | Dos toques seguidos hacia donde quieras ir, o K | B |
| Saltar (mantener para llegar más alto) | Espacio | A |
| Hablar, leer, abrir, descansar | F | Y |
| Talar y picar (con hacha o pico) | F, mantener para seguir | Y, mantener |
| Inventario | I o Tab | Pulsar la palanca derecha |
| Mapa | M | Select |
| Cuaderno | C | Cruceta arriba |
| Clavar una pluma con una nota en el mapa | V | Cruceta abajo |
| Girar la vista (vuelta entera) | Q y E, o arrastrar con la rueda pulsada | Palanca derecha |
| Cámara a su sitio | Z | Cruceta izquierda |
| Pausa | Esc o P | Start |

Todos los botones se cambian en **Pausa > Configuración > Controles**, y el volumen, con barras, en **Sonido**.

En **Configuración > Juego** hay un **modo paseo** (la bestia solo te sigue) para mirar la plaza con calma.

## Dónde está cada cosa

| Quiero cambiar... | Voy a... |
|---|---|
| Vida, velocidad y golpes del héroe | `datos/ajustes_heroe.tres` (se edita en el panel Inspector) |
| Tiempos, daño y carácter de la bestia | `datos/ajustes_bestia.tres` |
| Golpes, precios, desgaste, lo que cabe y lo que tarda en renacer cada material | `datos/ajustes_recursos.tres` |
| Cuánto se endurecen los monstruos por jefe vencido y cuáles se suman | `codigo/criaturas/peligro.gd` |
| Cada cuánto atacan Robleda, cuánto aguanta una casa y qué regala cada vecino | `datos/ajustes_asaltos.tres` |
| Ritmo de las rocas y las tablas en el reto de saltos de la mina | `datos/ajustes_reto.tres` |
| Mover casas, muros, barriles y vecinos | `escenas/zonas/plaza_robleda.tscn` |
| Lo que dice un vecino | Selecciónalo en la plaza y mira el Inspector |
| Caminos y césped del suelo | `arte/suelo/plano_plaza.png` (cada color es un tipo de suelo) |
| Lo que cuenta el inventario de cada cosa | `codigo/recursos/inventario.gd` (iconos en `arte/interfaz/inventario`) |
| Dibujos | `arte/` |
| Menús | `escenas/interfaz/interfaz.tscn` |

- `codigo/nucleo`: reglas generales, cámara, efectos, sonido y guardado.
- `codigo/zonas`: Robleda, el bosque, el pantano y las demás, hechas con guion (alturas, caminos, cosas). **Ojo: ahí se leen los secretos.**
- `codigo/mundo`: terreno, horizonte, cofres, premios de los jefes (`trofeos.gd`), campanas, forja, diálogos.
- `codigo/asaltos`: ataques a Robleda, mini jefes, señales en cada mapa y premios de los vecinos. **Ojo: ahí se lee cómo se los vence.**
- `codigo/favores`: lo que piden los vecinos. `codigo/viajeros`: quién está de paso, los recados del encapuchado y quien gobierna Robleda. **Ojo: ahí se lee cómo acaba cada cosa.** Pruebas: `favores.tscn` y `viajeros.tscn`.
- `codigo/recursos`: árboles y minerales, herramientas, taller de Bruno y almacén.
- `codigo/entorno`: muros que se rompen, escombros, casas, barriles.
- `codigo/personajes` y `codigo/criaturas`: héroe, vecinos y criaturas.
- `pruebas`: jugadores automáticos, comprobaciones y capturas. No van dentro del .exe.
- `herramientas`: cómo se recortaron las láminas y se crearon los sonidos y el modelo. No hace falta para jugar.

## Cómo crecerá

- **Una zona nueva** es una escena con el guion `zona.gd`, como la plaza.
- **Una criatura nueva** hereda de `criatura.gd` y no depende de la plaza: se puede soltar en cualquier zona. El comportamiento ya pensado para las demás está en `design/criaturas-combate.md` (en la raíz del repositorio; cuenta soluciones, no lo leas si quieres sorpresas).
- **Las casas ya tienen estados**: entera, dañada, en ruinas, reconstruida y reforzada, y el juego los recuerda. Los ataques a Robleda (`codigo/asaltos`) las dañan, y se arreglan solas con el tiempo o antes si el héroe ayuda con materiales.
- **Lo que cada vecino piensa del héroe** está en `Asaltos`: `Asaltos.caer_mejor("marta", 1)` vale para cualquier cosa que haga en el juego. Nunca se enseña.
- **Cómo te tratan** está en `Trato`: `Trato.de("marta")` da enfadado, frio, normal o amigo según lo hecho en esta vida, y `Trato.precio()` lo que cobra. Los números, en `datos/ajustes_asaltos.tres`.
- **Una casa más que se pueda atacar** se apunta en `Asaltos.SITIOS`, con quien vive en ella.
- **Un mini jefe nuevo** hereda de `mini_jefe.gd` y se apunta en `Asaltos.MONSTRUOS`.

## Crear el .exe

En Godot: **Proyecto > Exportar > Windows > Exportar proyecto**. La primera vez pedirá descargar las plantillas de exportación. El preset ya está listo.

La versión y la fecha (hora de Bogotá) se ven siempre abajo a la derecha del juego. Salen de `project.godot` y las cambia `herramientas/entregar.sh` en cada entrega.

## Al publicar

Tiendas como Steam piden declarar que el juego usa imágenes hechas con inteligencia artificial. Los créditos están en `CREDITOS.md` y se ven dentro del juego.

## Pruebas (para quien programe)

```
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/comprobaciones.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/recursos.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/pantano.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/susurros.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/posadas.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/monedas.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/recorrido.tscn -- pantano 0 dash ligero
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/asaltos.tscn
godot --headless --fixed-fps 60 --path juego-godot res://pruebas/jugadores.tscn -- aprende 10 1
godot --path juego-godot res://pruebas/captura.tscn -- embestida salida.png
```

Dificultad medida el 23-12-2026 con 20 peleas de cada tipo: quien solo se acerca y pega gana 1; quien lee los avisos gana 17.
