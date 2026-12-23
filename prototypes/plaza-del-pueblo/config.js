// PROTOTYPE - NOT FOR PRODUCTION
// Question: ¿El pueblo en pixel art visto desde arriba tiene el aspecto y el ambiente que Edu quiere para su RPG?
// Date: 2026-12-23
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html).
window.CONFIG = {
  seed: 1,
  volume: { value: 0.4, min: 0, max: 1, step: 0.05 },
  walkSpeed: { value: 62, min: 20, max: 160, step: 2 },      // px per second
  talkRange: { value: 22, min: 8, max: 60, step: 1 },        // px from a neighbour to talk
  typeSpeed: { value: 45, min: 5, max: 200, step: 5 },       // letters per second in a dialogue
  dusk: { value: 0.5, min: 0, max: 0.85, step: 0.01 },      // how dark the evening is (0 = day)
  lampRadius: { value: 46, min: 10, max: 120, step: 2 },     // px of warm light around a lamp
  npcWander: { value: 10, min: 0, max: 40, step: 1 },        // px a neighbour strolls from home
  catSpeed: { value: 26, min: 0, max: 80, step: 2 },         // px per second
};
