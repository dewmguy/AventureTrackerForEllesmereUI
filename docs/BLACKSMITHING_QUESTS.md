# Blacksmithing quest supplies

Open **Blacksmithing → Quest supplies**. The checklist appears by default. You can turn it off under **Professions → Progress**.

- **Active quests** come first. Expand one to see each turn-in, then expand a craft to see the materials for the remaining copies. A finished item in your bank reduces the crafting count and shows a withdrawal reminder. Equipped gear stays out of the calculation.
- **Materials to keep** combines all active and planned turn-ins. The row shows the total required, how much is needed now and later, and your bag and bank counts. A shortage is what you still need after both counts. Bars are listed as bars. Grinding stones also show the raw stone needed for any missing copies.
- **Plans to learn** marks each missing recipe by the quest that needs it. A locked recipe shows its requirement even if you already have the quest. For example, [The Way of the Weaponsmith](https://www.wowhead.com/forever/quest=5284) starts at 200 Blacksmithing, while [Big Black Mace](https://www.wowhead.com/forever/spell=10001/big-black-mace) is listed at 205. A skill requirement recorded from your trainer takes priority. Click a vendor with coordinates to pin it.
- **Upcoming quests** includes unfinished turn-ins even before their skill and quest prerequisites are met. Right-click a quest to include or exclude its supplies. Your choices are saved per character. Expand an excluded quest to preview it on its own.

Both specialization choices start outside the totals. Right-click one to include it. An accepted or completed specialization quest or a learned specialization takes priority over your selection. Weapon specializations use the same rule. Accepting a quest always puts it ahead of future goals.

The checklist reserves items only for the calculation. It never moves items or prevents you from using them. If you have 50 Mithril Bars and two quests need 40 each, the first gets 40 and the second gets 10. The combined shortage is 30. Only items WoW reports for your current character count. If bank information is missing, visit the bank to refresh it.

## Ore for Blacksmithing quests

If you also have Mining, expand **Mining → Ore for Blacksmithing quests** to see how much of each ore you still need. The list splits shortages between active and planned quests. It counts finished crafts, bars and ore in your bags and bank, including Iron Bars you can smelt into Steel. Each Bronze smelt supplies two bars. Coal, stone and other materials stay in the Blacksmithing checklist.

The list covers future smelts even before you train them. It disappears when all the ore is covered. If **Gather for Blacksmithing** points to a quest craft, its ore is already included in the quest total.

## Leveling while you craft

With **Skill-up and Gathering Plan** and **Blacksmithing Quest Supplies** enabled, the tracker favors needed items and components among crafts of the same difficulty. Active quests come first, then planned quests. If a trainer can teach you the recipe, the recommendation starts with learning it.

The recommendation shows one batch for one quest. If you need two maces and have one in the bank, the tracker suggests making one. The materials and paired Mining goal follow that batch. Once the turn-in is covered, the tracker moves on to another useful craft or resumes the usual leveling plan.

## Data and verification

The checklist covers 35 Blacksmithing turn-ins or book starts across both factions. Dialogue steps and quests without supplies are omitted. The tracker reads completion and log status through the same adapter as Quest Progress. Planning ahead leaves quest eligibility unchanged.

- Quest IDs, item IDs, faction and skill requirements were checked against the installed QuestieDB Forever 1.1.7 records. Counts use the objective text where the structured count is zero. A matching live quest objective takes priority. The checklist groups duplicate quest IDs under one turn-in.
- Recipe reagents come from a matching character schematic when available, with the addon's existing [Forever recipe and training sources](../THIRD_PARTY_NOTICES.md) as fallback.
- The [Mithril Order chain](https://www.wowhead.com/forever/quest=2760), [Armorsmith](https://www.wowhead.com/forever/quest=5283) and [Weaponsmith](https://www.wowhead.com/forever/quest=5284) chains supply the main crafting goals. Galvan's [pants](https://www.wowhead.com/forever/quest=2761), [gloves](https://www.wowhead.com/forever/quest=2762) and [shoulders](https://www.wowhead.com/forever/quest=2763) lead to Trenton's [helm](https://www.wowhead.com/forever/quest=2771), [boots](https://www.wowhead.com/forever/quest=2772) and [breastplate](https://www.wowhead.com/forever/quest=2773).
- Imperial Plate pre-quest quantities follow Wowhead's Forever entries for the [belt](https://www.wowhead.com/forever/quest=7653), [boots](https://www.wowhead.com/forever/quest=7654), [bracer](https://www.wowhead.com/forever/quest=7655), [chest](https://www.wowhead.com/forever/quest=7656), [helm](https://www.wowhead.com/forever/quest=7657), [leggings](https://www.wowhead.com/forever/quest=7658) and [shoulders](https://www.wowhead.com/forever/quest=7659). Some guides list lower quantities. Check live counts if a future build changes the cost.
- [Enchanted Thorium Platemail](https://www.wowhead.com/forever/item=18771) uses the corresponding volume's two halves until the book has been assembled or its quest accepted.

Run `lua tools/test_smithing_quests.lua` from the addon directory for the offline checks.
