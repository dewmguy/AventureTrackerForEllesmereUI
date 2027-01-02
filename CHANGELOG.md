# Changelog

## 0.9.152 - 2027-01-01

- Dungeon quests now show recommended levels and list the highest-level
  dungeons first. A dungeon with multiple wings shows their combined range.
- Zone and dungeon labels use `lvl`. Both share **Show Level Ranges** and
  **Highest Levels First** under Quests → Progress → Sorting.

## 0.9.151 - 2027-01-01

- Hover over **Raid quests** to check entry requirements for Onyxia's Lair,
  The Barrow Deeps and Hyjal Summit. The Barrow Deeps tooltip explains
  which door needs the Brooch of the Wardens.
- Onyxia's Lair shows the current step of your faction's Drakefire Amulet
  chain first. The tracker reminds you to bring the amulet if it's banked
  or missing after you finish the chain.

## 0.9.150 - 2027-01-01

- Quest Progress shows recommended levels beside each zone. Visiting a city
  shows the levels of its listed quests when known.
- Visited zones now appear highest level first within each continent. You
  can turn off the sorting or the labels separately in Quests → Progress.

## 0.9.149 - 2027-01-01

- Quest Progress now separates **Raid quests** from **Dungeon quests**.
  Each group expands independently and shows the current step for each run.

## 0.9.148 - 2027-01-01

- Legacy Progress now shows only the next eligible leveling milestone for
  your class. It advances from Novice to Experienced to Master, then hides
  the row. This applies to all nine classes.

## 0.9.147 - 2027-01-01

- Working Overtime now improves estimated skill-up chances for crafts and
  enchants. Craft counts, shopping lists and gathering goals use the same
  bonus. Hover over a recommendation to see how your points affect the odds.

## 0.9.146 - 2027-01-01

- Enchanting rank reminders now name a trainer for your rank and faction
  once you qualify. Click the row to pin the trainer. For Artisan, the pin
  marks Uldaman's rear entrance and the tooltip explains how to find Annora.

## 0.9.145 - 2027-01-01

- Enchanting now compares direct enchants with item crafts for skill-ups.
  The tracker uses skill color, available tools and supplies, and estimated
  reagent cost per point. An equally priced learned enchant wins a tie.
- Runed rods are reusable tools. A missing rod appears once in the
  materials list, and a higher-tier rod satisfies lower-tier requirements.

## 0.9.144 - 2027-01-01

- **Recommended craftable upgrades** now skips shirts, even when the shirt
  slot is empty. Shirt recipes remain available for leveling and collection.

## 0.9.143 - 2027-01-01

- The tracker rechecks the list below the buff icons after training and other
  updates, even when the pane stays the same size. It keeps your scroll
  position within the updated list and respects a manual collapse.
- `/at diagnostics` now includes the list's visibility, section and row counts,
  viewport height and scroll position.

## 0.9.142 - 2027-01-01

- **Recommended craftable upgrades** now shows the strongest wearable
  upgrade per slot across your professions. Each winner appears under the
  profession that makes it. Rings and trinkets each get one recommendation
  for the weaker equipped item.

## 0.9.141 - 2027-01-01

- Click a crafting recommendation's icon or right-click its row to open
  the learned recipe outside combat. Click the text to show or hide
  materials. This works for skill-ups, craftable upgrades and Cooking's
  Well Fed recommendation.

## 0.9.140 - 2027-01-01

- Tailoring now stops wool crafts at 100 and recommends Bolt of Silk Cloth
  as soon as you can train it. Basic cloth bolts take priority while orange,
  even if you still have materials for the previous tier.
- Crafting quantities and trainer previews update together when a skill
  increase arrives with a bag update.

## 0.9.139 - 2027-01-01

- **Recommended craftable upgrades** now checks for learned recipes missing
  from saved profession data and restores missing items and materials.
  Learning several recipes at once or changing equipment updates the list.

## 0.9.138 - 2027-01-01

- Trainer recipes now show the price beside the item type and material on
  the second line. The group header still shows the total training cost.

## 0.9.137 - 2027-01-01

- Moved Spectral Bear Cub and Replica Ironforge Air Rifle pickups out of
  class and zone quest lists. Legacy Progress shows them when you reach
  the required rank and the game reports the pickup unclaimed on your
  account. Click a reward to pin Innkeeper Wiley in Ratchet.

## 0.9.136 - 2026-12-31

- **Recommended craftable upgrades** now lists the item count and gear
  slots. Hover to preview up to three items and see whether you have the
  materials for each. The recommendations and their order are unchanged.

## 0.9.135 - 2026-12-30

- **Quest Progress → Dungeon quests** now follows each chain back to the
  step you can work on. It shows quests in your log, pickups inside the
  instance and the minimum level for steps you cannot accept yet.
- Outdoor errands appear in the plan when they lead to the run. The tracker
  checks recorded locations for pickups, objectives and turn-ins, and can
  show the same prerequisite under more than one dungeon.
- Normal quest lists still filter by level and log status. Corrected the
  maximum reputation check for quests with a reputation ceiling.

## 0.9.134 - 2026-12-30

- Hover a quest to see pickup and turn-in locations, objectives, required
  items in your bags and known rewards. Hold Shift for more details, including
  linked quests and materials for outstanding profession crafts.
- Hover a quest group for a breakdown by difficulty and combined rewards.
  Details load on hover and do not change your selected quest.

## 0.9.133 - 2026-12-29

- Moved **Concerted Efforts** and its Horde counterpart **For Great Honor**
  to **PvP quests** in Quest Progress. They no longer count toward city totals.

## 0.9.132 - 2026-12-28

- Added **Upcoming Lessons** to Professions. See the next trainer recipe
  and how many skill points remain. Expand the row for recipes that unlock
  together. Only currently available lessons count toward the training bill.
- First Aid shows the manuals sold with the Expert book and the lessons
  taught by your faction's doctor after Triage. Click a seller or doctor
  to pin the location.
- Expert books for First Aid, Cooking and Fishing now show where to buy
  them ahead of time and recognize copies in your bags or bank.

## 0.9.131 - 2026-12-26

- Moved **Recipe: Dragonbreath Chili** from Cooking's vendor list to loot.
  The tracker now shows Searing Hatchling in Dustwallow Marsh and the
  estimated 1% drop chance.

## 0.9.130 - 2026-12-25

- Removed the unconfirmed vendor listing for **Plans: Low-Background
  Truesilver Plates** from Blacksmithing recommendations. Copies in your
  bags or bank still appear until you learn the plan.

## 0.9.129 - 2026-12-24

- Added **Ore for Blacksmithing quests** under Mining. Expand it to see how
  much of each ore is still missing for active and planned quests after
  counting finished items, bars and ore in bags and bank.
- The skill-up guide now combines consecutive batches of the same recipe.
  Materials and paired gathering goals cover the full batch. A tilde (~)
  marks estimates. If the recipe stays useful after turning green, a
  separate estimate shows how much to gather if you want to continue.

## 0.9.128 - 2026-12-24

- Fall of Dun Modr disappears when A Grim Task is accepted or completed.
- Quest Progress filters out the repeatable Rekindle quest, Alonso's three
  Dragonslayer turn-ins, and the unavailable Hearts of the Lost chain.

## 0.9.127 - 2026-12-24

- Blacksmithing plans now distinguish active and planned quests from the
  skill needed to learn a recipe. A recorded trainer requirement takes
  precedence over the catalog.
- Skill-up recommendations favor outstanding Blacksmithing turn-ins and
  components within the same difficulty color. Craft and Mining quantities
  follow the remaining batch after counting finished items in bags and bank.
- Fixed a gap between trainer lessons that could push a skill-up target
  past the point where the recipe turns gray.

## 0.9.126 - 2026-12-24

- Legacy Progress now shows only the next eligible Spelunker goal, in order
  from Novice to Experienced to Master.

## 0.9.125 - 2026-12-24

- Added **Quest supplies** under Blacksmithing. Expand a turn-in to see
  finished items, what to withdraw, and how many copies remain to craft.
- Combined active and planned supplies in one list. Missing plans include
  their training, vendor or quest sources. Right-click an upcoming quest to
  change your plan for this character.
- Shared supplies go to active quests first. Armorsmith and Weaponsmith
  paths stay separate. The skill-up recommendation is unchanged.

## 0.9.124 - 2026-12-24

- Legacy Progress now shows class challenges only for the character you're
  playing. A nearby level milestone or account progress can no longer put
  another class's challenge in the list.

## 0.9.123 - 2026-12-20

- Moved profession quests out of zone and dungeon lists. Eligible quests
  show the required skill alongside the quest giver. Nearby alerts follow
  the quest into the Profession quests group.
- Corrected profession rank and specialization checks and suppressed six
  incomplete duplicates, including The Origins of Smithing. It now appears
  once at level 40 with 210 Blacksmithing.

## 0.9.122 - 2026-12-20

- Hid capital city cloth donations and their Additional Runecloth follow-ups
  from Quest Progress, reward totals, and vendor buyback warnings.

## 0.9.121 - 2026-12-20

- Legacy Progress now checks the current character's professions before
  suggesting profession challenges. Progress on another character can no
  longer bring an unlearned profession into the list.
- Crafting milestones appear once, at the next checkpoint for the current
  character's skill.

## 0.9.120 - 2026-12-20

- Fishing's Gather for Cooking row now suggests a body of water and a zone.
  Click a fish with coordinates to pin the fishing area on the map.
- Each successful fishing cast keeps its own results, including stacks and
  multiple items. Opening a fished container never adds another cast.
- Older histories with a single separately counted Scroll of Agility and a
  Message in a Bottle now set the scroll aside as Container loot when the
  totals show separate loot windows. Choose its source to file it under a
  container or restore it as a direct catch.

## 0.9.119 - 2026-12-20

- Observed catches now count each item once per successful cast, even when
  a cast yields a stack. Existing catch counts and percentages use the same
  saved cast history.
- Only confirmed fishing loot adds a catch. Expand a fished bottle or chest
  to see the items found inside, grouped by the zone where you caught it.
- Right-click an incorrect entry in Observed catches to remove one catch
  after confirmation. Existing history stays intact until you edit it.

## 0.9.118 - 2026-12-20

- Profession routes now treat recipes trainable at the current skill as equal
  to recipes already learned; ordinary training fees no longer distort the
  recommendation.
- Material comparisons now use the actual reagent cost without assuming that
  the crafted output will immediately sell at its estimated market value.

## 0.9.117 - 2026-12-20

- Removed Goldthorn Tea and Barbecued Buzzard Wing from ordinary Cooking
  trainer lists, training totals and trainer-based leveling suggestions.
- At 175 Cooking, Recipes taught by specialists points to Henry Stern in
  Razorfen Downs and, for Horde cooks, Slagg in Hammerfall. Owned recipes
  take priority. Alliance cooks still see the vendor or quest for the wing.

## 0.9.116 - 2026-12-20

- Both factions' Children's Week quests now appear only during the holiday.
- Active holiday quests stay in their event group even when you visit the
  quest giver's zone.

## 0.9.115 - 2026-12-19

- Added Explore Azeroth under Legacy Progress. Expand the current zone or
  browse Kalimdor and the Eastern Kingdoms for areas this character still
  needs. Click an area to pin a discovery spot.
- Exploration uses cached progress for 43 zones and 549 required areas.
  Opening or closing a list reuses those results. The feature can be
  turned off in Adventure Tracker's Legacy settings.
- Fixed the Legacy challenge reward lookup for the current Forever client.

## 0.9.114 - 2026-12-19

- Secrets of the Dreamers now pins the scrolls inside the Cavern of Mists.
  Its tooltip labels the Barrens and cave map coordinates separately.
- Checked all 40 library pickup locations. Refined pins for Nar'thalas Almanac,
  The Knight and the Lady, Scourge and Magma or Lava? and corrected three
  library turn-in pins. Added directions for hard-to-find books.

## 0.9.113 - 2026-12-19

- The tracker now uses the available space by default. The percentage and
  pixel settings only limit its height. Existing custom limits are preserved.
- Moving an attached damage meter resizes the scroll area without rebuilding
  recommendations. Fixed rows join the scroll area when space is tight.
- Fixed an Unlock Mode width change that could leave rows at the wrong width.

## 0.9.112 - 2026-12-14

- Fixed the Character reminder staying lit after the last talent point was
  spent. It now checks the active build's saved balance and rechecks once
  after talent changes. Previewing a change keeps the reminder visible until
  you apply it.

## 0.9.111 - 2026-12-12

- Unified quest, class-milestone, library, profession-rank, recipe-vendor and
  sleeping-bag location clicks around immediate native waypoint placement.
- Direct location clicks now open the world map at the pinned zone while
  retaining the clickable coordinate link in chat as a record and fallback.
- Updated the direct-placement option and row hints to describe the combined
  pin, map and chat behavior.

## 0.9.110 - 2026-12-12

- Replaced generic class-mount preparation wording with the recorded trainer or
  quest giver and zone for the player's race.
- Made class-mount starter rows place the same configurable map pin used by
  quest and vendor rows.
- Corrected race matching for class milestones and trainer records so each
  character receives the intended race-specific guidance.
- Corrected Paladin Warhorse and Warlock Felsteed completion checks so a
  breadcrumb (or an unrelated nearby quest ID) cannot hide the milestone early.

## 0.9.109 - 2026-12-12

- Replaced the redundant Library Collection summary row with the live section
  title `Library Collection (donated/total)`.

## 0.9.108 - 2026-12-12

- Removed every library donation and collection-reward quest from Quest
  Progress. The library system now appears only in its dedicated section,
  regardless of which QuestieDB zone, dungeon or special category contains the
  underlying quest record.

## 0.9.107 - 2026-12-12

- Added a separate Library Books section for 39 obtainable WoW Forever books,
  including Fury of the Land and every recorded source coordinate.
- Missing books are grouped current-zone first, then by other zones; collected
  books are grouped with the appropriate faction turn-in location, while
  already donated books stay hidden.
- Individual book locations and turn-ins place the same direct native map pins
  used by Quest Progress. Books with multiple known locations expose each pin.
- Added an optional five-second nearby-book alert with its own adjustable
  radius. It compares only the compact current-zone catalogue and performs no
  QuestieDB lookup or provider rebuild while the player moves.
- Credited and retained the MIT license for the Librarian catalogue source.

## 0.9.106 - 2026-12-12

- Quest location clicks now place and super-track the native user waypoint
  immediately instead of requiring a second click on a chat hyperlink.
- Added a Quest Progress setting to restore the chat-link behavior. Direct
  placement also falls back to the link when the client rejects the waypoint.

## 0.9.105 - 2026-12-12

- Added an optional nearby low-level quest alert. Eligible trivial quests in
  the current zone now glow yellow when their cached starter coordinates are
  close to the player.
- Added an adjustable proximity radius under Quest Progress settings. Position
  checks run every five seconds and never rescan QuestieDB or rebuild quest
  recommendations while the player moves.
- The current-zone summary and collapsed Quest Progress header inherit the
  alert when a nearby quest's individual row is hidden.

## 0.9.104 - 2026-12-12

- Fixed the character milestone summary remaining expanded after it was clicked
  a second time. The saved per-character expansion state now clears correctly.

## 0.9.103 - 2026-12-11

- Added a collapsible next-character-milestone recommendation with preparation
  steps for class mounts, permanent class systems, racial Priest abilities and
  other distinctive class rewards.
- Milestones advance automatically using known spells, collected mounts,
  completed quests, owned quest items and learned skills.
- Grouped the fixed buff icons into active and inactive groups. When the row
  must wrap, inactive buffs now begin on a new line after the active group.

## 0.9.102 - 2026-12-10

- Added cross-profession gathering targets beneath Mining, Herbalism, Skinning
  and Fishing when the selected crafting skill-up route needs their materials.
- Gathering counts subtract matching materials already in the player's bags and
  expand known intermediate crafts, such as bars and grinding stones, into the
  raw ore or stone that still needs to be gathered.
- Kept the gathering target tied to the same single route shown by the crafting
  profession, with a collapsible per-material breakdown.

## 0.9.101 - 2026-12-06

- Follow-up quests now appear once their recorded prerequisite quests are
  complete, while later unfinished chain steps remain hidden. This fixes
  `Ruuzel` not appearing after turning in `The Ancient Statuette`.
- Added separate handling for QuestieDB's alternative, grouped, active-parent
  and active-or-completed prerequisite relationships.

## 0.9.100 - 2026-12-06

- Prevented unlearned creature-drop and world-object recipes such as Clever
  Poultice from becoming the primary profession levelling instruction. They
  remain available in the appropriate recipe catalogue until learned or owned.
- Unlearned but directly actionable trainer, vendor, quest and owned-recipe
  routes now lead with `Learn <recipe> first`, followed by the source and the
  estimated crafts after learning it.

## 0.9.99 - 2026-12-05

- Fixed Paladin blessing warnings using the icon and tooltip of an inactive
  recommended alternative. Active blessings now display the active aura with
  the shortest remaining duration, so a Might warning cannot appear as Wisdom.
- Separated the displayed aura from its secure cast action, preserving a known
  castable rank when the active blessing came from another Paladin or a greater
  blessing aura.

## 0.9.98 - 2026-12-05

- Interior dungeon quest starters now use QuestieDB's recorded instance
  entrance coordinates as the left-click map-pin destination.
- Kept the generic `Inside <dungeon>` fallback when QuestieDB confirms instance
  presence but does not provide usable entrance coordinates.

## 0.9.97 - 2026-12-05

- Moved quest-starter location actions from the right-click menu to a direct
  left-click on individual quest rows; right-click remains dedicated to review,
  reporting, hiding and Wowhead links.
- Recognized QuestieDB's `{-1, -1}` instance-presence sentinel and its dungeon
  area catalogue. Confirmed interior quest givers now report `Inside <dungeon>`
  when QuestieDB has no usable interior coordinates, without hard-coded NPCs.
- Kept quest-location resolution lazy and cached, so normal quest rendering
  does not add a QuestieDB location pass.

## 0.9.96 - 2026-12-05

- Added a global `Dungeon quests` group to Quest Progress, with a nested
  summary for every dungeon containing an eligible quest.
- Dungeon quest eligibility uses the same completion, quest-log, minimum-level,
  class, race, profession, event and prerequisite rules as other quest groups;
  visiting the dungeon or its surrounding zone is not required.
- Folded QuestieDB's dungeon-area lookups into the existing one-pass quest
  index so the new worldwide grouping does not add another catalogue scan.
- Kept dungeon quests exclusive to their dungeon group so they are not repeated
  under the current zone, continents or other special categories.

## 0.9.95 - 2026-12-05

- Reorganized Quest Progress into a local-first hierarchy: the current zone,
  visited zones grouped by continent, profession quests, class quests, PvP
  quests and quests for each currently active holiday or event.
- Made special categories mutually exclusive and kept current-zone quests at
  the top, so the same quest is never repeated elsewhere in the hierarchy.
- Added profession, class and event classification to the existing one-pass
  QuestieDB starter index and cached the resulting eligible lists; expanding
  or collapsing a category remains presentation-only work.

## 0.9.94 - 2026-12-02

- Added quest-giver map-pin choices to the quest right-click menu.
- Item-started quests now offer pins for up to three recorded NPCs that drop
  the quest-starting item, prioritizing sources in the quest's zone.
- Explicit opposite-faction quest givers are excluded from pin choices.
- Quest source coordinates are resolved only when the context menu opens, so
  normal quest-list rendering performs no additional location work.

## 0.9.93 - 2026-11-30

- Restored immediate flight-bar progress for routes that have not yet been
  learned by Adventure Tracker.
- Isolated the optional Forever Essentials route-distance bridge behind a safe
  fallback, so missing or changed route data returns to learned timing instead
  of stopping the flight timer.

## 0.9.92 - 2026-11-29

- Updated the integration for EllesmereUI 9.9.6 and Plugin API 6.
- Replaced private EllesmereUI module and anchor-database reads with supported
  addon-load and unlock-anchor APIs.
- Kept the Damage Meters-style lock art without calling its private module
  functions.
- Removed the private Forever Essentials flight-route-table dependency; flight
  estimates now use Adventure Tracker's persistent learned route history.
- Stopped hooking EllesmereUI color internals and moved live look changes to
  the supported skin callback.
- Prevented options-page header changes during EllesmereUI's hidden search
  prebuild pass.

## 0.9.91 - 2026-11-29

- Made `Observed catches in <zone>` expandable without rescanning gathering
  history.
- Added one indented row per observed item showing its total count and the
  percentage of recorded fishing catches in which it appeared.

## 0.9.90 - 2026-11-29

- Made the 5% Nutritious-food kill-XP bonus the first Well Fed recommendation
  criterion while the character can still gain levels.
- Split physical-food scoring into Strength and Agility profiles inferred from
  the active class, specialization and selected role.
- Refined role priorities around Forever's documented Strength, Agility,
  Stamina, Armor, Spell Damage, Healing Power, Intellect and Spirit foods.
- Included the kill-XP bonus explicitly in recommendation details and retained
  Nutritious foods that have no additional parsed combat stat.

## 0.9.89 - 2026-11-29

- Made every Tracker font-size slider apply directly to the visible glyphs as
  well as the layout measurements.
- Centralized safe native map-pin links for recipe vendors, profession-rank
  vendors and quest starters, and the Cozy Sleeping Bag route.
- Removed the repetitive follow-up chat instruction after map-pin links.

## 0.9.88 - 2026-11-29

- Added a collapsible Cooking recommendation for the best learned Well Fed
  food for the character's active role and unambiguous class specialization.
- Expanded recommendations list the ingredients for one craft with live bag
  counts and missing quantities.

## 0.9.87 - 2026-11-29

- Hidden Recipe: Thistle Tea from Cooking recommendations for characters that
  are neither Rogues nor Druids.

## 0.9.86 - 2026-11-29

- Added QuestieDB coordinates to vendor-sourced recipe rows for every
  profession.
- Prefer a faction-eligible vendor in the player's current zone, then fall back
  to a deterministic recorded vendor location elsewhere.
- Clicking a vendor recipe row now sends its safe, native map-pin link to chat.

## 0.9.85 - 2026-11-29

- Shortened the Mining skill-up tooltip to the recommended deposit and the
  current zone's recorded location count.
- Removed the smelting comparison, generic `this zone` wording and location
  totals disclaimer.

## 0.9.84 - 2026-11-29

- Renamed the Cooking seasonal-vendor group to `Holiday and event recipes`.
- Nested the seasonal group beneath ordinary vendor recipes, with its recipe
  entries indented one additional level.

## 0.9.83 - 2026-11-29

- Changed the Mining progression row from the profession pickaxe to the ore
  produced by its recommended deposit.
- Changed the Mining loot-recipe summary from the profession pickaxe to the
  generic recipe icon.

## 0.9.82 - 2026-11-29

- Replaced generic Warcraft placeholder icons on unlearned smelting milestones
  with the icon of the bar produced by each smelting spell.
- Kept the smelting spell attached to each row so its native tooltip remains
  available.

## 0.9.81 - 2026-11-29

- Changed Mining progression guidance back to mining the recommended deposit
  instead of combining mining and smelting in the title.
- Replaced the packed local-ore summary with a collapsible zone-specific list
  of deposits ordered and labelled by relative rarity.

## 0.9.80 - 2026-11-29

- Corrected Cracked Blacksmith Hammer so its plan appears only under Merchant's
  Favor vendors.
- Refined the current and next Mining progression labels.
- Separated Feast of Winter Veil Cooking recipes from ordinary vendor recipes.
- Added the quest location to quest-reward recipe sources and clarified the
  shared loot-source wording.
- Shortened item-based profession-rank guidance so exact vendor coordinates no
  longer run into a redundant cap explanation.

## 0.9.79 - 2026-11-29

- Split Mining progression into a collapsible current-node row and a separate
  next-unlock row.
- Added the required Mining skill and exact points remaining beneath the next
  smelting or node unlock, with the native smelting spell tooltip when one is
  available.

## 0.9.78 - 2026-11-29

- Removed `Purchased with ordinary coin` from vendor recipe summaries.
- Removed `instead of coin` from Merchant's Favor recipe summaries while
  retaining the character's available Favor when it is known.

## 0.9.77 - 2026-11-29

- Added active world buffs to the fixed buff strip and placed them before the
  existing camp, food and class-buff icons.
- Added the active world-buff spell tooltip and retained readiness icon size,
  spacing, border, state-color and expiring-soon behavior.

## 0.9.76 - 2026-11-29

- Replaced the technical over-target Fishing message with the immersive
  `You'll catch everything you fish here.`
- Removed the unnecessary tooltip from safe Fishing waters and reduced the
  low-skill tooltips to the character's current effective-skill gap.

## 0.9.75 - 2026-11-29

- Added an over-target Fishing state that shows how far effective skill is
  above the local no-escape requirement.
- Clarified that the local recommendation is not a skill-up cap: harder water
  does not accelerate Fishing skill gains, while escaped catches slow them.

## 0.9.74 - 2026-11-29

- Added the percentage of recorded fishing catches containing each item to
  the observed-catches tooltip while retaining the raw item count.

## 0.9.73 - 2026-11-29

- Added a collapsible Mining progression row that recommends the best common
  ore node for the character's current skill and ranks useful zones by known
  node locations.
- Added the next Mining unlock and remaining skill points to the summary, with
  later common-node milestones in the tooltip.
- Kept node-based Mining guidance separate from smelting difficulty so a
  green smelting recipe no longer leaves the player without a useful route.
- Kept mining-zone expansion presentation-only so opening or closing the list
  does not recalculate profession recommendations.

## 0.9.72 - 2026-11-29

- Fixed the profession provider failure caused by the new upgrade-material
  rows referencing an icon helper outside their module.

## 0.9.71 - 2026-11-29

- Made each recommended craftable upgrade expandable to show its required
  materials, matching the profession skill-up recommendation structure.
- Added live bag counts, missing quantities, readiness colors and native item
  tooltips to each upgrade material.
- Kept upgrade and material expansion presentation-only so opening either list
  does not recalculate profession recommendations.

## 0.9.70 - 2026-11-29

- Fixed a refresh storm where hiding already-met profession requirements
  mistakenly requested those recipe items again, producing thousands of
  `ITEM_DATA_LOAD_RESULT` profession generations after reload.
- Routed rarity, item-level and classification arrivals through a coalesced
  presentation refresh instead of rebuilding profession recommendations.
- Cached profession product metadata so rarity, item level and item type share
  one item lookup per session.
- Prevented falling framerate from increasing the background-work allowance;
  the 100% processing setting is now capped at 10ms per frame.

## 0.9.69 - 2026-11-29

- Balanced profession item rows into a consistent three-level hierarchy:
  item level on the title line, requirements and item type on the second line,
  and acquisition source on an optional third line.
- Added WoW rarity-colored borders to profession item icons, preserving rarity
  at a glance without spending title-line space on its written name.
- Added slot and armor/weapon type context beneath recommended craftable
  upgrades instead of leaving those rows visually empty.
- Moved vendor names and locations onto their own source line so longer plan
  entries no longer crowd or truncate the item metadata.
- Applied the same hierarchy to trainer entries, with training cost on the
  acquisition line rather than competing with item classification.
- Hid profession-skill requirements that the character already meets.

## 0.9.68 - 2026-11-29

- Stopped profession-trainer entries from appending a captured copy of the
  recipe tooltip beneath the live spell tooltip.

## 0.9.67 - 2026-11-29

- Reworked recommended craftable upgrades to use item level as the primary
  comparison, with each rarity tier treated as roughly five equivalent item
  levels and a conservative minimum improvement required.
- Renamed the group to `Recommended craftable upgrades`, removed equipped-item
  comparison text from its children, and used `plans` for Blacksmithing.
- Added rarity and equipment slot to equippable product metadata across
  collapsible profession lists.
- Shortened recipe requirements from `Requires 125 Blacksmithing` to
  `Requires 125`.

## 0.9.66 - 2026-11-29

- Corrected Plans: Green Iron Gauntlets to require 125 Blacksmithing instead
  of 150.
- Made the native tooltip requirement authoritative for recipe items currently
  owned by the character, preventing stale catalog facts from overriding the
  exact requirement shown by the client.

## 0.9.65 - 2026-11-29

- Added a collapsible crafted-gear-upgrades row to each applicable crafting
  profession, listing upgrades made by recipes the character already knows.
- Compared crafted gear with the item worn in the same slot using relevant
  base stats, armor or weapon damage, and quality-aware safety margins instead
  of treating raw item-level differences as equivalent across item qualities.
- Kept crafted gear recommendations separate from profession-leveling advice.

## 0.9.64 - 2026-11-28

- Sorted trainer, bag, bank, vendor, quest-reward, Merchant's Favor, and loot
  recipe lists by required profession skill in ascending order, then by name.
- Recipes whose exact skill requirement is unavailable sort after recipes with
  known requirements instead of using an estimated requirement for ordering.

## 0.9.63 - 2026-11-28

- Added a right-aligned entry metadata field using the configured detail font
  and color, and moved crafted product metadata there as `ilvl N • Subtype`.
- Added crafted product metadata to attainable and trainer recipe entries.
- Bag recipe borders are now green when learnable and red when the character
  does not currently meet the recipe's requirements.
- Changed Blacksmithing item labels from `Plan:` to the native `Plans:` form.

## 0.9.62 - 2026-11-28

- Removed subjective `Good upgrade`, `Great upgrade`, and `Unlearned crafted
  upgrade` language and stopped equipment comparisons from ordering attainable
  recipe lists.
- Added required profession skill, crafted item level, and native item subtype
  to expanded non-Cooking recipe rows; missing catalog requirements fall back
  to the actual recipe item's tooltip.
- Renamed Blacksmithing recipe terminology to `Plan` and `Plans` throughout
  attainable-recipe groups.
- Merged world-object recipe sources into the existing loot summary.

## 0.9.61 - 2026-11-28

- All item-taught profession recipe opportunities now show the native tooltip
  for the actual recipe item, regardless of profession or acquisition source.

## 0.9.60 - 2026-11-28

- Renamed the owned-recipe summary to `Recipes available in your bags`.
- Added an independent `Recipes available in your bank` summary and expansion
  state, including recipes that have copies in both locations.

## 0.9.59 - 2026-11-28

- Crafting-material rows now show the native item tooltip, allowing installed
  auction-house addons to append their own data without duplicate tracker text.

## 0.9.58 - 2026-11-28

- Cooking recipe opportunities now show the native tooltip for the recipe
  item itself instead of a generated source-and-skill explanation.

## 0.9.57 - 2026-11-28

- Prevented learned recipes omitted by an older profession snapshot from
  appearing under vendor, loot, quest-reward, or Merchant's Favor recipes.
- Added one lightweight learned-recipe audit per opened profession per login;
  a full schematic refresh runs only when that audit finds missing recipes.

## 0.9.56 - 2026-11-28

- Replaced long enemy lists for broadly dropped recipes with concise source
  categories: `World drop`, `Dungeon-only drop`, `Dungeon drop`, or
  `World and dungeon drop`.
- Keeps named enemies for focused source pools of six or fewer creatures.

## 0.9.55 - 2026-11-28

- Rank reminders now honor the permanent profession catalogue's trainer,
  vendor-book, and quest acquisition types instead of treating every rank as
  a trainer service.
- Corrected Expert First Aid to direct Alliance characters to Deneb Walker in
  Stromgarde Keep and Horde characters to Balai Lok'Wein in Brackenwall
  Village for `Expert First Aid - Under Wraps`.
- Added the corresponding book/quest guidance for later First Aid ranks and
  the equivalent Cooking and Fishing rank transitions.

## 0.9.54 - 2026-11-28

- Made the recommended craft and target the profession-route title instead of
  promoting the first missing reagent, such as `Craft 5x Healing Potions to
  reach 115`.
- Made craft recommendations expandable, with one indented row for every
  required material and concise bag-versus-needed counts.
- Moved recorded vendor or world sources and TSM/Auctionator pricing into each
  material's tooltip to keep the main recommendation compact.

## 0.9.53 - 2026-11-28

- Extended source-based profession summaries to recipes available as quest
  rewards and recipes available from Merchant's Favor vendors.
- Moved both recipe counts into their detail lines while preserving Favor
  balance and best-fit guidance.

## 0.9.52 - 2026-11-28

- Renamed profession recipe summaries to describe where recipes are available:
  at the trainer, from vendors, or as loot.
- Moved recipe counts into the detail line, placing the trainer count beside
  its total cost to match the class-trainer summary structure.

## 0.9.51 - 2026-11-28

- Profession routes now prefer the character's cached live trainer price,
  including reputation discounts such as `8s` becoming `7s 20c`.
- Expanded trainer scans to retain visible future recipes, allowing their
  exact discounted prices to remain available after the trainer closes.
- Labels catalogue-only costs as base prices instead of presenting them as the
  exact amount the current character will pay.

## 0.9.50 - 2026-11-28

- Omitted a trailing zero-copper denomination from formatted costs, so a
  trainer price such as `8s 0c` is displayed as `8s`.

## 0.9.49 - 2026-11-28

- Aligned profession-route scoring with the orange, yellow, and green
  difficulty shown in the profession window instead of secretly splitting
  yellow recipes at 75%.
- Strongly prefers a same-difficulty route whose full material plan is already
  in the player's bags, preventing Wool Bandage from being displaced by a
  vendor-material Simple Poultice route.

## 0.9.48 - 2026-11-28

- Replaced the generic missing `Apply Blessing` guidance with the exact
  recommended blessing and matching secure-cast action.
- Avoids Kings, Wisdom, Might, or Sanctuary already active in the party when
  choosing an alternative; otherwise honors the effective PallyPower personal
  or class assignment when available.

## 0.9.47 - 2026-11-28

- Removed the redundant protected spell cast after profession rows open a
  learned profession, preventing Blizzard's blocked-action dialog.
- Documented the safe profession-panel API pattern in the API restrictions.

## 0.9.46 - 2026-11-28

- Changed the ready-state fishing summary to `Fishing in <Zone>` and rewrote
  its detail as `<skill> Fishing skill is recommended in <zone>`.
- Changed the fishing-history summary to `Observed catches in <Zone>`.

## 0.9.45 - 2026-11-28

- Moved the expandable PvP quest summary beneath `Quests in other zones`
  instead of displaying it at the top level.
- Renamed `Other Areas` to `Quests in other zones` and adjusted its detail and
  tooltip language so PvP is not described as a visited zone.

## 0.9.44 - 2026-11-28

- Applied the queued quest-availability corrections for exact minimum levels,
  unavailable records, and class- or chain-restricted quests.
- Added Darkspear Islands to PvP quest classification.

## 0.9.43 - 2026-11-28

- Renamed the Character trainer disclosure to `<Class> trainer skills
  available` and moved its skill count beside the total training cost on the
  detail line.

## 0.9.42 - 2026-11-28

- Added `PvP quest` to the quest right-click report menu and batch report
  export.

## 0.9.41 - 2026-11-28

- Added a lightweight bag-slot signature for recipe items so selling, buying
  or consuming a recipe refreshes owned and vendor recipe groups immediately.
- Kept ordinary loot inexpensive: only bags reported as changed are checked
  against an in-memory recipe-item set, with no QuestieDB source queries.
- Records `LEARNED_SPELL_IN_TAB` recipes in the persistent learned snapshot
  immediately, preventing a consumed recipe from returning to the vendor list.

## 0.9.40 - 2026-11-28

- Added concise effect summaries beneath owned Cooking recipes by parsing the
  crafted food's native item tooltip, such as `530hp / 24 seconds, gain 10
  attack power`.
- Omits the effect sub-line when the client tooltip does not provide enough
  structured information to describe it confidently.

## 0.9.39 - 2026-11-28

- Simplified the Fishing `Observed catches` tooltip to show every recorded
  catch on its own line as `<count>x <item>`, without provenance or sample-size
  narration.

## 0.9.38 - 2026-11-28

- Changed owned-recipe summaries to say how many recipes are in the player's
  bags, bank, or both; opening the bank refreshes this inventory view once.
- Replaced vague estimated-skill text on owned recipes with the native recipe
  item tooltip, which shows the item's authoritative requirements.
- Removed redundant owned-location text from child rows and now shows only a
  character-relevant crafted upgrade, including preferred armor class.
- Prevented lower armor classes, such as Mail on a plate-wearing level-40+
  Paladin, from being described as upgrades.

## 0.9.37 - 2026-11-28

- Hid profession-rank trainer directions until the character meets both the
  required level and skill; eligible rank upgrades still name the trainer.
- Replaced Mining's generic minimap reminder with the zone's recorded ore
  types, ordered by known node prevalence, and hid the row in capital cities
  or zones without useful node data.

## 0.9.36 - 2026-11-28

- Changed profession recipe-item summaries from `recipes ready to learn` to
  `recipes in bags` and included every recognized recipe item already owned,
  even when its skill or character-level requirement is farther ahead.
- Added each owned recipe's skill requirement to its candidate state so future
  recipes remain informational instead of appearing immediately learnable.
- Made the crafted-gear motivator a fallback shown only when no profession
  levelling route is available, leaving one authoritative skill-up method in a
  profession section under normal circumstances.

## 0.9.35 - 2026-11-28

- Added a per-character hide confirmation after newly reporting a quest as a
  prerequisite/chain step, unavailable, incorrectly restricted, a duplicate
  quest-giver record, or completed/repeatable/already accepted.
- Kept the report queued when the hide prompt is declined, and suppressed the
  prompt for already-queued reasons or quests already hidden on the character.

## 0.9.34 - 2026-11-28

- Updated copied and exported quest links to Wowhead's WoW Forever route:
  `https://www.wowhead.com/forever/quest=<quest ID>`.

## 0.9.33 - 2026-11-28

- Moved eligible battleground and PvP quests out of zone and continent groups
  into one expandable `PvP quests available` summary in Quest Progress.
- Made the PvP group independent of visited-zone history while retaining the
  normal level, faction, prerequisite, completion, holiday and hidden-quest
  filters, and deduplicated quests associated with battleground area records.

## 0.9.32 - 2026-11-28

- Fixed quest-report note prompts on Forever clients whose static popup exposes
  its text field as `EditBox` instead of `editBox`; reports now still queue if a
  future popup layout does not expose either field.
- Deferred the holiday calendar's one-time open and resulting tracker rebuilds
  until combat ends, preventing a reload inside an instance from involving
  protected Blizzard UI in the event-quest availability refresh.

## 0.9.31 - 2026-11-28

- Added a shared live-calendar eligibility gate for holiday and recurring-event
  quests, including Winter Veil, Hallow's End, Darkmoon Faire, Brewfest and the
  other event categories exposed by QuestieDB.
- Hid event-only quests from zone progress, instance suggestions, future-item
  warnings and quest-reward recipe sources whenever their specific event is not
  active; ambiguous generic Seasonal records now fail closed.
- Added event-boundary and calendar-update invalidation so affected quest and
  profession rows refresh when an event begins or ends without polling the
  quest database.

## 0.9.30 - 2026-11-28

- Replaced the mixed additional-attainable-recipe list with consistent,
  collapsible source groups for ordinary vendors, Merchant's Favor, attainable
  quest rewards, world objects, enemy drops and recipe items already in bags.
- Renamed ordinary recipe entries from "Recipe opportunity" to "Recipe" and
  reduced vendor detail lines to the vendor name and location without
  repeating the recipe item or profession-skill estimate.
- Kept Merchant's Favor recipes out of ordinary vendor lists and simplified
  summary descriptions so the disclosure marker communicates expand/collapse
  state without repetitive "show" or "hide" instructions.

## 0.9.29 - 2026-11-28

- Condensed Fishing recommendation details to "Fishing skill recommended X in
  <zone>" without repeating the character's current skill or getaway wording.
- Moved the local fishing catalogue and recorded catches into tooltips so fish
  lists no longer crowd the tracker rows.

## 0.9.28 - 2026-11-28

- Replaced player-facing Fishing implementation terms such as "effective" and
  "no-getaway target" with direct readiness language.
- Added coordinate-free named-water recommendations for commonly visited zones;
  Stormwind now recommends fishing in the canals when the character is ready.
- Kept skill thresholds and their source explanations in the tooltip using
  plain descriptions of when fish can be caught and when catches stop escaping.

## 0.9.27 - 2026-11-28

- Indexed zone quest recommendations by the actual NPC, world-object or
  item-drop starter location instead of the quest's activity/destination zone.
  City breadcrumb quests such as The Brassbolts Brothers now appear under the
  city where they can be accepted rather than only under their destination.
- Kept the original activity-zone index for instance quest matching and
  time-sliced the expanded starter-location index through the shared frame
  budget.

## 0.9.26 - 2026-11-28

- Removed the overflowing, informational-only Presentation Rules block from
  Quest Progress settings. Relevant behavior remains described by the actual
  controls and their tooltips.

## 0.9.25 - 2026-11-28

- Made the current-zone quest summary use the same cached expand/collapse
  behavior as every other zone while keeping it at the top of Quest Progress.

## 0.9.24 - 2026-11-28

- Added a Duplicate quest giver category to the quest-report menu for quests
  whose alternate starter remains available after the quest is accepted.

## 0.9.23 - 2026-11-28

- Made the Wowhead URL copy prompt a compact, single-line dialog while keeping
  the larger multiline window for exporting quest issue reports.

## 0.9.22 - 2026-11-28

- Replaced the generic "current-zone quests available" summary wording with
  the current zone's actual name.

## 0.9.21 - 2026-11-28

- Added Quest Progress sorting controls for quest order, visited-zone order and
  continent order.
- Added filters for quest difficulty, visited-zone scope, NPC/object/item
  starter types and a configurable maximum number of quests per zone.
- Kept actual minimum-level, completion, quest-log, availability and chain
  prerequisite rules mandatory regardless of display filters.
- Applied sorting and filtering to cached eligible candidates so changing these
  settings does not rebuild the QuestieDB candidate index.

## 0.9.20 - 2026-11-28

- Kept all current-zone quest entries expanded at the top of Quest Progress.
- Grouped every other visited zone with available quests under a collapsed
  continent summary. Expanding a continent reveals its zone summaries, and
  expanding a zone reveals its quests.
- Omitted the current zone from its continent group to avoid duplicate rows and
  persisted continent expansion independently for each character.

## 0.9.19 - 2026-11-28

- Replaced Fishing's generic Local Opportunities text and separate threshold
  row with one current-zone assessment.
- The consolidated row now compares effective Fishing skill against the
  Ellesmere-style catch floor and OneCast no-getaway target, describing the
  waters as too difficult, possible but inefficient, or effective.
- Kept the zone's known fish in that same row and retained detailed source and
  bonus explanations in its tooltip.

## 0.9.18 - 2026-11-28

- Added a right-click menu to zone and instance quest entries with confirmed
  per-character hiding and a restore control in Quest Progress settings.
- Added persistent categorized quest reports with character, zone, starter and
  level context. `/at questreports` and the settings button open a selected,
  copyable batch for later investigation.
- Added a Copy Wowhead URL action that opens the exact quest link preselected
  for Ctrl+C, since WoW cannot write directly to the system clipboard.
- Replaced the red missing-icon question mark on generic quest rows with a
  parchment quest-note icon.

## 0.9.17 - 2026-11-28

- Added direct world-object quest starters from QuestieDB to Quest Progress
  without exposing coordinates, routes or objectives.
- Corrected quest eligibility to use the quest's actual minimum required level,
  not an arbitrary comparison with its displayed quest level.
- Ungated starts may appear even when they begin a chain, while every later
  step with a recorded prerequisite remains hidden.

## 0.9.16 - 2026-11-28

- Removed the pushed-button movement from the clickable status row while
  retaining its hyperlinks, tooltips and drag surface.
- Standardized every appearance color control on adjacent Class, Accent and
  Custom swatches, including pane backgrounds, borders, title elements,
  readiness states and every flight-timer color.
- Removed the Show Title Text toggle and the separate title-color dropdown and
  Custom Title Color control. A visible title bar now always shows its title.
- Made Bottom Separator Padding occupy real space beneath the title bar and
  increase the pane's chrome height by its configured size.
- Made the title-size slider apply the selected font size directly to both the
  title and the minimize glyph.

## 0.9.15 - 2026-11-27

- Extended the Background Work per Frame slider from 25% to 100% while keeping
  the balanced default at 10%.
- Removed the former 4 ms ceiling so experimental values above 25% increase the
  real scheduler allowance instead of becoming ineffective at higher frame
  rates. The options pane now warns that the upper range may cause hitching.

## 0.9.14 - 2026-11-27

- Fixed all cached disclosure children being treated as visible when their
  dynamic visibility function explicitly returned false.
- Restored collapsed-by-default behavior and made both expansion and collapse
  actually show or hide class skills, profession recipes, zone quests and
  recipe-opportunity lists.

## 0.9.13 - 2026-11-27

- Fixed summary rows that could appear unable to expand or collapse while an
  older time-sliced tracker render was still ahead of the interaction.
- Prioritized interactive presentation renders within the existing frame-time
  safety budget without recalculating quest, profession or recipe providers.
- Added an animated activity indicator to the right of class-trainer,
  profession-trainer, zone-quest and recipe disclosure rows. It remains visible
  until the requested expanded or collapsed layout has actually finished.
- Prioritized section-header expansion and collapse through the same lightweight
  presentation path.

## 0.9.12 - 2026-11-27

- Raised the shared runtime work allowance to 10% of the current frame time by
  default and added a 5–25% performance slider for further testing. The runtime
  retains an absolute 0.35–4.00 millisecond stutter safety range.
- Made profession trainer recipes, class-trainer skills, zone quest lists and
  attainable, Merchant's Favor and mob-drop recipe groups expand from their
  already-built provider results without recalculating their data providers.
- Kept genuine character, quest, profession, trainer and login changes on the
  existing provider-invalidation path so cached lists still refresh when their
  underlying information changes.

## 0.9.11 - 2026-11-27

- Restored Enchanting trainer recipes to the collapsible profession summary.
  Enchants apply effects directly and often have no crafted product item, so
  they now use their spell name and icon instead of being discarded.

## 0.9.10 - 2026-11-27

- Stopped learned profession gear recommendations from suggesting an item the
  character already has equipped, including matching random-suffix variants.
- Applied the same exact-item suppression to attainable and Merchant's Favor
  recipe opportunities so the duplicate cannot reappear through another
  profession recommendation path.

## 0.9.9 - 2026-11-27

- Replaced the generic missing Cozy Sleeping Bag warning at level 14+ with a
  faction-aware route to the next unresolved quest-chain stop.
- Added precise zone and coordinate guidance for Westfall, The Barrens,
  Stonetalon Mountains, Loch Modan and both sides of Thoradin's Wall.
- Made the route respond to accepted, abandoned and completed chain quests.
  Clicking the recommendation prints safe Blizzard-native map links instead
  of calling waypoint setters from addon code.
- Added bank and completed-chain handling so characters who already own or
  previously earned the bag are not sent back to the first quest.

## 0.9.8 - 2026-11-27

- Separated recipes purchased with Merchant's Favor from ordinary vendor
  recipes. Favor purchases now live behind their own collapsed summary for
  each profession and cannot become the featured coin-vendor recommendation.
- Added explicit Merchant's Favor purchase guidance to each expanded recipe's
  detail and tooltip.
- Made the Favor summary currency-aware. When the character holds Merchant's
  Favor, it shows the current balance, highlights the group and names the
  highest-ranked recipe for the character's present skill and equipment.
- Included Favor recipes that teach effects without a crafted output item by
  displaying their recipe item instead.

## 0.9.7 - 2026-11-27

- Excluded Of Mice and Milk (93928) from Quest Progress. Its Mouse starter and
  Hemet Nesingwary turn-in remain in QuestieDB, but current availability
  research identifies it as a beta quest removed before Forever launched.

## 0.9.6 - 2026-11-27

- Moved all mob-drop recipe opportunities behind a separate collapsed summary
  per profession so dozens of world drops cannot overwhelm the tracker.
- Added QuestieDB dungeon-name resolution to recipe sources. Rock Garden now
  identifies Relic Guardian as being in Excavation Site: Wetlands.
- Rewrote recipe-source tooltips as player-facing acquisition guidance and
  removed catalogue-build, provider-version and internal filtering language.

## 0.9.5 - 2026-11-27

- Kept all profession sections at the bottom of the tracker while grouping the
  character's primary professions before secondary professions. Names remain
  alphabetical within each group.

## 0.9.4 - 2026-11-27

- Tightened Quest Progress to standalone quest starts. Any quest carrying a
  recorded grouped, alternative, parent-active or available-starting-with chain
  prerequisite is now excluded, even if completion history might otherwise make
  a later chain step appear eligible. Future quest-item warnings use the same
  conservative chain filter.
- Added Questie's upstream non-SoD blacklist for Duskwood Mission I–XVIII
  (81730–81747). QuestieDB's Forever records expose ordinary starters and no
  availability flag for these Season of Discovery quests, so its public fields
  alone cannot distinguish them from real Forever offers.

## 0.9.3 - 2026-11-27

- Filtered purchased recipe sources by the current character's faction before
  scoring attainability, locality or display names. Shared recipes now show the
  matching Alliance or Horde vendor instead of combining both faction-specific
  vendors, while neutral vendors remain eligible to either faction.

## 0.9.2 - 2026-11-27

- Fixed the profession area remaining completely absent while its detailed
  recipe, source, upgrade and route analysis was still running inside the frame
  budget. The provider now publishes lightweight rank, trainer, fishing and
  gathering recommendations first, then atomically replaces them with the full
  result when detailed analysis finishes.
- Preserved that lightweight profession result if a detailed analysis fails,
  so one bad enrichment can no longer hide every profession section.
- Included stored provider errors in `/at profile report`, making a persistent
  detailed-analysis failure identifiable without enabling a separate debugger.
- Added a persistent profession status row while recommendations are loading or
  have failed. Optional diagnostics keep the row visible when ready; hovering
  shows runtime state and clicking prints every provider's state in chat.
- Corrected the prior-result check so an empty result cannot prevent the fast
  profession summary from being published on a same-session retry.

## 0.9.1 - 2026-11-27

- Fixed profession recommendations disappearing after reload when the new
  time-sliced profession build and bag-signature worker interleaved. Selected
  profession routes now build in a private staging table and become visible
  only when the matching provider generation is successfully committed.
- Committed each profession route set together with the exact reagent inventory
  signature used to build it. Bag changes compare against that stable baseline
  instead of observing a partially reset or partially populated route set and
  repeatedly invalidating the provider.
- Discarded staged profession state when a provider result becomes stale or
  errors, while retaining the last committed routes for inventory filtering.
- Added one bounded post-login recovery: if WoW reports learned professions but
  the completed provider has no sections, Adventure Tracker retries that
  provider once after the profession API has settled. It does not poll.

## 0.9.0 - 2026-11-27

- Rebuilt the runtime around one shared 0.35 ms frame-work budget. Provider
  builds, inventory signatures, trainer and profession scans, Questie indexing,
  large sorts and tracker rendering now yield at safe record boundaries and
  continue on later frames instead of monopolizing WoW's render thread.
- Separated provider computation from presentation. `BuildSnapshot` only
  composes committed cached results; it can no longer synchronously invoke a
  dirty provider while the pane is rendering.
- Replaced the immediate monolithic refresh with a coalescing budgeted render.
  Old frames remain visible while a structural update is applied, then unused
  pooled elements are hidden after the new layout is complete.
- Added keyed in-place presentation updates for stable provider results. If row,
  section and status structure is unchanged, labels, details, progress, states,
  tooltips and alert styling update without rebuilding or resizing the pane.
- Replaced one full QuestieDB quest scan per visited zone with a shared,
  time-sliced area index built in one pass. The index is published atomically so
  a failed cold build cannot expose partial results or strand another provider.
- Moved merchant buyback capture, bag-signature comparison, class/profession
  trainer capture and profession-window recipe capture out of event callbacks
  and into the shared scheduler. Their frequent events now only enqueue and
  coalesce work.
- Removed broad live profession enumeration from the Well Fed provider. Crafted
  food recommendations use the shipped Cooking catalogue plus the durable
  learned-recipe cache populated from the profession window.
- Made the scheduler sleep when all remaining jobs are combat-gated and wake on
  combat exit, preventing a hidden per-frame retry loop.
- Expanded `/at profile report` with budgeted task names and
  `runtime-overrun:<task>` metrics for any individual coroutine resume that
  exceeds the frame slice.

## 0.8.10 - 2026-11-27

- Filtered `UNIT_AURA` deltas against the exact readiness and world-buff spell
  sets. Temporary eating, drinking and unrelated aura instances no longer
  invalidate either provider or render the pane; tracked additions, updates
  and removals still refresh their owner.
- Stopped the secure food button from scheduling a speculative second refresh;
  successful actions already report their authoritative aura and bag changes.
- Changed resting, mounted, presence, life and player-flag events to update the
  compact context text directly instead of rebuilding all tracker rows. This
  removes the full render previously caused when eating or drinking made the
  character sit.
- Added negative caching for food/drink tooltip classification. Drinks and
  other items without a combat-food benefit are excluded from the readiness
  inventory signature after their first evaluation, preventing every consumed
  stack from dirtying readiness.
- Replaced the readiness signature's whole-inventory walk with a per-bag cache.
  `BAG_UPDATE` marks only the changed player bag dirty, and the delayed event
  scans that bag before comparing the compact cached signature.

## 0.8.9 - 2026-11-27

- Fixed lock/unlock marking every provider dirty, immediately rebuilding the
  full tracker and then performing a second queued render. The lock button,
  settings toggle and slash commands now update only the saved lock state,
  icon and hover fade without a provider build or pane render.
- Replaced the generic setting-wide invalidation with explicit scopes. Pure
  interaction settings perform no render, presentation settings reuse cached
  provider results, and feature settings invalidate only their character,
  readiness, world-buff, Legacy, quest, profession, instance or flight owner.
- Changed slider application to invalidate its scoped provider once and use the
  immediate settings render, avoiding a second delayed render.
- Removed unnecessary pane renders from EllesmereUI Unlock Mode position save,
  reset and apply callbacks. A real dynamic-anchor geometry change retains its
  single debounced height recalculation.

## 0.8.8 - 2026-11-27

- Replaced blanket loot invalidation with a compact inventory signature for
  combat food and reagents used by the currently recommended profession route.
  Looting, deleting or moving unrelated items now performs no provider rebuild
  and no tracker render; relevant changes invalidate only the affected provider.
- Removed ordinary bag changes from Quest Progress. Merchant buyback events and
  actual quest-state events remain the authorities for future-material warnings
  and available-quest results.
- Split profession rendering into cached stable rows and one lightweight active
  route. Relevant reagent changes recalculate the route while reusing trainer,
  gathering, gear, worldwide recipe and QuestieDB source results.
- Preserved pending full invalidations when a bag event lands in the same
  coalescing window, so skill-ups, level changes and settings changes cannot be
  accidentally reduced to an inventory-only refresh.
- Made the existing learned-recipe SavedVariables cache authoritative across
  reloads and relogs. Opening or filtering an unchanged profession window no
  longer walks every recipe schematic; a full capture occurs only for a missing,
  version-stale or explicitly dirty cache.
- Marked recipe caches dirty when WoW reports a newly learned spell and switched
  first-time capture to the unfiltered recipe list when that API is available.
  Cache schema v3 performs one intentional migration scan so older snapshots
  potentially created under a profession-window filter are not trusted forever.
- Added versioned persistent signatures to class and profession trainer caches.
  Reopening an unchanged trainer performs only a small service comparison and
  skips tooltip collection, cache replacement, provider invalidation and render.
- Removed duplicate immediate/deferred trainer scans and stopped profession and
  trainer window events from refreshing the tracker when their caches did not change.
- Removed profession-window and unscoped global item-data events from the
  instance provider; its quest and loot caches now respond only to events that
  can actually change instance eligibility, equipment or requested item data.

## 0.8.7 - 2026-11-27

- Stopped failed asynchronous item and spell loads from rebuilding a provider
  and immediately requesting the same unavailable record again. Failures now
  use a five-minute, timer-free retry backoff, removing the approximately
  20-second timeout/retry cadence.
- Filtered bag contents through their instant item class before evaluating
  combat food, so ordinary equipment, quest items and materials can no longer
  generate food-related item-data requests.
- Made worldwide crafted-upgrade scoring cache-only. The catalogue still shows
  attainable recipe opportunities and scores products already known to the
  client, but cannot bulk-request scores of uncached products after reload.

## 0.8.6 - 2026-11-27

- Removed the post-reload QuestieDB item-database worker completely. Recipe
  teaching items now come from a compact, deterministic index generated from
  the WoW: Forever 1.60.1.71139 `ItemEffect` and `ItemXItemEffect` client tables.
- Added build-stamped product level gates from `ItemSparse`, eliminating the
  bulk item-data requests that began when the old source index completed.
- Scoped item- and spell-data completion events to loads explicitly requested
  by Adventure Tracker. Cache traffic from other addons no longer rebuilds
  readiness, professions, class reminders and instance loot, and duplicate
  requests for the same pending record are coalesced.
- Added a reproducible source-index generator and documented the no-worker
  performance boundary. The live QuestieDB overlay still supplies vendor,
  creature-drop, object-loot and quest-reward descriptions for mapped items.

## 0.8.5 - 2026-11-27

- Stopped tracker renders from explicitly reapplying their EllesmereUI dynamic
  anchor after every height calculation. EllesmereUI's registered resize hook
  remains the single anchor authority when the pane actually changes size.
- Made tracker width and height writes idempotent within the same half-unit
  tolerance as EllesmereUI's resize observer, preventing unchanged layouts and
  scale-rounding noise from starting redundant anchor cascades and settle passes.
- Fixed the full-height limiter's center-anchor feedback loop by measuring from
  the frame point that actually owns the pane. Centered panes now calculate one
  stable symmetric limit instead of repeatedly shrinking toward half-height.
- Removed the legacy 10-second whole-pane status refresh. Aura changes remain
  event-driven, while configurable expiration warnings now use exact one-shot
  threshold timers and dynamic target movement gets one debounced layout pass.

## 0.8.4 - 2026-11-27

- Removed the half-second global tracker renders from instance, boss and flight
  timers. Their visible text and progress now update directly once per second
  without rebuilding providers, sections, layout or secure actions.
- Added provider-level dirty-state caching and event-specific invalidation, so
  aura, group, bag, trainer and timed-status changes no longer cause unrelated
  QuestieDB quest providers to run.
- Cached composed zone-quest recommendations by character, area, level and
  quest-state revision. Quest, spell, profession, specialization and reputation
  events invalidate the cache while unrelated renders reuse it.
- Replaced the fixed 250-item-per-frame QuestieDB recipe index with a hard
  0.35 ms idle-frame budget. Indexing pauses during movement, combat, taxi
  travel and boss encounters, and stops entirely when its feature is disabled.
- Added opt-in provider, snapshot, render, quest and recipe-index profiling via
  `/at profile` and `/at profile report`; production logging remains silent.

## 0.8.3 - 2026-11-27

- Added the character level before the compact specialization and class in the
  fixed status row, such as `27 Prot Paladin`.
- Limited Quest Progress and instance-quest suggestions to quests no more than
  five levels above the character, preventing low-minimum but level-60 city
  quests from inflating a leveling character's available count.
- Completed the QuestieDB chain-state checks by honoring active parent quests
  and hiding an earlier chain entry once its successor is active or complete.

## 0.8.2 - 2026-11-27

- Added live `Solo`, `Party` or `Raid` context to the fixed status row and kept
  a specifically selected Tank, Healer or DPS role beside it.
- Kept the per-character Tank, Healer, Physical DPS and Caster DPS selection as
  a separate recommendation input, so joining a group updates the visible
  context without silently changing buff or profession advice. The default
  Solo recommendation profile is omitted while grouped to avoid `Party • Solo`.

## 0.8.1 - 2026-11-27

- Added red, breathing Quest Progress warnings when a newly vendored item is
  still needed by a non-trivial, unaccepted quest in a genuinely visited zone.
- Limited future-material matching to real item objectives, the current
  character's race/class, and quests no more than five levels ahead while
  intentionally allowing later steps in an unfinished chain.
- Made an active warning buy the matching stack back when clicked while the
  merchant still offers it, with the volatile buyback index resolved again at
  click time.
- Added a per-warning X that dismisses the current notification without
  suppressing a later warning if another stack is sold.

## 0.8.0 - 2026-11-27

- Replaced the generic highest-scoring learned-recipe suggestion with a
  permanent profession route that strongly prefers orange/guaranteed crafts,
  calculates an expected craft count and names the skill target to stop at.
- Added a narrow useful-bulk exception for reusable components when the bags
  already support a worthwhile batch, so grinding stones and similar inputs
  are not discarded merely because they have turned yellow or green.
- Added 2,193 attributed Forever profession learn-at, trainer-price, level and
  acquisition facts from the pinned MIT-licensed What's Training? snapshot.
- Replaced profession-trainer scan/setup prompts with a permanent collapsible
  list of currently available unlearned trainer recipes and their total cost.
- Added inventory-aware material goals backed by QuestieDB mob, object, vendor
  and zone relations, plus Mining-aware ore, stone and smelting actions.
- Kept optional TradeSkillMaster pricing with Auctionator fallback as a route
  tie-breaker, without making either addon or an opened profession pane a
  requirement.

## 0.6.0 - 2026-11-27

- Added a OneCast-derived, attributed fishing-threshold table with documented
  Forever measurements separated from Classic baselines.
- Added a current-zone recommendation for effective Fishing skill, including
  the live profession bonus and the remaining gap to the no-getaway threshold.
- Added local, account-wide observation of fishing and skinning loot with
  per-zone item totals and explicit loot-window sample sizes.
- Kept unmeasured fishing thresholds unknown and declined to ship an Everloot
  observation pack while its public bulk corpus remains a pre-launch empty
  snapshot and its live profession pages have no confirmed gathering zones.

## 0.5.0 - 2026-11-27

- Added an attributed, build-stamped catalogue of 2,090 Forever recipes from
  Dwarf Explorer's Bible's MIT-licensed generated data for client build
  1.60.1.71037 plus the documented 70959 hotfix overlay.
- Added a coroutine-batched QuestieDB recipe-item index and runtime vendor,
  appropriate-level mob-drop, object-loot and currently eligible quest-reward
  source overlay without displaying coordinates.
- Added one best attainable unlearned recipe recommendation per profession and
  a per-character expansion row for every additional reasonable worldwide
  option.
- Added unlearned crafted-upgrade scoring against equipped gear and
  cross-profession reagent recommendations when both profession recipe caches
  have been opened.
- Kept unavailable, hidden and unknown-source recipes out of recommendations
  instead of guessing acquisition paths.

## 0.4.0 - 2026-11-27

- Added live Legacy Challenge discovery through the client's
  achievement-to-Legacy-currency relationship, ranked by current zone,
  instance, level, class, professions and existing criteria progress.
- Added a current-zone missing-quest provider backed by QuestieDB. It excludes
  completed, accepted, repeatable, prerequisite-blocked and unverifiable
  quests, and shows only an NPC giver or an item plus its dropping mobs.
- Kept the highest-ranked zone quest visible and put the complete eligible list
  behind a per-character expansion row so large zones do not overwhelm the
  tracker.
- Added automatic TradeSkillMaster price scoring with an Auctionator fallback
  for otherwise comparable profession plans. Recommendations continue normally
  when neither price API has data.
- Added dedicated Quests settings and replaced the Legacy provider placeholder
  text with controls for live contextual challenge recommendations.

## 0.3.20 - 2026-11-27

- Combined specialization and class into one compact context segment, such as
  `Prot Paladin` or `Ret Paladin`.
- Added familiar short names for longer talent trees, including BM, MM, Prot,
  Ret, Disc, Sub, Ele, Enh, Resto, Aff, Demo and Destro.

## 0.3.19 - 2026-11-27

- Fixed the missing specialization in the context row by resolving Forever's
  dominant active talent tree instead of relying on the retail specialization
  globals that do not describe a Forever build.
- Separated the context into explicit Zone, Class, Spec and selected Role
  segments and reused the same spec resolver for preferred class-buff choices.
- Clarified that `Solo` is the character's manually selected activity role and
  does not automatically change on joining a group.

## 0.3.18 - 2026-11-27

- Added a Tracker Text dropdown that aligns the complete fixed status row to
  the left, center or right without changing readiness-icon alignment.

## 0.3.17 - 2026-11-27

- Added Readiness settings for icon size, horizontal and vertical spacing,
  border style and border size.
- Added independent border colors for ready, warning, missing, unavailable,
  unknown and informational icon states.
- Moved readiness count typography into the Readiness page and added stack font
  size, Class/Accent/Custom color, nine-point anchoring and X/Y offsets.
- Centered the icon strip and allowed customized icons to wrap into additional
  rows instead of overflowing the tracker pane.

## 0.3.16 - 2026-11-26

- Simplified the Well-Rested icon badge from `X/3` to the current stack count.
- Kept the title bar when enabled, the status row and the readiness buff row
  visible when the main pane is collapsed, while hiding its recommendation
  sections and entries.

## 0.3.15 - 2026-11-26

- Replaced the five Tracker Text color-mode dropdowns and separate custom-color
  rows with compact, adjacent Class, Accent and Custom color swatches.
- Kept class and accent colors live from EllesmereUI while preserving the
  existing custom colors and alpha picker.

## 0.3.14 - 2026-11-26

- Renamed the tracker section heading from `Legacy` to `Legacy Progress` so its
  purpose is clearer at a glance.

## 0.3.13 - 2026-11-26

- Added reusable nested-row indentation to the tracker renderer.
- Inset expanded class-trainer skills and profession-trainer recipes by 18
  pixels, including their stripe, icon, background and click surface, so they
  read clearly as children of the collapsible summary entry.

## 0.3.12 - 2026-11-26

- Kept the compact status-row text stable while its session or gold hyperlink
  is hovered, preventing once-per-second timer updates from invalidating WoW's
  hyperlink hover and immediately dismissing the tooltip.
- Continued refreshing the active tooltip's session or money details while the
  row is frozen, then caught the visible status text up as soon as the cursor
  actually leaves the hyperlink.

## 0.3.11 - 2026-11-26

- Bundled project-local gold, silver and copper coin textures after confirming
  that both direct MoneyFrame paths and Forever's client coin formatter omit
  the latter two textures inside the tracker status hyperlink.
- Removed the status row's dependency on client coin artwork. The bundled
  textures are reproducibly generated by the included PowerShell asset script
  and carry no external artwork or licensing dependency.

## 0.3.10 - 2026-11-26

- Replaced the tracker's hand-built MoneyFrame texture tags with Forever's
  client-native coin formatter so the silver and copper denomination icons are
  emitted through the same working path used by EllesmereUI bags and loot text.
- Added localized, denomination-colored letter markers as a compatibility
  fallback when the client currency-formatting API is unavailable.

## 0.3.9 - 2026-11-26

- Removed the `Session` prefix from the compact session timer while retaining
  the verbose playtime explanation in its hover tooltip.
- Gave the gold, silver and copper inline textures explicit dimensions so all
  three denomination icons render inside the wrapped, hyperlinked status row.

## 0.3.8 - 2026-11-26

- Added an optional Pane Height Limit with Automatic, Viewport Percent and UI
  Pixels modes, including independent percentage and absolute-value controls.
- Kept custom limits subordinate to the pane's actual anchored viewport span,
  so a requested cap can shorten the pane but can never push it through its
  dynamic anchor or beyond the screen edge.

## 0.3.7 - 2026-11-26

- Made a vertical EllesmereUI dynamic anchor authoritative over the tracker's
  separate growth-direction setting, preventing a tracker anchored beneath the
  Damage Meter from growing upward through its anchor.
- Let dynamically anchored panes use the entire safe span from their fixed edge
  to the viewport even when Full Viewport Height is disabled, removing the
  arbitrary 75% screen-height gap while preserving scrolling and the bottom
  viewport gutter.
- Reapplied size-aware legacy anchors after tracker-height changes so their
  linked edge stays fixed as content appears or collapses.

## 0.3.6 - 2026-11-26

- Added a Main Pane Strata picker with every standard WoW frame-strata level,
  defaulting to Medium to preserve the existing stacking behavior.
- Kept the secure food and class-buff click surfaces on the same selected
  strata as the tracker whenever protected frames can safely be updated.

## 0.3.5 - 2026-11-26

- Fixed class-trainer skill hovers so the scanned ability description is
  prioritized and retained after leaving the trainer, while Blizzard's full
  native trainer tooltip remains available when that trainer is open.
- Moved the session clock into the main status row immediately after Resting,
  removed the leading zero-hour field and moved the verbose character
  `/played` total into the clock's hover tooltip.
- Added carried gold with denomination icons to the status row. Its tooltip
  includes session money changes, the character's lifetime-gold statistic when
  the client exposes it, and known character and Warband balances from
  EllesmereUI's shared gold ledger.
- Added Class, Accent and Custom color modes to context/status text, section
  titles, entry labels, entry details, readiness badges, and both flight-timer
  text fields. The existing title and minimize color modes remain unchanged.

## 0.3.4 - 2026-11-26

- Fixed learned Cooking recipes leaking into Blacksmithing and First Aid
  skill-up recommendations because the scanner used the wrong profession-info
  field and merged new scans into existing recipe caches.
- Versioned and invalidated older learned-recipe caches. Open each crafting
  profession once after updating to rebuild a clean profession-owned snapshot.
- Changed learned-recipe scans to replace the open profession's snapshot rather
  than merging it with stale recipes.

## 0.3.3 - 2026-11-26

- Kept the context/status lines and readiness buff icons fixed at the top of the
  expanded pane while recommendation sections and entries scroll below them.
- Hid the profession trainer-recipe row when the last scan contains no
  currently available unlearned recipes.

## 0.3.2 - 2026-11-26

- Replaced the blocked direct food-use API call with out-of-combat secure item
  actions over both the Well Fed icon and its recommendation row.
- Generalized the existing secure spell overlay so item and spell actions share
  the same combat-safe synchronization and state-driver behavior.
- Added `docs/API_RESTRICTIONS.md` to record protected actions, combat-sensitive
  reads, safe alternatives and the required in-game test checklist.

## 0.3.1 - 2026-11-26

- Added an option that lets the tracker use all safe viewport height available
  from its current fixed edge instead of the normal 75% screen-height limit.
- Added explicit upward or downward pane growth. Down keeps the top edge fixed;
  up keeps the bottom edge fixed, including when the pane is dynamically
  anchored through EllesmereUI unlock mode.

## 0.3.0 - 2026-11-26

- Added a compact flight-master timer inside the tracker with destination,
  elapsed/remaining/total time options and a live progress bar.
- Added an independent rolling-median route history. Adventure Tracker does not
  read or modify the native EllesmereUI or Custom Tweaks flight-timer settings
  and learned times.
- Added independent flight icon, texture, fill mode, background, border, font,
  outline, text-size and text-color controls under Travel & Status.
- Added contextual In Flight, In Combat, Resting, Mounted, instance-type,
  Dead/Ghost and AFK/DND statuses beside the zone and character context.
- Added a second context line with a live current-session duration and the
  character's shared, live `/played` total.
- Extended tracker rows with optional independently styled progress bars and
  per-row typography while preserving the existing global entry appearance.

## 0.2.0 - 2026-11-26

- Added an instance run timer with per-character, per-difficulty personal bests
  recorded only when a final-boss or dungeon-completion signal is detected.
- Added boss encounter timers and per-boss personal bests. Active boss timers
  remain visible even when the general Hide in Combat option is enabled.
- Added an Instances settings group with independent timer, quest and loot
  controls plus compact display limits.
- Added an optional QuestieDB runtime integration for known instance quests
  that are eligible, incomplete and absent from the quest log. It shows only
  the quest giver or starting item and its dropping mobs—never routes, pins,
  coordinates or objectives.
- Added live Encounter Journal suggestions for class/spec-filtered equippable
  drops that improve item level over the relevant equipped slot.
- Preserved the combat-safe aura snapshot while allowing the explicitly marked
  instance timer provider to update during encounters.

## 0.1.22 - 2026-11-26

- Made class-buff readiness icons use the exact spell currently active on the
  player, then the most recently observed choice for that character and role.
- Added Paladin blessing and aura fallbacks tailored to the selected activity
  role, with Holy, Protection and Retribution preferences for Solo mode.
- Added real spell tooltips to class-buff recommendations.
- Added secure out-of-combat self-casting from class-buff icons. The invisible
  secure click surfaces follow tracker movement and scrolling and hide in combat.

## 0.1.21 - 2026-11-26

- Removed duration-only expiring-soon entries from the Missing Buffs section.
- Kept those buffs amber in the readiness icon strip with their remaining time
  available in the icon tooltip.
- Preserved actionable warning rows such as incomplete Well-Rested stacks and
  all genuinely missing or unreadable readiness items.

## 0.1.20 - 2026-11-26

- Added a soft, synchronized yellow or red background pulse to alerted section
  headers and recommendation entries while retaining the existing border glow.
- Kept the attention tint translucent so customized normal and hover entry
  backgrounds remain visible and return unchanged when the alert clears.

## 0.1.19 - 2026-11-26

- Combined the former Window and Appearance tabs into one Tracker settings page.
- Added adjustable pane padding on every side of the tracker contents.
- Added independent normal and hover background colors and alpha for section
  titles and recommendation entries.
- Changed Main Pane Opacity to affect only the pane backdrop instead of fading
  the title, text, section backgrounds and entry backgrounds with the parent.
- Added a tracker font picker and outline control plus independent size and color
  controls for the context line, section titles, entry labels, entry details and
  readiness-icon badges. Larger text now expands its containing rows.

## 0.1.18 - 2026-11-26

- Made the unlocked tracker draggable from its background, context and scroll
  areas, section headers, readiness icons and recommendation rows.
- Kept the lock and overall collapse controls dedicated to their own actions.
- Suppressed a row, icon or section's click action when that same gesture moved
  the tracker, preventing accidental activation after repositioning.

## 0.1.17 - 2026-11-26

- Removed the empty vertical row that remained above the context line when the
  title bar was hidden.
- Kept the overall collapse control aligned with the context line in the newly
  compact hidden-title layout.

## 0.1.16 - 2026-11-26

- Aligned the overall collapse control with the zone, specialization, class and
  role context line when the title bar is hidden.
- Reserved space at the right of that context line so long zone or build names
  cannot overlap the control.

## 0.1.15 - 2026-11-26

- Made every visible tracker section independently collapsible per character,
  using Quest Tracker-style plus and minus headers.
- Added a clipped mouse-wheel scroll viewport when the tracker exceeds its
  screen-relative maximum height.
- Collapsed section headers and the overall collapse control inherit active
  yellow or red breathing alerts so important reminders remain visible.
- Made the unspent-talent reminder breathe yellow continuously until all talent
  points are spent.

## 0.1.14 - 2026-11-26

- Added a yellow breathing border when a collapsed class-trainer list gains
  newly available skills after leveling. Opening the list acknowledges and
  permanently clears that alert for those skills.
- Added red breathing borders for missing long-lived class preparation while a
  non-Solo role is selected, including summarized party-member coverage for
  appropriate party buffs.
- Added a configurable minimum expected duration for role alerts, defaulting to
  five minutes so short-cycle effects such as seals do not nag the player.
- Added a party-buff coverage toggle and live party aura refreshes.

## 0.1.13 - 2026-11-26

- Removed the redundant Unlock Mode button from the tracker Window settings.
- Expanded the context line to show zone, specialization, class and selected
  activity role.
- Added Custom, Class Color and Accent Color choices for the shared title and
  collapse-glyph color.
- Kept the collapse control visible in a compact pane row when the title bar is
  hidden, and allowed the tracker to remain collapsed in that appearance mode.

## 0.1.12 - 2026-11-26

- Added per-profession trainer scans for currently available unlearned recipes
  and profession abilities, with individual prices and a total training cost.
- Added a compact, per-character disclosure row to every supported profession;
  click it to expand or collapse that profession's trainer offerings.
- Profession-rank services remain in the existing rank guidance instead of
  being duplicated in the recipe list.
- Added live trainer-service tooltips with cached details after leaving the
  trainer, matching the class-training presentation.

## 0.1.11 - 2026-11-26

- Made the available class-trainer skill list collapsible by clicking its total
  summary row.
- The summary and total cost remain visible while the individual skills are
  collapsed, and expansion state is remembered separately for each character.
- New characters start with the individual list collapsed to keep the tracker
  compact.
- Hovering an expanded untrained skill now shows its real trainer tooltip when
  available, with cached skill details after leaving the trainer, rather than
  repeating the training cost already printed on the row.

## 0.1.10 - 2026-11-26

- Fixed the Blizzard unspent-talent notification remaining visible on Forever's
  current HelpTip-based microbutton UI.
- The suppression now hides the active Player Spells HelpTip and stops its
  pulsing button while matching only the unspent-talent message; unrelated
  Player Spells and microbutton notifications remain available.
- Retained fallbacks for older named talent-alert frames.

## 0.1.9 - 2026-11-26

- Kept the faction Rend world buff visible when missing: Alliance characters
  see Might of Stormwind and Horde characters see Warchief's Blessing.
- Replaced the terse source text with a direct hint naming the turn-in NPC and
  the towns where the character can wait for the buff.
- Other missing world buffs remain optional to avoid filling the tracker with
  unrelated acquisition goals.

## 0.1.8 - 2026-11-26

- Made owned-food recommendations clickable: clicking the Well Fed icon or row
  consumes the exact recommended food through WoW's normal item-use action.
- Crafted-but-not-owned recommendations remain informational, and combat or a
  food item that has left the bags fails safely without substituting another.

## 0.1.7 - 2026-11-26

- Added a Character summary of every skill currently available from the last
  class trainer visited, with individual prices and the total cost to learn all.
- Class-training data is kept per character, refreshes as skills are learned
  and asks for a new trainer scan after the character levels.
- Profession trainers and unavailable future skills are excluded from the
  Character training list and cost total.

## 0.1.6 - 2026-11-26

- Moved crafting-skill Legacy checkpoints into the Legacy section and rewrote
  them as explicit goals such as 'Raise Blacksmithing to 150'.
- Reorganized profession tracking into one section per profession, with the
  current/maximum skill in its heading and local resource advice in that same
  section.
- Replaced cap countdowns with the next trainable profession rank, the remaining
  skill-ups and a trainer, book or quest destination.
- Added learned-recipe caching and ranking for a dependable next skill-up,
  including Mining-to-Blacksmithing ore, bar and stone guidance that favors
  resources available in the current zone.
- Added class-usable crafted-gear recommendations that prefer an item-level
  upgrade over currently equipped gear.
- Renamed the readiness section to 'Missing Buffs' and added the exact number of
  unspent class, specialization and hero talent points to its reminder.

## 0.1.5 - 2026-11-26

- Added full tracker-window appearance controls for background color and alpha,
  border style, size, color and alpha, plus title-bar mode, height, color,
  title visibility, alignment, separator and text color.
- Replaced the boxed minimize control with the Quest Tracker's unboxed `+` / `-`
  treatment and replaced the text lock control with the Damage Meter's
  hover-faded lock icon behavior.
- Registered Adventure Tracker with EllesmereUI Unlock Mode for precise
  placement, width adjustment and anchor relationships.
- Added an actionable unspent class/hero talent reminder and an option to hide
  only Blizzard's matching callout to the hidden Player Spells microbutton.

## 0.1.4 - 2026-11-26

- Added Mining, Herbalism, Skinning and Fishing skill rows alongside crafting
  profession progress.
- Fixed Fishing being skipped when `GetProfessions()` contains an empty
  Archaeology slot.
- Added coordinate-free herb, ore and fishing-pool summaries generated from a
  pinned Forever Nodes snapshot. Duskwood now lists its vein types from most to
  least known locations.
- Changed a missing Well Fed row to recommend the strongest role-appropriate
  combat food in the character's bags, otherwise the strongest supported
  learned Cooking recipe.
- Added third-party notices and a reproducible Node.js gathering-data generator.

## 0.1.3 - 2026-11-26

- Fixed active buffs and other readiness checks briefly turning red when combat
  restrictions made their live values unreadable.
- The tracker now retains its last verified out-of-combat snapshot throughout
  combat and performs a live refresh after combat ends.

## 0.1.2 - 2026-11-26

- Defined the zone gathering experience: herbs and ore ranked by known node
  coverage, observed skinning materials, fish availability and recommended
  effective Fishing skill.
- Selected licensed upstream sources and documented the attribution,
  provenance, confidence and generated-data requirements.
- Kept coordinates and route guidance out of Adventure Tracker; source node
  data is reduced to zone-level summaries.

## 0.1.1 - 2026-11-26

- Removed the player-facing Legacy development placeholder. The section now stays
  hidden unless it has real information to show.
- Added a researched implementation plan for contextual Legacy, missing-quest,
  recipe, profession-synergy and crafted-gear recommendations.

## 0.1.0 - 2026-11-26

- Added the Adventure Tracker sidebar section with Tracker, Readiness, Legacy
  and Professions submenu groups.
- Added the first floating tracker window with drag, lock, collapse, scaling,
  opacity and visibility controls.
- Added live readiness checks for Camp Benefits, Cozy Sleeping Bag stacks,
  food, common class preparation and Rogue/Shaman weapon enhancements.
- Added initial camp-to-class-buff equivalence handling.
- Added per-character activity roles.
- Added a separate World Buffs submenu and provider with active durations,
  opt-in missing-buff sources and current-zone filtering.
- Added unspent Legacy point reminders and the current-zone Legacy provider
  boundary.
- Added profession Legacy checkpoints, skill-cap reminders and gathering
  context.
