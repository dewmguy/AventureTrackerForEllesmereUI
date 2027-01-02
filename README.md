# Adventure Tracker for Ellesmere UI

Adventure Tracker is an EllesmereUI companion addon for World of Warcraft:
Forever. It answers two questions in one small window:

- What important preparation am I missing before I head out?
- What useful progress can I make in the zone I am already in?

## Exploring Azeroth

Open **Legacy Progress → Explore Azeroth** to see the places this character
still needs for the Explorer Legacy point. The current zone appears first.
Expand **Kalimdor** or **Eastern Kingdoms** to browse other unfinished zones,
including places you have never visited.

Click an area to pin a discovery spot, open its map and keep the link in chat.
The existing map pin setting also supports chat links alone. Travel on foot
to the marked area if you fly over it without getting credit. Undercity is
underground. Enter the city beneath the Ruins of Lordaeron.

Finish both continents on one character to earn the point. You can hide this
list in **Adventure Tracker → Legacy → Explore Azeroth**.

## First preview

Version 0.9.2 includes:

- a draggable, lockable and collapsible window that keeps its enabled title,
  status and readiness-buff rows visible while collapsed and can be repositioned
  from its background, content, section headers, status icons or recommendation
  rows, plus an EllesmereUI Unlock Mode mover for precise anchoring and width;
- a left-, center- or right-aligned context and status line showing zone,
  character level, and the dominant Forever talent tree and class as a compact
  `27 Prot Paladin`-style segment, plus live `Solo`, `Party` or `Raid` group
  context and a specifically selected role such as Tank or Healer;
- custom, player-class or EllesmereUI-accent coloring for the title and collapse
  glyph, which aligns with the zone/class context line when the title bar is
  hidden without reserving an empty title row;
- Quest Tracker-style per-character collapse controls on every visible section,
  with important breathing alerts carried onto collapsed section headers and
  the overall collapse control, plus a soft synchronized background tint on
  alerted section headers and recommendation entries; child entries inside
  expandable skill and recipe lists are inset as a visually distinct sub-list;
- a pane that grows with its contents up to the screen edge and adapts when
  an attached window changes size. Choose upward or downward growth for a
  free-standing pane. Use **Pane Height Limit** to cap its total height by
  screen percentage or UI pixels. Status and buff rows stay pinned unless
  there's too little room for a recommendation, when the whole list scrolls.
- one combined Tracker settings page with customizable pane padding, independent
  pane/section/entry backgrounds, font face, outline and text sizes, plus compact
  Class, Accent and Custom color swatches for every configurable appearance color
  and a main-pane strata picker for controlling its position relative to other UI windows;
- a Quest Tracker-style minimize glyph and a Damage Meter-style lock control;
- a compact readiness icon strip with green, amber, red, gray, violet and blue
  states, customizable sizing, wrapping, spacing, border style, per-state border
  colors and independently positioned stack text;
- live Camp Benefits, Well-Rested, food, class-buff and weapon-enhancement
  checks, with expiring-soon states kept in the icon strip instead of duplicated
  as entries under Missing Buffs;
- a level- and faction-aware Cozy Sleeping Bag route that advances with the
  six-quest chain and prints native map links for the next unresolved stop;
- combat-safe state retention so restricted aura reads do not become false
  missing-buff warnings;
- a role-aware Well Fed recommendation that prefers suitable food already in
  the bags, can eat that exact item through a secure out-of-combat hardware
  click, then falls back to a supported learned Cooking recipe;
- Camp Benefits equivalence for Incense Candle/Intellect and First Aid
  Kit/Fortitude;
- an explicit per-character activity role because Forever does not reliably
  expose a solo specialization role; this drives recommendations without
  replacing the live group-context label and appears beside it when specific;
- a separate World Buffs submenu and tracker section for active timers and
  acquisition hints, with the faction Rend buff retained while missing and
  other missing buffs opt-in;
- unspent Legacy point reminders, profession checkpoints and live point-bearing
  Legacy Challenge recommendations ranked for the current zone, instance,
  level, class, professions and existing progress;
- Legacy Progress reminders for the Replica Ironforge Air Rifle at rank 15
  and Spectral Bear Cub at rank 25. These use total Legacy rank and require
  an account completion check. Click a reward to pin Innkeeper Wiley.
- an unspent talent reminder that can replace Blizzard's callout to the hidden
  Player Spells microbutton and breathes yellow until every point is spent;
- a bundled, attributed Forever class-training catalog that lists every
  currently available skill, its price and the total cost to learn them all
  without requiring a trainer visit, with a clickable summary, indented skill
  rows and native spell tooltips; live trainer visits quietly refine matching
  prices without becoming setup objectives;
- a one-time yellow breathing alert when a collapsed class-training list gains
  newly available skills, cleared as soon as the list is opened;
- configurable red breathing alerts for missing long-lived role preparation,
  including party coverage for appropriate class buffs;
- class-buff icons that follow the currently active spell, remember the last
  active choice per character and role, and fall back to a suitable known spell;
- real spell tooltips and secure out-of-combat self-casting when a class-buff
  readiness icon is clicked;
- an instance run timer that begins on entry and records per-character,
  per-difficulty personal bests when the final boss or dungeon-completion event
  is detected;
- live boss encounter timers with their own per-character personal bests, kept
  visible during boss combat even when the general Hide in Combat option is on;
- compact, collapsible instance-quest suggestions from an optional QuestieDB
  runtime provider, limited to eligible quests that are incomplete and absent
  from the quest log, with only a quest giver, direct quest object, or starting
  item and its dropping mobs shown;
- a Quest Progress section tracking zones the character has actually entered
  outside flight-path travel, with combined player-level XP and coin rewards
  and conservative QuestieDB filtering using the quest's
  actual minimum level plus class, race and profession eligibility. Follow-up
  quests appear once their recorded prerequisites are satisfied. Known
  cross-flavor and beta-only records are suppressed using upstream availability
  research, and holiday/event-only quests remain hidden unless WoW's live
  calendar reports their specific event as active;
- quest tooltips with pickup and turn-in locations, approximate distance
  on the same map, objectives, bag counts, XP, coin, reputation and item
  rewards where known. Hold Shift for longer objectives, linked quests,
  reward choices and ingredients for remaining profession crafts. Hover
  a group for its difficulty spread and combined rewards.
- the current zone first in Quest Progress, followed by visited zones grouped
  by continent. **lvl 18–30** shows the zone's recommended range. In cities
  and other unrated areas, **Quest lvl 12–30** covers the listed quests.
  Under **Quests → Progress → Sorting**, **Show Level Ranges** and
  **Highest Levels First** apply to both zones and dungeons. Turning off
  the latter restores your chosen zone order and lists dungeons alphabetically.
- **Dungeon quests** and **Raid quests** expand independently
  by instance. Both show the current step of each recorded chain, including
  quests in your log and steps above your level. A prerequisite stays with
  the run it unlocks, even when you pick it up outside the instance.
  Dungeon levels cover the full run, including all wings. The highest
  recommended level sorts first, then the starting level, then the name.
  Hover over **Raid quests** to check entry requirements, even after
  you've finished your last quest for a raid. Expand **Onyxia's Lair** to
  follow your faction's Drakefire Amulet chain. The tracker checks your
  bags and equipped gear and warns you if the amulet is in the bank.
  The Barrow Deeps tooltip distinguishes the shared key for the final three
  bosses from entry to the raid.
- Separate top-level categories collect
  applicable profession, class and PvP quests plus quests for the currently
  active holiday or event. Profession quests show their skill requirements
  and stay together even when the giver is in the current zone or a dungeon.
  Active holiday quests retain their event category. Preparatory quests can
  also appear in their normal zone or class list and in multiple instance
  plans when they lead to multiple runs.
- a separate `Library Collection (donated/total)` section for the obtainable
  Forever collection,
  showing current-zone books first, collected books with their faction turn-in,
  and every other missing book nested by zone; each recorded coordinate places
  a native map pin, while an optional cached five-second proximity check gives
  nearby books the same yellow breathing alert as nearby low-level quests;
  their donation quest records are excluded from Quest Progress so the two
  systems never duplicate one another;
- Quest Progress sorting for quests, zones and continents plus filters for
  displayed difficulty, historical scope, NPC/object/item starters and a
  post-sort per-zone limit; these operate on cached eligible candidates and
  never override hard availability or prerequisite rules;
- left-click quest-starter locations, including QuestieDB-confirmed interior
  dungeon locations when an exact pin is unavailable; a persistent right-click
  review workflow provides confirmed per-character hiding, categorized issue
  reports, copyable batch exports and a preselected Wowhead quest URL; generic
  quest rows use a parchment icon instead of the red missing-texture question
  mark;
- event-invalidated provider and composed zone-result caches that keep
  QuestieDB lookups out of timer, aura, group and unrelated presentation
  refreshes;
- a shared 0.35 ms frame-work budget for cold provider builds, Questie area
  indexing, inventory signatures, trainer and profession capture, and tracker
  rendering; long passes yield between records and continue on later frames;
- provider computation separated from presentation: the pane always renders
  cached results, structural changes use a time-sliced layout pass, and stable
  rows, headings and readiness icons update in place without rebuilding the pane;
- an explicit profession loading or failure row while detailed recommendations
  are being prepared, with optional persistent provider diagnostics available
  from the Professions settings or `/at providers`;
- red, breathing future quest-material warnings when a newly vendored item is
  still needed by a meaningful unaccepted quest in a visited zone, with direct
  merchant buyback while available and an explicit per-item dismiss button;
- Encounter Journal upgrade suggestions filtered for the current class and
  specialization and then limited to drops whose item level beats the relevant
  equipped slot;
- a compact in-tracker flight-master timer with destination, configurable time
  fields and progress, plus its own learned route history independent of the
  native and Custom Tweaks flight timers;
- lightweight one-second instance, boss and flight display updates that change
  only their existing visible row text/progress instead of rebuilding the pane;
- a build-stamped Blizzard client-data recipe-item index, generated before
  packaging, that preserves live QuestieDB vendor/drop/source recommendations
  without scanning QuestieDB's entire item database after login or reload;
- request-scoped item- and spell-data callbacks so cache activity from other
  addons cannot invalidate Adventure Tracker providers;
- failed asynchronous data loads use a five-minute retry backoff without a
  provider rebuild, while bag-food discovery filters non-food items before any
  metadata lookup and worldwide crafted-upgrade scoring remains cache-only;
- ordinary bag changes are reduced to a compact food-and-current-route
  signature; unrelated loot and item deletion cause no tracker work, while a
  relevant change reuses cached quest, trainer, gathering, upgrade and recipe
  source results and recalculates only the affected food readiness or active route;
- profession windows consult the durable per-character learned-recipe cache
  before reading schematics, and trainer windows compare a cheap service
  signature before collecting tooltips; unchanged records survive reloads and
  relogs and are not rescanned merely because a window opened or updated;
- settings use explicit data scopes: locking and position changes update only
  interaction state, appearance and collapse changes render cached rows, and
  feature settings invalidate only their owning provider instead of every
  quest, profession, instance and readiness calculation;
- aura deltas are matched to the readiness and world-buff spell sets before a
  provider is dirtied; temporary eating, drinking and other unrelated effects
  do not rebuild the tracker, while player-flag changes update only the compact
  status text;
- non-combat drinks and ordinary food are negatively cached after their first
  tooltip evaluation and omitted from the readiness inventory signature, so a
  consumed drink does not cause repeated bag and recipe work; the signature is
  maintained per bag so only changed containers are rescanned;
- independent flight bar texture, fill, background, border, font, outline,
  text-size, text-color and icon controls;
- contextual In Flight, In Combat, Resting, Mounted, instance, life and
  presence statuses beside the zone/class context;
- a live session duration in the main status row without a leading zero-hour
  field, with verbose current-session and character `/played` details on hover;
- carried gold with denomination icons and a hover summary of session changes,
  the available lifetime statistic, known other-character balances and the
  Warband bank through EllesmereUI's shared ledger;
- profession Legacy checkpoints kept in the Legacy Progress section;
- one section per profession, with current skill, the next trainable rank and a
  verified trainer or acquisition destination;
- **Upcoming Lessons** in Professions previews the next trainer recipes and
  how many skill points remain. Expand a group to see everything taught at
  that skill. First Aid also points to the [manual vendors and Triage doctors](https://www.wowhead.com/forever/guide/professions/first-aid/overview)
  for your faction.
- a [Blacksmithing quest checklist](docs/BLACKSMITHING_QUESTS.md) that
  reserves finished items, separates current and future material needs,
  lists missing plans and their requirements, and shows remaining ore for
  active and planned quests under Mining;
- collapsible per-profession lists of currently available unlearned trainer
  recipes, their individual prices and the total cost to learn them all from a
  permanent Forever catalog, without requiring a trainer scan;
- an inventory-aware profession route that prefers orange/guaranteed crafts,
  combines consecutive batches when the same recipe stays useful across
  trainer unlocks, marks uncertain quantities with ~ and turns missing materials into a concrete local mob,
  object, vendor or paired-Mining action;
- Working Overtime estimates based on the character's applied Legacy points.
  Each [rank](https://www.wowhead.com/forever/spell=1225451/working-overtime)
  increases the base skill-up chance by 4%, capped at 100%. A 50% chance
  becomes 60% at 5/5. This follows [SkillUp Forever's analysis of 408 crafts](https://www.curseforge.com/wow/addons/skillup-forever/files/10107557)
  at full rank and extrapolates the multiplier for ranks 1–4. Batch sizes
  and gathering goals account for the changing odds at each skill point.
- Enchanting routes that compare direct enchants with item crafts. They use
  the character's learned spells, available trainer lessons and reagent costs.
  The materials list shows a missing runed rod once for the entire batch.
  [ProfessionBuddy](THIRD_PARTY_NOTICES.md#professionbuddy) supplies Forever
  skill thresholds and fallback ingredients for 170 direct enchants.
- shortcuts for learned skill-up recipes, recommended gear and Well Fed
  food in the professions list. Click the icon or right-click the row to
  open the recipe outside combat. Click the text to toggle materials.
- a narrow useful-bulk exception for reusable components such as grinding
  stones when the character already carries enough material for a worthwhile
  batch, instead of blindly discarding every yellow or green option;
- optional missing-material cost scoring that automatically prefers
  TradeSkillMaster when its price API is available and falls back to
  Auctionator, without making either addon mandatory;
- an attributed, build-stamped catalogue of 2,090 Forever recipes with
  QuestieDB vendor, reasonable-level mob-drop, object-loot and currently
  eligible quest-reward overlays; vendor sources are filtered to the current
  character's faction while neutral vendors remain available to both;
- source-specific recipe lists for ordinary coin vendors, Merchant's Favor,
  currently attainable quest rewards, world objects and enemy drops, with
  detailed sources shown only when requested; vendor recipe rows show the
  vendor and location without repeating the recipe name, while the Favor
  summary shows the character's current balance and best-fit recipe whenever
  that character has Favor to spend;
- cross-profession gathering goals that mirror the selected skill-up route,
  subtract relevant bag inventory and turn known intermediate crafts such as
  bars or grinding stones into exact Mining, Herbalism, Skinning or Fishing
  material targets;
- one recommended craftable upgrade per equipment slot across all learned
  recipes, ranked by item level and rarity. Rings and trinkets are each
  compared with the weaker of the two equipped items.
- coordinate-free gathering and Fishing summaries without repeating the zone
  name in each row;
- one current-zone Fishing opportunity row recommending a named lake, river,
  shoreline or city fishing area when a reliable suggestion is known, together
  with a concise recommended skill and possible catches in the tooltip.
  **Gather for Cooking** suggests waters for the fish you still need.
  Expand the row and click a fish with coordinates to pin the fishing area.
- account-wide fishing and skinning history stored locally by zone. Fishing
  shows the percentage of successful casts that yielded each item. Two
  Stranglekelp on one cast count once. Expand a bottle or chest to see
  what was inside. Its contents have no effect on fishing percentages.
  For an older unassigned scroll, click **Container loot** to choose its source.
  Right-click a miscounted catch to correct it, or clear all history in settings.
- an `Adventure Tracker` sidebar section in EllesmereUI with Tracker,
  Readiness, World Buffs, Travel & Status, Instances, Quests, Legacy and Professions
  submenu groups.

Legacy, quest and recipe recommendations remain hidden when their live
providers cannot verify an action. The researched source, UX and implementation
decisions are recorded in
[`docs/RESEARCH_AND_IMPLEMENTATION_PLAN.md`](docs/RESEARCH_AND_IMPLEMENTATION_PLAN.md).
The rules for reusing public datasets without hiding their provenance are in
[`docs/DATA_SOURCES_AND_LICENSES.md`](docs/DATA_SOURCES_AND_LICENSES.md).

## Install

Place the `EllesmereUIAdventureTracker` folder in:

```text
World of Warcraft/_forever_/Interface/AddOns/
```

EllesmereUI is required. Restart WoW or reload the UI, then open the normal
EllesmereUI settings panel. The sidebar section is named `Adventure Tracker`.

## Commands

```text
/at                 Toggle the tracker
/at show            Show the tracker
/at hide            Hide the tracker
/at lock            Lock its position
/at unlock          Unlock its position
/at reset           Reset position, width and scale
/at options         Open its EllesmereUI settings
/at questreports    Open the copyable quest-issue batch
```

Long forms `/advtracker` and `/adventuretracker` are also available.

## Project layout

- `Core.lua` — saved settings, provider registry and slash commands
- `QuestReview.lua` — quest hiding, issue reports, Wowhead links and exports
- `Reminders.lua` — talent and class-training reminders plus scoped
  Blizzard-callout suppression
- `Readiness.lua` — preparation and buff-family interpretation
- `WorldBuffs.lua` — world-buff presence, timers and acquisition sources
- `Legacy.lua` — Legacy points and current-zone provider
- `Exploration.lua` and `Data/Exploration.lua` — Explorer progress and discovery pins
- `Prices.lua` — optional TradeSkillMaster and Auctionator market adapters
- `Professions.lua` — rank goals, learned-recipe plans, gear and local resources
- `QuestEvents.lua` — live-calendar gating for holiday and recurring-event quests
- `Instances.lua` — run and boss timers, QuestieDB quest suggestions and
  Encounter Journal upgrade drops
- `DungeonPlans.lua` and `DungeonEvidence.lua` — dungeon and raid prerequisites,
  log state and classification of pickups, objectives and turn-ins.
- `QuestTooltips.lua` and `QuestMaterials.lua` — on-demand quest details,
  turn-in counts and materials for unfinished crafts.
- `Quests.lua` — visited-zone quest progress, aggregate rewards and future
  quest-material merchant warnings without route guidance
- `LibraryBooks.lua` — library collection state, grouped locations, native
  map pins and lightweight current-zone proximity alerts
- `Flight.lua` — independent in-tracker flight timing, route learning and
  progress-bar data
- `Status.lua` — contextual activity states, session duration and `/played`
- `Media/Currency/` — bundled denomination icons independent of client artwork
- `tools/Generate-CurrencyIcons.ps1` — deterministic source generator for those
  transparent power-of-two PNG assets
- `Data/GatheringCatalog.lua` — generated per-zone node types and known-position counts
- `Data/LibraryBooks.lua` — attributed Forever library-book collection and
  location snapshot
- `Data/CookingFoods.lua` — Cooking recipe/output discovery seeds
- `Data/ClassTraining/` — attributed static Forever class-trainer catalog
- `Data/RecipeCatalog.lua` — attributed build-stamped recipe and reagent facts
- `Data/ProfessionTraining.lua` — attributed permanent learn-at, source and
  trainer-price facts for every Forever profession
- `RecipeCatalog.lua` — learned-state, source, synergy and upgrade evaluation
- `ProfessionRoutes.lua` — level-, inventory-, price- and zone-aware profession
  progression routes
- `Tracker.lua` — floating tracker window
- `Options.lua` — supported EllesmereUI plugin settings integration
- `docs/API_RESTRICTIONS.md` — protected-action and combat-data rules
- `docs/PERFORMANCE.md` — QuestieDB integration performance design and test plan

The addon uses EllesmereUI's public plugin and skinning APIs. It does not edit
or hook EllesmereUI vendor files.

Third-party data sources and retained notices are recorded in
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).

Protected actions, combat-sensitive reads and their supported implementation
patterns are recorded in [`docs/API_RESTRICTIONS.md`](docs/API_RESTRICTIONS.md).
