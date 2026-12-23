# Robleda en 2.5D (prueba para comparar)

PROTOTYPE - NOT FOR PRODUCTION. Requested by Edu on 2026-12-23: attacks and monsters look flat in the 2D game.

- **Question**: does a 3D plaza with Edu's pixel art and a 3D creature feel better than the 2D game?
- **World**: three heights, stairs, a wall and uneven ruins. `groundAt()` in `game/world.js` is the one height function for hero, creature, warnings and effects.
- **Creature**: mesh from formulas, six limbs with two-bone IK and foothold search (`game/beast.js`). It blocks or jumps away from head-on attacks and answers. It is open after its own attacks, from behind, or when it crashes into stone.
- **Not in the test**: puzzles, dialogue, saving. No link to the current game, which stays as it is.
- **Tuning**: `config.js`. **Build**: `python3 tools/build.py` writes `dist/robleda-en-2-5d.html`.
- **Checks**: `tools/qa/keys.js` (real keys), `tools/qa/players.js` (automatic players).
