-- Direct materials for the outstanding crafts on one hovered profession quest.
local _, ns = ...

-- QuestieDB's item counts can be zero even on verified turn-ins.
function ns.GetSmithingTooltipObjectives(questID)
    local quest = ns.GetSmithingQuestInfo(questID)
    -- The assembled book is consumed when starting the quest.
    if not quest or quest.book then return end
    local source = quest[4]
    local items = {}
    for i = 1, #source, 2 do
        local id = source[i]
        local name = ns.SmithingQuestItems[id] or ns.RecipeCatalogData.names[id]
        items[#items + 1] = { id = id, name = name, required = source[i+1] }
    end
    return items
end

local function QuestProfession(id)
    if ns.GetSmithingQuestInfo(id) then return 164 end
    local data = ns.QuestData
    local quests = data and data.GetEntities and data.GetEntities()
    if not quests then return end
    local pair = data.Value(quests, "requiredSkill", id)
    local skill = tonumber(type(pair) == "table" and pair[1] or pair)
    if skill and skill > 0 then return skill end
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum
    local sort = tonumber(data.Value(quests, "zoneOrSort", id))
    if sort and sort < 0 and enums and enums.sortKeys then
        for key, line in pairs(enums.professionKeys or {}) do
            if tonumber(enums.sortKeys[key]) == sort then return tonumber(line) end
        end
    end
end
-- GetItemCount can include gear worn by the character. Never present worn
-- items as spare turn-ins or look through equipment during restricted states.
function ns.QuestBagItemCount(id)
    local api = C_Item and C_Item.GetItemCount or GetItemCount
    if not api then return nil end
    local ok, count = pcall(api, id, false)
    if not ok or (issecretvalue and issecretvalue(count)) then return nil end
    count = tonumber(count)
    if not count or count < 0 then return nil end
    if count == 0 then return 0 end
    local equipped = C_Item and C_Item.IsEquippedItem or IsEquippedItem
    local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if equipped then
        local valid, worn = pcall(equipped, id)
        if not valid or (issecretvalue and issecretvalue(worn)) then return nil end
        if not worn then return count end
    elseif instant then
        local valid, _, _, _, slot = pcall(instant, id)
        if not valid or (issecretvalue and issecretvalue(slot)) then return nil end
        if not slot or slot == "" or slot == "INVTYPE_NON_EQUIP_IGNORE" then return count end
    else
        return count
    end
    if not GetInventoryItemID or (ns.IsCombatRestricted and ns.IsCombatRestricted()) then return nil end
    for slot = 1, 19 do
        local valid, worn = pcall(GetInventoryItemID, "player", slot)
        if not valid or (issecretvalue and issecretvalue(worn)) then return nil end
        if worn == id then count = count - 1 end
    end
    return math.max(0, count)
end

function ns.GetQuestTooltipMaterials(questID, items)
    if not items or #items == 0 or not ns.RecipeCatalogData then return end
    local skill = QuestProfession(tonumber(questID))
    if not skill then return end
    local cache = ns.GetProfessionRecipeCache and ns.GetProfessionRecipeCache(skill)
    local learned = cache and cache.recipes or {}
    local results, totals, reserved = {}, {}, {}
    for _, item in ipairs(items) do
        local id, required, owned = tonumber(item.id), tonumber(item.required), tonumber(item.owned)
        if not id or not required or required <= 0 or not owned or reserved[id] then return end
        reserved[id] = required
        if owned < required then
            local recipe = ns.GetSingleProductRecipe(id, skill)
            if recipe then
                local crafts = math.ceil((required - owned) / recipe.minimum)
                local saved = learned[tostring(recipe.spellID)] or learned[recipe.spellID]
                local parts = recipe.reagents
                if saved and saved.resultItemID == id and type(saved.reagents) == "table"
                    and #saved.reagents > 0 then parts = saved.reagents end
                for _, part in ipairs(parts) do
                    local material, quantity = tonumber(part.itemID), tonumber(part.quantity)
                    if not material or not quantity or quantity <= 0 then return end
                    local row = totals[material]
                    if not row then
                        local name = ns.RecipeCatalogData.names[material] or part.name
                        if not name then return end
                        row = { id = material, name = name, required = 0 }
                        totals[material] = row
                        results[#results + 1] = row
                    end
                    row.required = row.required + crafts * quantity
                end
            end
        end
    end
    if #results == 0 then return end
    for _, row in ipairs(results) do
        local count = ns.QuestBagItemCount(row.id)
        if not count then return end
        row.owned = math.max(0, count - (reserved[row.id] or 0))
    end
    return results
end
