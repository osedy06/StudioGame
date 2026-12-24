# Jefes en 3D

- Modelo: `herramientas/jefes/<jefe>.py` (fórmulas medidas sobre la lámina; piezas comunes en `modelado.py`).
  Necesita numpy, scipy y opencv, y la lámina original, que no está en el repositorio.
- Pasarlo a Godot: `xvfb-run -a godot --path juego-godot -s res://codigo/jefes/hornear_jefe.gd -- <jefe>` (con pantalla no hace falta `xvfb-run`).
- Usarlo: `escenas/criaturas/cuerpo_<jefe>.tscn`. Solo es el cuerpo: `reproducir("zarpazo")` devuelve cuánto dura y `seguir(delta)` se llama en cada cuadro.
  `velocidad` evita que los pies patinen, `donde("mano_d")` da el sitio de un hueso y `oye` (radianes) hacia dónde atiende.
  En `cuerpo_escucha.gd`, `PEGA` dice el segundo en que cada ataque da, e `izquierda` cambia de mano el zarpazo.
- Revisarlo: `pruebas/posturas_jefe.tscn` (posturas), `pruebas/clip_jefe.tscn` (tomas en la plaza) y `pruebas/comprobar_jefe.gd` (huesos, sin pantalla).
- La Reina (`reina.gd`, números en `datos/ajustes_reina.tres`): se pone con `criatura(Reina, 0, -19)` y ella misma crea sus cuatro pebeteros (`pebetero.gd`) alrededor. Al vencerla emite `derrotada`, habla y se deshace en humo.
  El haz violeta de su sala la camufla: hay que quitarlo de donde pelea. Pruebas: `pruebas/pelea_reina.tscn` (los modos se explican en su primera línea). Aviso: ese archivo y `reina.gd` cuentan cómo se la vence.
- El Caballero del Espejo: `caballero.gd`, números en `datos/ajustes_caballero.tres`; se pone con `criatura(Caballero, 78, -4)` y él mismo crea el suelo flojo (`grieta.gd`, sitios en `Mundo.actual.grietas_espejo`) y la línea del espejo. Pruebas: `pruebas/pelea_caballero.tscn`. Aviso: esos archivos cuentan cómo se lo vence. El cuerpo es `cuerpo_caballero.gd`, con el modelo en `herramientas/jefes/caballero.py`. Está hecho de piezas sueltas de caras planas; cada una lleva su número en COLOR.g y al caer se separan (la espada, la 255, se queda clavada). Las grietas alumbran donde el azul del color está al máximo (`caballero_piel.gdshader`); `LUZ` en la postura dice cuánto. El haz azul de su sala lo destiñe: conviene quitarlo o atenuarlo.
- El Ladrón (`cuerpo_ladron.gd`): solo modelo y movimientos, aún sin pelea ni sitio en el juego. Tiene un segundo par de brazos (`MANO2_D`…) y cuatro armas que asoman con `ARMAS.x`; fuera de los ataques van escondidas. Él y el Caballero se modelan por piezas con `herramientas/jefes/placas.py`.
