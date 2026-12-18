# StudioGame

Un sitio para crear juegos con Claude Code. Describes un juego, Claude te hace
unas preguntas, escribe una ficha de una página y construye un juego jugable en
el navegador. Luego lo cambias, lo amplías y lo terminas pidiéndolo.

Está basado en una versión reducida de
[Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios)
(licencia MIT, ver [`LICENSE-CCGS`](LICENSE-CCGS)). El README original está en
[`docs/CCGS-README.md`](docs/CCGS-README.md).

## Qué incluye

- El comando **`/prototype`**: preguntas, ficha (`design/game-brief.md`) y juego
  en `prototypes/<nombre>/` que se abre con doble clic.
- Cinco agentes: `game-designer` (diseño), `gameplay-programmer` (programación),
  `qa-tester` (pruebas), `prototyper` (prototipos rápidos) y
  `creative-director` (revisión creativa).
- Los scripts, plantillas, fichas de géneros y comprobaciones que usa
  `/prototype`.

No incluye el "modo estudio" completo (49 agentes, sprints, épicas, etc.). Se
puede añadir más adelante si el proyecto crece.

## Cómo empezar

1. Instala [Claude Code](https://code.claude.com/docs/en/setup), Git y Python 3.
   Para que compruebe el juego solo, ten Chrome, Edge o Chromium instalado.
   Node.js es opcional (sirve para "hacer crecer" el juego después).
2. Clona este repo y abre Claude Code **dentro de la carpeta**:
   ```bash
   git clone https://github.com/osedy06/StudioGame
   cd StudioGame
   claude
   ```
3. Pide un juego:
   ```
   /prototype un juego de pesca donde los peces raros solo pican al atardecer
   ```
4. Responde a las preguntas (puedes decir "elige tú"), revisa la ficha y di
   "constrúyelo". Abre el `index.html` que aparece en `prototypes/<nombre>/`.
5. Para cambiarlo, pídelo: "haz que sea más difícil", "añade un marcador",
   "ponle un panel para ajustar valores"...
