// PROTOTYPE - NOT FOR PRODUCTION
// Question: ¿da ganas de probar con más nombres y de mandar el enlace a un amigo?
// Date: 2026-12-23
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html); the tweak panel, an add-on, writes them back here.
window.CONFIG = {
  seed: 1, // every gameplay random call reads rng(), seeded from this (or ?seed= in the address)
  volume: { value: 0.5, min: 0, max: 1, step: 0.05 },

  // --- Jefe: base stats before the name's roll (the name multiplies each by nameSpread) ---
  bossHp: { value: 120, min: 40, max: 400, step: 5 },          // HP
  bossAtk: { value: 12, min: 4, max: 40, step: 1 },            // damage per hit
  bossDef: { value: 4, min: 0, max: 20, step: 1 },             // flat damage removed from each hit taken
  bossAtkEvery: { value: 1.0, min: 0.4, max: 2, step: 0.05 },  // seconds between boss hits
  bossRegen: { value: 0.03, min: 0, max: 0.1, step: 0.005 },   // fraction of max HP healed per second with nobody in front
  nameSpread: { value: 0.18, min: 0, max: 0.5, step: 0.01 },   // ± how much a name moves each base stat
  minDamage: { value: 0.2, min: 0.05, max: 0.5, step: 0.05 },  // a hit never does less than this fraction of attack

  // --- Click: the boss's extra hit on the front hero ---
  clickPower: { value: 0.35, min: 0, max: 1, step: 0.05 },     // fraction of attack
  clickCooldown: { value: 0.45, min: 0.1, max: 2, step: 0.05 },// seconds

  // --- Héroes que atacan ---
  spawnEvery: { value: 4.5, min: 1, max: 12, step: 0.5 },      // seconds between arrivals
  maxQueue: { value: 4, min: 1, max: 8, step: 1 },             // heroes on screen at once
  walkSpeed: { value: 130, min: 20, max: 200, step: 5 },        // px per second
  heroHp: { value: 30, min: 10, max: 100, step: 1 },           // hero #0 HP
  heroAtk: { value: 6, min: 2, max: 30, step: 1 },             // hero #0 damage per hit
  heroAtkEvery: { value: 1.2, min: 0.4, max: 3, step: 0.05 },  // seconds between hero hits
  heroHpGrowth: { value: 1.12, min: 1.01, max: 1.3, step: 0.01 },  // HP × this per hero number
  heroAtkGrowth: { value: 1.105, min: 1.01, max: 1.3, step: 0.005 },// attack × this per hero number
  championEvery: { value: 10, min: 3, max: 25, step: 1 },      // every Nth hero is a champion
  championHp: { value: 3, min: 1, max: 10, step: 0.5 },        // champion HP multiplier
  championAtk: { value: 1.25, min: 1, max: 4, step: 0.05 },    // champion attack multiplier
  goalHero: { value: 50, min: 10, max: 200, step: 5 },         // the Gran Campeón: beat it to win
  grandHp: { value: 6, min: 1, max: 20, step: 0.5 },           // Gran Campeón HP multiplier
  grandAtk: { value: 1.6, min: 1, max: 5, step: 0.05 },        // Gran Campeón attack multiplier

  // --- Oro y mejoras ---
  goldBase: { value: 5, min: 1, max: 30, step: 1 },            // gold from hero #0
  goldGrowth: { value: 1.11, min: 1.01, max: 1.3, step: 0.005 },// gold × this per hero number
  championGold: { value: 5, min: 1, max: 20, step: 1 },        // champion gold multiplier
  costGrowth: { value: 1.17, min: 1.05, max: 1.5, step: 0.01 },// each level costs this × the last
  costAtk: { value: 10, min: 1, max: 100, step: 1 },           // Fuerza level 1 cost
  costHp: { value: 12, min: 1, max: 100, step: 1 },            // Vida level 1 cost
  costDef: { value: 15, min: 1, max: 100, step: 1 },           // Armadura level 1 cost
  costGold: { value: 25, min: 1, max: 200, step: 1 },          // Guarida level 1 cost
  atkPerLvl: { value: 0.16, min: 0.02, max: 0.5, step: 0.01 }, // attack +this fraction of base per level
  hpPerLvl: { value: 0.22, min: 0.02, max: 0.6, step: 0.01 },  // HP +this fraction of base per level
  defPerLvl: { value: 1.6, min: 0.2, max: 6, step: 0.1 },      // flat defence per level
  goldPerLvl: { value: 0.2, min: 0.05, max: 1, step: 0.05 },   // gold +this fraction per Guarida level

  // --- Botín ---
  lootChance: { value: 0.22, min: 0, max: 1, step: 0.01 },     // chance a fallen hero drops an item
  weightCommon: { value: 60, min: 0, max: 100, step: 1 },     // drop weight: común (gris)
  weightUncommon: { value: 26, min: 0, max: 100, step: 1 },   // poco común (verde)
  weightRare: { value: 10, min: 0, max: 100, step: 0.5 },     // raro (azul)
  weightEpic: { value: 3.5, min: 0, max: 50, step: 0.5 },     // épico (morado)
  weightLegend: { value: 0.5, min: 0, max: 20, step: 0.1 },   // legendario (naranja)
  powerUncommon: { value: 1.6, min: 1, max: 5, step: 0.1 },   // item power multiplier by rarity (común is 1)
  powerRare: { value: 2.6, min: 1, max: 8, step: 0.1 },
  powerEpic: { value: 4.2, min: 1, max: 12, step: 0.1 },
  powerLegend: { value: 7, min: 1, max: 20, step: 0.1 },
  itemGrowth: { value: 0.14, min: 0.02, max: 0.5, step: 0.01 },// item power +this per hero number

  // --- Reliquias (al caer) ---
  relicPerHeroes: { value: 5, min: 1, max: 20, step: 1 },      // one relic per N heroes defeated in the run
  relicBonus: { value: 0.06, min: 0.01, max: 0.3, step: 0.01 },// +this to HP, attack and gold per relic

  // --- Ganancias con el juego cerrado ---
  awayShare: { value: 0.5, min: 0, max: 1, step: 0.05 },       // fraction of the live rate earned while away
  awayCapHours: { value: 8, min: 1, max: 48, step: 1 },

  // --- Reto: el héroe del amigo ---
  trainEvery: { value: 1.2, min: 0.5, max: 8, step: 0.1 },     // seconds between training monsters
  dummyEvery: { value: 5, min: 2, max: 20, step: 1 },          // every Nth training target is a dummy (no attack, ×dummyGold)
  dummyGold: { value: 3, min: 1, max: 10, step: 0.5 },
  reviveTime: { value: 3, min: 1, max: 10, step: 0.5 },        // seconds a knocked-out hero waits
  reviveDrop: { value: 3, min: 0, max: 10, step: 1 },          // training level lost on a knock-out
};
