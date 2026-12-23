// PROTOTYPE - NOT FOR PRODUCTION
// Entry for the pixelfx bundle (vendor/pixelfx.js). Build: tools/build_pixelfx.sh <path to pixelfx checkout>
// Only these effects are shipped; each is used unmodified from patch-gg/pixelfx (MIT).
export { createFrame, clearFrame, createFx, composite } from "PFX/src/core/index.js";
import * as slash from "PFX/src/fx/melee/sword-slash.js";
import * as hitspark from "PFX/src/fx/impacts/hit-spark.js";
import * as crit from "PFX/src/fx/impacts/crit-hit.js";
import * as blunt from "PFX/src/fx/impacts/blunt-hit.js";
import * as poof from "PFX/src/fx/spawn/poof.js";
import * as feather from "PFX/src/fx/holy/feather-burst.js";
import * as collect from "PFX/src/fx/pickups/collect-burst.js";
import * as torch from "PFX/src/fx/fire/torch.js";
import * as campfire from "PFX/src/fx/fire/campfire.js";
import * as runes from "PFX/src/fx/arcane/rune-circle.js";
import * as spirit from "PFX/src/fx/fire/spirit-flame.js";
import * as magic from "PFX/src/fx/arcane/magic-circle-cast.js";
import * as healring from "PFX/src/fx/holy/heal-aoe.js";
export const FX = { slash, hitspark, crit, blunt, poof, feather, collect, torch, campfire, runes, spirit, magic, healring };
