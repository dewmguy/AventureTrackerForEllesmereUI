# Data Sources and Licensing

Date: 2026-12-12

This document records which external resources Adventure Tracker may use and
how. It is an engineering policy and inventory. Version 0.7.0 ships a
coordinate-free Forever Nodes aggregate, Cooking recipe/output discovery seeds,
an attributed build-stamped recipe catalogue, a static Forever class-training
catalogue, OneCast-derived Fishing thresholds and an attributed Librarian
book-location snapshot; retained notices are in the root
`THIRD_PARTY_NOTICES.md`.

## Rules

- Publicly visible is not the same as reusable. Import only material with an
  explicit licence or a documented API permission.
- Pin every generated pack to an upstream commit, release or snapshot date and
  record the WoW Forever client build it targets.
- Preserve copyright, licence and attribution notices in the generated file and
  in a future root `THIRD_PARTY_NOTICES.md` before the first data pack ships.
- Keep differently licensed data in separate generated files. In particular,
  do not merge CC BY-SA observations into MIT-derived tables or Blizzard
  game-file extracts.
- Generate compact facts needed by the tracker. Do not vendor complete upstream
  databases when an aggregate or optional runtime adapter is sufficient.
- Never ship player/install pseudonyms, API keys or scraped website content.
  Ship coordinates only when location is the feature itself and the reusable
  source's license and provenance are retained.
- Treat missing data as Unknown, not zero. Ship sample sizes and confidence with
  every observed rate or ordering.

## Accepted sources

### Forever Nodes

- Source: <https://github.com/LvcidLabs/ForeverNodes>
- Declared licence: MIT, copyright 2026 Lvcid.
- Upstream credit: its node data and icons are based on GatherLite by Wuild,
  also under an MIT notice retained in `CREDITS.txt`.
- Intended use: build-time aggregation of herb, ore and fishing-pool node types,
  required skill and unique known-position counts by zone.
- Included beginning in 0.1.4 as `Data/GatheringCatalog.lua`, pinned to revision
  `60d61b4f477a23d02d9707399fe8f1a7d2525d10`.
- Boundary: no coordinates, pins or routes are shipped or shown. The upstream
  file says its converted database originated as a Wowhead import, so only the
  minimal zone aggregate is selected and the provenance is disclosed.
- Required notices: Forever Nodes MIT text and the retained GatherLite MIT text.

### OneCast

- Source: <https://github.com/rynmon/OneCast>
- Declared licence: MIT on the project's CurseForge licence page.
- Intended use: zone Fishing skill baselines and clearly separated
  player-confirmed Forever overrides from `ZoneLevels.lua` and `ZoneNames.lua`.
- Included beginning in 0.6.0 as `Data/FishingLevels.lua`, pinned to revision
  `2f4a6b02e25ef5f4ab025a14b09f48c352948c3a`.
- Boundary: do not import `FishData.lua` zone ordering. Its own header documents
  mixed Wowhead, Classic database and player-report provenance.
- Required notice: credit OneCast/rynmon and link the MIT declaration. Preserve
  its documented attribution to the Classic databases behind baseline values.

### Fishing locations for Cooking

The suggestions in `Data/FishingLevels.lua` use raw ingredient IDs from the
bundled recipe catalogue. Each pin references a named landmark in the existing
OpenMap-derived exploration table below. A pin identifies the fishing area.
School positions vary. Waters without a suitable landmark get a name only.

Research checked December 20, 2026 included the
[Forever Fishing Co. zone guides](https://foreverfishing.co/fishing/stranglethorn-vale/),
the [WoW Forever fishing guide](https://www.icy-veins.com/wow-forever/fishing/),
and [WoW Camp's Whimsyfin notes](https://wowcamp.fun/en/guides/fishing/).
The suggestions are hand-selected. No guide text, catch rates, or external
coordinate tables were imported. Skill estimates use the existing zone and
subzone thresholds above.

### Raid entry

The Forever raid rules follow [Blizzard's raid overview](https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement)
and the guides to [Onyxia's Lair](https://www.wowhead.com/forever/guide/raids/onyxias-lair-attunement-guide),
[Hyjal Summit](https://www.wowhead.com/forever/guide/raids/hyjal-summit-overview)
and [The Barrow Deeps](https://www.wowhead.com/forever/guide/raids/barrow-deeps-overview).
The [Brooch of the Wardens](https://www.wowhead.com/forever/news/how-to-open-the-locked-doors-in-barrow-deeps-to-fight-final-raid-bosses-384168)
opens an inner door for the group. QuestieDB supplies prerequisites at
runtime for the Drakefire Amulet reward quests (6502 Alliance, 6602 Horde).
The client supplies the character's quest log, completion and item counts
for item 16309. A raid flag alone establishes no entry requirement.

### Quest Progress dungeon levels

Group Finder supplies suggested levels through `C_LFGList.GetActivityInfoTable`.
QuestieDB's `instanceIdToAreaId` connects each activity's instance map ID
to its dungeon. The tracker caches the resulting ranges and combines wings
under one dungeon. It never uses a prerequisite quest or an entrance zone
to estimate a dungeon's level.

The fallback ranges in `DungeonPlans.lua` cover 28 groups. They were checked
against [Blizzard's Forever dungeon guide](https://news.blizzard.com/en-gb/article/24301455/explore-the-new-dungeons-of-world-of-warcraft-forever)
and [Wowhead's dungeon overview](https://www.wowhead.com/forever/guide/dungeons-overview-locations-details).
Scarlet Monastery, Maraudon and Blackrock Spire retain their full level spans
when Group Finder lists only some wings.

### Quest Progress zone levels

`Data/Exploration.lua` includes 42 recommended ranges keyed by UI map ID from
[OpenMap's Forever level table](https://github.com/openmap-world/openmap/blob/cb40f458f81d3bf12d868185f23fa854596e1b80/OpenMap/Data/Forever/Levels.lua)
under the MIT license in `Data/LICENSE-OpenMap.txt`. Additional recommendations
cover [Mount Hyjal](https://www.wowhead.com/forever/guide/zones-maps-locations-rewards)
(map 2482, levels 55–60) and [Shen'dralas](https://azeroth.wiki/forever/map/shen-dralas)
(map 2652, levels 35–45). For other areas, use a positive range from
`C_Map.GetMapLevels` when available. Otherwise the summary explicitly labels
the levels of the quests that passed the player's filters and display limit.

### Explore Azeroth

The [Explorer reward](https://www.wowhead.com/forever/achievement=62382/explorer)
requires [Explore Azeroth](https://www.wowhead.com/forever/achievement=62053/explore-azeroth)
on one character. The live character's achievement criteria determine
completion. The catalogue supplies map IDs, names and discovery points.

To update `Data/Exploration.lua`, follow the two continent criteria from
achievement 62053 in the Forever client's `Achievement`, `CriteriaTree` and
`Criteria` tables. Resolve each zone's type 43 criteria to `WorldMapOverlay`.
Use the zone and parent continent from `UiMap`. Build 1.60.1.71542 contains
23 Eastern Kingdoms zones and 20 Kalimdor zones with 549 required overlays.

Match each overlay to [OpenMap's exploration data](https://github.com/openmap-world/openmap/blob/cb40f458f81d3bf12d868185f23fa854596e1b80/OpenMap/Data/Forever/Explore.lua)
using the zone achievement, texture width, height, offsets and area IDs.
Convert the normalized x and y to zone percentages. All 548 outdoor pins
passed a check against the corresponding discovery outlines. For Undercity,
the only indoor record, use the [Forever exploration guide](https://www.wowhead.com/forever/guide/explore-azeroth-legacy-challenge-coordinates-and-tomtom-commands-wow-forever-35397)
point at 61.9, 72.3 in Tirisfal Glades. Retain the OpenMap MIT notice and
license in `THIRD_PARTY_NOTICES.md` and `Data/LICENSE-OpenMap.txt`.

### Librarian

- Source: <https://github.com/thoriphes/Librarian>
- Declared licence: MIT, copyright 2026 Nacho Roca (thoriphes).
- Intended use: the Forever library-book item IDs, donation quest IDs, tiers,
  zones, coordinates and concise location metadata needed for direct map pins.
- Included beginning in 0.9.107 as `Data/LibraryBooks.lua`, pinned to upstream
  blob `d69cc944d2589c524290048c2b395e68d4aaea01`.
- In 0.9.114 we checked all 40 pickups for the 39 tracked books, including
  both copies of Rumi. We compared the installed QuestieDB object locations
  with [Talents Forever](https://talentsforever.com/library-books),
  [Method](https://www.method.gg/wow-forever/wow-forever-all-library-books-locations-and-rewards)
  and [Wowhead Forever](https://www.wowhead.com/forever/guide/library-book-locations-and-rewards).
  These checks are offline. Keep the zone coordinates of the collectible in
  `spot.map`, `spot.x` and `spot.y` for pins and proximity. Reserve
  `spot.interior` for the same pickup on a different map.
  - [Secrets of the Dreamers](https://www.wowhead.com/forever/object=409692/scrolls)
    is at 49.30, 33.04 in the Barrens and 52.83, 54.70 on the cave map.
    The 46.0, 36.5 waypoint leads to the cave mouth.
  - For [Magma or Lava?](https://www.wowhead.com/forever/item=228133/magma-or-lava)
    use the [reported pickup](https://www.almostgaming.com/forever/library-books-guide/)
    just inside the Grinding Quarry. The point near Lothos Riftwaker and
    the altar for Stonewrought Design are both earlier stops on the way.
- Boundary: the tracker excludes the source record explicitly marked
  unavailable in Forever, does not expose upstream research/debug notes, and
  performs no QuestieDB lookup for books. The source catalogue credits Forever
  Changes, Wowhead Forever and Zockify for the underlying factual research.
- Required notice: retain Nacho Roca's MIT text in
  `Data/LICENSE-Librarian.txt` and the attribution in
  `THIRD_PARTY_NOTICES.md`.

### Everloot observed data

- Source and author guidance: <https://everloot.app/docs/addon-authors>
- Licence: CC BY-SA 4.0, credited to Everloot contributors.
- Intended use: build-time aggregation of observed fishing catches, gathering
  loot and skinning loot. Only records with a stated source kind are eligible.
- Required credit: `Data from Everloot (https://everloot.app), CC BY-SA 4.0.`
- Packaging: a separate `Data/ObservedGathering.lua` pack under CC BY-SA 4.0,
  stamped with `dataAsOf`, window/catch counts and distinct-install counts.
- Privacy and quality: discard install pseudonyms after counting them; require
  agreement from at least three installs for a confirmed fact; never turn an
  absent record into a measured zero.
- Deferred in 0.6.0: the public bulk `corpus.ndjson` pointer still names a
  pre-launch empty snapshot from 2026-10-19, while the live anonymous corpus is
  larger than the no-key paging allowance. Everloot's current profession pages
  also report no confirmed leather, herb or ore zones. Adventure Tracker ships
  no Everloot-derived observation pack until a complete, reproducible snapshot
  can satisfy the rules above.

### QuestieDB

- Source: <https://github.com/Questie/QuestieDB>
- Intended use: optional runtime data provider through its public API for quest,
  NPC, item, vendor and drop relationships.
- Boundary: do not copy its database into this repository. Do not expose its
  coordinates, routes or map pins through Adventure Tracker.
- Implemented in 0.2.0 for instance quests. The adapter reads only quest
  eligibility, chain prerequisites, quest names, NPC names, starting items and
  item-to-mob drop relationships. QuestieDB remains an optional dependency.
- Extended in 0.4.0 and 0.5.0 for current-zone quest eligibility and runtime
  recipe-item vendor, mob-drop, object-loot and quest-reward relationships.
  Beginning in 0.8.6, recipe teaching items are selected by a generated
  Blizzard client-data index, so QuestieDB is queried only for acquisition
  relationships of relevant items and is never swept at runtime.
- Extended in 0.7.0 for character-visited zone summaries and player-level
  aggregate XP from QuestieDB's public QuestXP support table. Coin rewards are
  read from the live client API by quest ID and are not copied from QuestieDB.
- Extended in 0.8.1 to relate newly vendored items to actual item objectives
  for meaningful, unaccepted quests in zones the character has visited. The
  addon stores only the resulting per-character warning state.
- QuestieDB does not expose a general player-availability field. In 0.9.4 the
  shared eligibility adapter additionally mirrors Questie's own non-SoD
  blacklist for Duskwood Mission I–XVIII, which otherwise appear as ordinary
  available quests in QuestieDB's Forever artifact.
- In 0.9.7 the adapter also excludes Of Mice and Milk (93928). QuestieDB still
  presents the beta starter and turn-in as normal live data, while All The
  Things classifies the quest as removed before Forever launched.
- Beginning in 0.9.31, QuestieDB's public holiday and recurring-event sort
  categories are checked against WoW's live calendar. Event-only quests are
  hidden outside their event; ambiguous generic Seasonal records remain hidden
  unless their own name identifies a currently active event. No calendar dates
  or copied QuestieDB quest records are stored by Adventure Tracker.
- Beginning in 0.9.33, QuestieDB's public Battlegrounds sort and battleground
  area classifications place eligible PvP quests in one zone-independent
  tracker group. The IDs are classified during the existing starter-location
  index pass, and no QuestieDB quest records are copied or persisted.

### What's Training?

- Source: <https://github.com/fusionpit/WhatsTraining>
- Declared licence: MIT, copyright 2019.
- Intended use: a static class-trainer spell, level, prerequisite and base-cost
  catalogue so Adventure Tracker never asks the player to visit a trainer just
  to populate addon data.
- Included beginning in 0.7.0 as `Data/ClassTraining/`, and beginning in 0.8.0
  as the compact `Data/ProfessionTraining.lua`, pinned to revision
  `59763c2105428ccf99926919824c23d850bfbaa4`.
- Boundary: Adventure Tracker imports the nine Forever class tables plus
  profession spell IDs, learn-at skill, output item, acquisition kind, base
  trainer cost and level gate. It does not copy What's Training's interface,
  navigation, route planner, weapon-master data, saved variables or
  ignored-spell system. Live trainer reads remain a quiet refinement.
- When updating Cooking, check the [individual teachers](https://github.com/fusionpit/WhatsTraining/blob/72ded5098ac2d30ae10ceeb292dd87465bd94e7c/WhatsTraining_RecipeSources/Camelot/Cooking.lua).
  Two lessons at 175 skill belong outside the ordinary trainer list.
  [Henry Stern](https://www.wowhead.com/forever/spell=13028/goldthorn-tea)
  teaches Goldthorn Tea inside Razorfen Downs.
  [Slagg](https://www.foreverwiki.net/w/Slagg/) teaches Barbecued Buzzard Wing
  to Horde cooks. Keep [recipe item 4609](https://www.wowhead.com/forever/item=4609/recipe-barbecued-buzzard-wing)
  linked to spell 4094 for the vendor and quest options.
- Required notice: the What's Training MIT text in
  `THIRD_PARTY_NOTICES.md` and an attribution header on every imported table.

### Dwarf Explorer's Bible

- Source: <https://github.com/masterred92/DwarfExplorersBible>
- Declared licence: MIT, copyright 2026 Kenny (masterred92).
- Intended use: generated Forever recipe products, spell IDs, profession
  associations, skill thresholds and reagent quantities.
- Included beginning in 0.5.0 as `Data/RecipeCatalog.lua`, pinned to upstream
  blob `a6d5d40fd4b5cf61a7d2d857acbf34c7e06989d1`.
- Snapshot: WoW Forever 1.60.1.71037 client tables with the upstream project's
  documented 70959 server-hotfix overlay.
- Boundary: Adventure Tracker imports the compact generated facts, not the
  upstream UI, price cache, loot history or player observations. Acquisition
  sources remain a live QuestieDB overlay.
- Required notice: Kenny's MIT copyright and licence text.

### Blizzard client data

- Source: the installed WoW Forever client and documented in-game APIs.
- Intended use: live character state and build-stamped recipe/item facts.
- Version 0.2.0 also uses Encounter Journal class/spec loot filters, encounter
  names and item IDs at runtime, then compares live item levels with equipped
  slots. No Encounter Journal database is copied into the addon.
- Version 0.3.0 reads EllesmereUI Forever Essentials' already-loaded TaxiPath
  distance table at runtime for a simplified in-tracker flight estimate. Its
  measured route history and every appearance setting are stored separately in
  Adventure Tracker and do not modify the native or Custom Tweaks flight timer.
- Version 0.8.6 generates `Data/RecipeSourceIndex.lua` from the WoW: Forever
  1.60.1.71139 `ItemEffect`, `ItemXItemEffect` and `ItemSparse` client tables.
  The compact pack maps known catalogue spells to teaching items and records
  product level gates; it contains no QuestieDB records or map data.
- Boundary: Blizzard game data is not relicensed as Adventure Tracker content.
  Generated files identify the client build and retain the appropriate Blizzard
  ownership notice.

## Rejected or deferred sources

- All Rights Reserved addons are not copied. They may be studied only as product
  overlap when ordinary use permits it.
- Wowhead pages are not bulk scraped or repackaged. A compatible open-source
  project having once imported Wowhead does not erase that provenance.
- Repositories without a clear licence are not copied.
- GatherMate2 Data and similar large databases remain deferred until the exact
  dataset licence and upstream provenance are verified.

## Generated-pack checklist

Before committing a generated pack:

1. Record upstream URL, revision, snapshot time and Forever client build.
2. Record the generator revision and deterministic command.
3. Include the exact required credit and licence identifier in the file header.
4. Store source/confidence/sample-size fields beside each aggregate.
5. Confirm the output contains no coordinates, routes, pseudonyms or credentials.
6. Add or update root `THIRD_PARTY_NOTICES.md`.
7. Run fixture tests for Unknown values, ordering ties and stale snapshots.
