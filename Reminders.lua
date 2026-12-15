-------------------------------------------------------------------------------
-- Adventure Tracker: character reminders that replace hidden microbar alerts.
-------------------------------------------------------------------------------
local _, ns = ...
local CLASS_TRAINER_CACHE_VERSION = 1

local function IsSecret(value)
    return _G.issecretvalue and _G.issecretvalue(value)
end

-- Forever shares one pool across the three talent groups of the active build.
-- Exclude staged changes so a preview or a cancelled edit cannot clear the reminder.
local function ActiveTalentPoints()
    local configID = C_ClassTalents.GetActiveConfigID()
    if IsSecret(configID) or not configID then return end
    local config = C_Traits.GetConfigInfo(configID)
    local treeID = config and config.treeIDs and config.treeIDs[1]
    if IsSecret(treeID) or not treeID then return end
    local pools = C_Traits.GetTreeCurrencyInfo(configID, treeID, true)
    if not pools or not pools[1] or pools[2] then return end
    local points = pools[1].quantity
    if not IsSecret(points) and type(points) == "number" then return math.max(0, points) end
end

local function UnspentTalents()
    if not (C_SpecializationInfo and C_SpecializationInfo.CanPlayerUseTalentUI
        and C_ClassTalents) then return 0 end
    local ok, available = pcall(C_SpecializationInfo.CanPlayerUseTalentUI)
    if not ok or IsSecret(available) or not available then return 0 end
    if C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo
        and C_Traits.GetTreeCurrencyInfo then
        local read, points = pcall(ActiveTalentPoints)
        if read and points ~= nil then return points end
    end

    -- During login or a build switch the tree can be temporarily unavailable.
    -- A notification flag alone is insufficient to show a numbered reminder.
    local count = 0
    if C_ClassTalents.HasUnspentTalentPoints then
        local read, hasPoints, class, spec = pcall(C_ClassTalents.HasUnspentTalentPoints)
        if read and not IsSecret(hasPoints) and hasPoints == true
            and not IsSecret(class) and not IsSecret(spec) then
            count = math.max(0, tonumber(class) or 0) + math.max(0, tonumber(spec) or 0)
        end
    end
    if C_ClassTalents.HasUnspentHeroTalentPoints then
        local read, hasPoints, hero = pcall(C_ClassTalents.HasUnspentHeroTalentPoints)
        if read and not IsSecret(hasPoints) and hasPoints == true and not IsSecret(hero) then
            count = count + math.max(0, tonumber(hero) or 0)
        end
    end
    return count
end

local function OpenTalents()
    if InCombatLockdown and InCombatLockdown() then return end
    if not PlayerSpellsUtil and C_AddOns and C_AddOns.LoadAddOn then
        pcall(C_AddOns.LoadAddOn, "Blizzard_PlayerSpells")
    end
    if PlayerSpellsUtil and PlayerSpellsUtil.ToggleClassTalentFrame then
        PlayerSpellsUtil.ToggleClassTalentFrame()
    elseif ToggleTalentFrame then
        ToggleTalentFrame()
    end
end

local function TalentIcon()
    local button = _G.PlayerSpellsMicroButton or _G.TalentMicroButton
    local texture = button and button.GetNormalTexture and button:GetNormalTexture()
    local file = texture and texture.GetTexture and texture:GetTexture()
    return file or 136243
end

local function FormatMoney(amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount == 0 then return "Free" end
    local gold = math.floor(amount / 10000)
    local silver = math.floor((amount % 10000) / 100)
    local copper = amount % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = string.format("%dg", gold) end
    if silver > 0 or gold > 0 then parts[#parts + 1] = string.format("%ds", silver) end
    if copper > 0 or (#parts == 0) then parts[#parts + 1] = string.format("%dc", copper) end
    return table.concat(parts, " ")
end

local function TrainerCache()
    local all = ns.DB().classTrainerByCharacter
    if type(all) ~= "table" then return nil end
    return all[ns.CharacterKey()]
end

local StaticTrainerServices, MarkCatalogSeen, ClearTrainerSkillAttention
local staticServiceCache

local function TrainerSkillsExpanded()
    local all = ns.DB().classTrainerExpandedByCharacter
    return type(all) == "table" and all[ns.CharacterKey()] == true
end

local function ToggleTrainerSkills()
    local db = ns.DB()
    if type(db.classTrainerExpandedByCharacter) ~= "table" then
        db.classTrainerExpandedByCharacter = {}
    end
    local key = ns.CharacterKey()
    local expanding = not TrainerSkillsExpanded()
    db.classTrainerExpandedByCharacter[key] = expanding
    if expanding and ClearTrainerSkillAttention then ClearTrainerSkillAttention() end
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("class trainer expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "class trainer expansion")
    end
end

local function CleanTrainerTooltipText(value)
    if type(value) ~= "string" or IsSecret(value) then return "" end
    return value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
end

local function TrainerTooltipText(index, serviceName, serviceCost)
    local parts, seen = {}, {}
    local costTexts = {}
    local function RememberCostText(value)
        local text = CleanTrainerTooltipText(value)
        if text ~= "" then costTexts[text] = true end
    end
    if (tonumber(serviceCost) or 0) > 0 then
        if type(GetCoinTextureString) == "function" then
            local ok, value = pcall(GetCoinTextureString, serviceCost)
            if ok then RememberCostText(value) end
        end
        if type(GetMoneyString) == "function" then
            local ok, value = pcall(GetMoneyString, serviceCost)
            if ok then RememberCostText(value) end
            ok, value = pcall(GetMoneyString, serviceCost, true)
            if ok then RememberCostText(value) end
        end
    end
    local function Add(value)
        local text = CleanTrainerTooltipText(value)
        if text ~= "" and text ~= serviceName and not costTexts[text] and not seen[text] then
            parts[#parts + 1] = text
            seen[text] = true
        end
    end

    -- This is the actual trainer-provided ability description. Cache it first
    -- so leaving the trainer does not reduce the hover to the price line.
    if type(GetTrainerServiceDescription) == "function" then
        local ok, description = pcall(GetTrainerServiceDescription, index)
        if ok then Add(description) end
    end
    if C_TooltipInfo and C_TooltipInfo.GetTrainerService then
        local ok, tooltip = pcall(C_TooltipInfo.GetTrainerService, index)
        if ok and type(tooltip) == "table" and not IsSecret(tooltip) then
            for _, line in ipairs(tooltip.lines or {}) do
                if type(line) == "table" and not IsSecret(line) then
                    Add(line.leftText)
                    Add(line.rightText)
                end
            end
        end
    end
    return #parts > 0 and table.concat(parts, "\n") or nil
end

local function AvailableTrainerService(index, includeTooltip)
    if type(GetTrainerServiceInfo) ~= "function" then return nil end
    local ok, name, second, third = pcall(GetTrainerServiceInfo, index)
    if not ok or IsSecret(name) or type(name) ~= "string" or name == "" then return nil end

    -- Mainline returns name, serviceType, texture; Classic returns
    -- name, subText, serviceType and exposes the texture separately.
    local serviceType, subText, icon
    if second == "available" or second == "unavailable" or second == "used" or second == "header" then
        serviceType, icon = second, third
    else
        subText, serviceType = second, third
        if type(GetTrainerServiceIcon) == "function" then
            local iconOK, value = pcall(GetTrainerServiceIcon, index)
            if iconOK and not IsSecret(value) then icon = value end
        end
    end
    if serviceType ~= "available" then return nil end

    local cost = 0
    if type(GetTrainerServiceCost) == "function" then
        local costOK, value = pcall(GetTrainerServiceCost, index)
        if costOK and not IsSecret(value) then cost = math.max(0, tonumber(value) or 0) end
    end
    if IsSecret(subText) or type(subText) ~= "string" then subText = nil end
    if IsSecret(icon) or (type(icon) ~= "number" and type(icon) ~= "string") then icon = nil end
    local service = {
        name = name,
        subText = subText,
        icon = icon or 136243,
        cost = cost,
        trainerIndex = index,
    }
    if includeTooltip then service.tooltipText = TrainerTooltipText(index, name, cost) end
    return service
end

local function ShowLiveTrainerTooltip(owner, service)
    if not (owner and service and service.trainerIndex and GameTooltip and GameTooltip.SetTrainerService) then return false end
    if type(GetNumTrainerServices) ~= "function" or type(GetTrainerServiceInfo) ~= "function" then return false end
    if type(IsTradeskillTrainer) == "function" then
        local tradeOK, isTrade = pcall(IsTradeskillTrainer)
        if not tradeOK or IsSecret(isTrade) or isTrade then return false end
    end
    local countOK, count = pcall(GetNumTrainerServices)
    if not countOK or IsSecret(count) or service.trainerIndex > (tonumber(count) or 0) then return false end
    local infoOK, currentName = pcall(GetTrainerServiceInfo, service.trainerIndex)
    if not infoOK or IsSecret(currentName) or currentName ~= service.name then return false end

    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT", 35)
    local tooltipOK = pcall(GameTooltip.SetTrainerService, GameTooltip, service.trainerIndex)
    if not tooltipOK then return false end
    GameTooltip:Show()
    return true
end

local function TrainerServiceKey(service)
    return (service.name or "") .. "\031" .. (service.subText or "")
end

local function AbilityKnownRaw(spellID)
    spellID = tonumber(spellID)
    if not spellID then return false end
    if C_SpellBook and C_SpellBook.IsSpellInSpellBook and Enum and Enum.SpellBookSpellBank then
        local ok, known = pcall(C_SpellBook.IsSpellInSpellBook, spellID, Enum.SpellBookSpellBank.Player, false)
        if ok and not IsSecret(known) and known then return true end
    end
    if C_SpellBook and C_SpellBook.IsSpellKnown and Enum and Enum.SpellBookSpellBank then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID, Enum.SpellBookSpellBank.Player)
        if ok and not IsSecret(known) and known then return true end
    end
    if type(IsPlayerSpell) == "function" then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and not IsSecret(known) and known then return true end
    end
    if type(IsSpellKnown) == "function" then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and not IsSecret(known) and known then return true end
    end
    return false
end

local function CatalogAbilityKnown(classData, spellID)
    if AbilityKnownRaw(spellID) then return true end
    for _, group in ipairs(classData.overriddenGroups or {}) do
        local spellIndex, highestKnown = nil, 0
        for index, groupedID in ipairs(group) do
            if groupedID == spellID then spellIndex = index end
            if AbilityKnownRaw(groupedID) then highestKnown = math.max(highestKnown, index) end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if spellIndex and spellIndex <= highestKnown then return true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return false
end

local function SkillRank(skillLineID)
    if type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return nil end
    local ok, count = pcall(GetNumSkillLines)
    if not ok or IsSecret(count) then return nil end
    for index = 1, math.max(0, tonumber(count) or 0) do
        local info = { pcall(GetSkillLineInfo, index) }
        if info[1] then
            local isHeader, rank = info[3], info[5]
            local reportedID = tonumber(info[14]) or tonumber(info[15])
            if not isHeader and reportedID == tonumber(skillLineID) then return tonumber(rank) or 0 end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function CatalogEntryMatchesCharacter(entry)
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if entry.faction and entry.faction ~= faction then return false end
    local raceID = UnitRace and select(3, UnitRace("player"))
    if entry.race and tonumber(entry.race) ~= tonumber(raceID) then return false end
    if type(entry.races) == "table" then
        local matched = false
        for _, allowedRace in ipairs(entry.races) do
            if tonumber(allowedRace) == tonumber(raceID) then matched = true break end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if not matched then return false end
    end
    for _, requirement in ipairs(entry.skills or {}) do
        local rank = SkillRank(requirement.skill)
        if not rank or rank < (tonumber(requirement.level) or 1) then return false end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return true
end

local function CatalogPrerequisitesMet(classData, entry)
    if entry.requiredTalentId and not CatalogAbilityKnown(classData, entry.requiredTalentId) then return false end
    for _, spellID in ipairs(entry.requiredIds or {}) do
        if not CatalogAbilityKnown(classData, spellID) then return false end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return true
end

local function SpellDetails(spellID)
    local name, subText, icon
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" and not IsSecret(info) then
            name, icon = info.name, info.iconID or info.originalIconID
        end
    end
    if (not name or name == "") and type(GetSpellInfo) == "function" then
        local ok, legacyName, legacySubText, legacyIcon = pcall(GetSpellInfo, spellID)
        if ok and not IsSecret(legacyName) then
            name, subText, icon = legacyName, legacySubText, legacyIcon
        end
    end
    if (not subText or subText == "") and C_Spell and C_Spell.GetSpellSubtext then
        local ok, value = pcall(C_Spell.GetSpellSubtext, spellID)
        if ok and not IsSecret(value) then subText = value end
    end
    if not icon and C_Spell and C_Spell.GetSpellTexture then
        local ok, value = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and not IsSecret(value) then icon = value end
    end
    if (not name or name == "") and ns.RequestSpellData then
        ns.RequestSpellData(spellID, "character-reminders")
    end
    return name or ("Spell " .. tostring(spellID)), subText, icon or 136243
end

local function MilestoneExpanded(key)
    local all = ns.DB().characterMilestoneExpandedByCharacter
    return type(all) == "table" and all[ns.CharacterKey()] == key
end

local function ToggleMilestone(key)
    local db = ns.DB()
    if type(db.characterMilestoneExpandedByCharacter) ~= "table" then
        db.characterMilestoneExpandedByCharacter = {}
    end
    local character = ns.CharacterKey()
    if MilestoneExpanded(key) then
        db.characterMilestoneExpandedByCharacter[character] = nil
    else
        db.characterMilestoneExpandedByCharacter[character] = key
    end
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("character milestone expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "character milestone expansion")
    end
end

local function QuestCompleted(questID)
    if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then return false end
    local ok, complete = pcall(C_QuestLog.IsQuestFlaggedCompleted, questID)
    return ok and not IsSecret(complete) and complete == true
end

local function ItemOwned(itemID)
    if type(GetItemCount) ~= "function" then return false end
    local ok, count = pcall(GetItemCount, itemID, true)
    return ok and not IsSecret(count) and (tonumber(count) or 0) > 0
end

local function ItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and not IsSecret(icon) and icon then return icon end
    end
    if type(GetItemIcon) == "function" then
        local ok, icon = pcall(GetItemIcon, itemID)
        if ok and not IsSecret(icon) and icon then return icon end
    end
    return 134400
end

local function MountCollected(spellID)
    if not (C_MountJournal and C_MountJournal.GetMountFromSpell and C_MountJournal.GetMountInfoByID) then
        return false
    end
    local mountOK, mountID = pcall(C_MountJournal.GetMountFromSpell, spellID)
    if not mountOK or IsSecret(mountID) or not mountID then return false end
    local info = { pcall(C_MountJournal.GetMountInfoByID, mountID) }
    return info[1] == true and not IsSecret(info[12]) and info[12] == true
end

local function MilestoneMatchesCharacter(milestone)
    local raceID = UnitRace and select(3, UnitRace("player"))
    if type(milestone.excludeRaces) == "table" then
        for _, excludedRace in ipairs(milestone.excludeRaces) do
            if tonumber(excludedRace) == tonumber(raceID) then return false end
        end
    end
    if type(milestone.races) == "table" then
        for _, allowedRace in ipairs(milestone.races) do
            if tonumber(allowedRace) == tonumber(raceID) then return true end
        end
        return false
    end
    return true
end

local function MilestoneComplete(classData, milestone)
    if type(milestone.allSpellIDs) == "table" and #milestone.allSpellIDs > 0 then
        local allKnown = true
        for _, spellID in ipairs(milestone.allSpellIDs) do
            if not CatalogAbilityKnown(classData, spellID) then allKnown = false break end
        end
        if allKnown then return true end
    end
    for _, spellID in ipairs(milestone.spellIDs or {}) do
        if CatalogAbilityKnown(classData, spellID) then return true end
    end
    for _, spellID in ipairs(milestone.mountSpellIDs or {}) do
        if MountCollected(spellID) then return true end
    end
    for _, questID in ipairs(milestone.completedQuestIDs or {}) do
        if QuestCompleted(questID) then return true end
    end
    for _, itemID in ipairs(milestone.itemIDs or {}) do
        if ItemOwned(itemID) then return true end
    end
    if milestone.skillID then
        local rank = SkillRank(milestone.skillID)
        if rank and rank >= (tonumber(milestone.skillLevel) or 1) then return true end
    end
    return false
end

local function NextCharacterMilestone()
    local _, classToken = UnitClass("player")
    local milestones = ns.CharacterMilestones and ns.CharacterMilestones[classToken]
    if type(milestones) ~= "table" then return nil end
    local classData = ns.ClassTrainingData and ns.ClassTrainingData[classToken] or {}
    for _, milestone in ipairs(milestones) do
        if MilestoneMatchesCharacter(milestone) and not MilestoneComplete(classData, milestone) then
            return milestone
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function MilestoneStarterContext(milestone, step)
    if type(step) ~= "table" then return nil end
    local raceID = UnitRace and select(3, UnitRace("player"))
    local questID = type(step.starterQuestIDByRace) == "table"
        and tonumber(step.starterQuestIDByRace[tonumber(raceID)])
        or nil
    questID = questID or tonumber(step.starterQuestID)
    if not questID then return nil end
    return {
        id = questID,
        name = milestone.label,
        starterKind = "npc",
    }
end

local function MilestoneStarterLocation(context)
    if not context or type(ns.GetQuestStarterLocations) ~= "function" then return nil end
    local locations = ns.GetQuestStarterLocations(context, 1)
    return type(locations) == "table" and locations[1] or nil
end

local function AddCharacterMilestoneRows(rows)
    if not ns.Get("showCharacterMilestones") then return end
    local milestone = NextCharacterMilestone()
    if not milestone then return end

    local level = tonumber(UnitLevel("player")) or 0
    local requiredLevel = tonumber(milestone.level) or level
    local levelsAway = math.max(0, requiredLevel - level)
    local available = levelsAway == 0
    local function ExpandedNow() return MilestoneExpanded(milestone.key) end
    local icon = milestone.iconItemID and ItemIcon(milestone.iconItemID)
        or select(3, SpellDetails(milestone.iconSpellID or (milestone.spellIDs and milestone.spellIDs[1]) or 0))

    rows[#rows + 1] = {
        key = "character-milestone-" .. milestone.key,
        label = function()
            local prefix = ExpandedNow() and "−" or "+"
            if available then return string.format("%s %s is available", prefix, milestone.label) end
            return string.format("%s Next milestone: %s at %d", prefix, milestone.label, requiredLevel)
        end,
        detail = available
            and string.format("Available now • %s.", milestone.summary)
            or string.format("%d level%s away • %s.", levelsAway, levelsAway == 1 and "" or "s", milestone.summary),
        tooltip = string.format("%s unlocks at level %d. Expand this row to see how to prepare.", milestone.label, requiredLevel),
        clickHint = function()
            return ExpandedNow() and "Click to hide preparation steps." or "Click to show preparation steps."
        end,
        onClick = function() ToggleMilestone(milestone.key) end,
        disclosure = true,
        expanded = ExpandedNow,
        state = available and "warning" or "info",
        icon = icon,
        spellID = milestone.iconSpellID,
    }

    local steps = milestone.steps
    if type(steps) ~= "table" or #steps == 0 then
        steps = { { "Visit your class trainer", string.format("The milestone becomes available at level %d.", requiredLevel) } }
    end
    for index, step in ipairs(steps) do
        local starterContext = MilestoneStarterContext(milestone, step)
        local starterLocation = MilestoneStarterLocation(starterContext)
        local label = step.label or step[1]
        local detail = step.detail or step[2]
        if step.starterSentence and starterLocation then
            detail = string.format("%s in %s begins your %s quest.",
                starterLocation.npcName, starterLocation.zoneName, milestone.label)
        end
        rows[#rows + 1] = {
            key = string.format("character-milestone-%s-step-%d", milestone.key, index),
            label = label,
            detail = detail,
            state = available and "warning" or "info",
            icon = icon,
            indentLevel = 1,
            visible = ExpandedNow,
            onClick = starterContext and function()
                if type(ns.ShowQuestStarterLocation) == "function" then
                    ns.ShowQuestStarterLocation(starterContext)
                end
            end or nil,
            clickHint = starterContext and function()
                if starterLocation then
                    return ns.Get("questPlaceMapPinsDirectly")
                        and string.format("Click to pin and open %s's location, and print its chat link.", starterLocation.npcName)
                        or string.format("Click to send %s's map pin to chat.", starterLocation.npcName)
                end
                return "Click to show the best recorded quest-giver location."
            end or nil,
        }
    end
end

StaticTrainerServices = function()
    if staticServiceCache then return staticServiceCache end
    local _, classToken = UnitClass("player")
    local classData = ns.ClassTrainingData and ns.ClassTrainingData[classToken]
    if type(classData) ~= "table" or type(classData.spellsByLevel) ~= "table" then return nil end
    local level = tonumber(UnitLevel("player")) or 0
    local services = {}
    for requiredLevel, entries in pairs(classData.spellsByLevel) do
        requiredLevel = tonumber(requiredLevel) or math.huge
        if requiredLevel <= level then
            for _, entry in ipairs(entries) do
                if CatalogEntryMatchesCharacter(entry)
                    and not CatalogAbilityKnown(classData, entry.id)
                    and CatalogPrerequisitesMet(classData, entry) then
                    local name, subText, icon = SpellDetails(entry.id)
                    services[#services + 1] = {
                        name = name,
                        subText = subText,
                        icon = icon,
                        cost = math.max(0, tonumber(entry.cost) or 0),
                        spellID = tonumber(entry.id),
                        requiredLevel = requiredLevel,
                        catalog = true,
                    }
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local cache = TrainerCache()
    local liveByKey = {}
    if type(cache) == "table" and tonumber(cache.level) == level then
        for _, service in ipairs(cache.services or {}) do
            liveByKey[TrainerServiceKey(service)] = service
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    local catalogKeys = {}
    for _, service in ipairs(services) do
        local key = TrainerServiceKey(service)
        catalogKeys[key] = true
        local live = liveByKey[key]
        if live then
            service.cost = math.max(0, tonumber(live.cost) or service.cost)
            service.icon = live.icon or service.icon
            service.tooltipText = live.tooltipText
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if type(cache) == "table" and tonumber(cache.level) == level then
        for _, live in ipairs(cache.services or {}) do
            local key = TrainerServiceKey(live)
            if not catalogKeys[key] then
                services[#services + 1] = {
                    name = live.name,
                    subText = live.subText,
                    icon = live.icon,
                    cost = math.max(0, tonumber(live.cost) or 0),
                    trainerIndex = live.trainerIndex,
                    tooltipText = live.tooltipText,
                    requiredLevel = level,
                    liveNew = type(cache.newServiceKeys) == "table" and cache.newServiceKeys[key] == true,
                }
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    ns.BudgetedSort(services, function(a, b)
        if a.requiredLevel ~= b.requiredLevel then return a.requiredLevel < b.requiredLevel end
        if a.name ~= b.name then return a.name < b.name end
        return (a.spellID or 0) < (b.spellID or 0)
    end)
    staticServiceCache = services
    return services
end

local function CatalogSeenTable(create)
    local db = ns.DB()
    if create and type(db.classTrainerSeenByCharacter) ~= "table" then db.classTrainerSeenByCharacter = {} end
    local all = db.classTrainerSeenByCharacter
    if type(all) ~= "table" then return nil end
    local key = ns.CharacterKey()
    if create and type(all[key]) ~= "table" then all[key] = {} end
    return all[key]
end

MarkCatalogSeen = function()
    local services = StaticTrainerServices and StaticTrainerServices()
    if type(services) ~= "table" then return end
    local seen = CatalogSeenTable(true)
    for _, service in ipairs(services) do
        if service.spellID then seen[tostring(service.spellID)] = true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

ClearTrainerSkillAttention = function()
    if MarkCatalogSeen then MarkCatalogSeen() end
    local cache = TrainerCache()
    if cache then
        cache.newServiceKeys = nil
        cache.newServiceCount = 0
    end
    for _, service in ipairs(staticServiceCache or {}) do
        service.liveNew = nil
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function NewCatalogServiceCount(services, presentationOnly)
    local seen, count = CatalogSeenTable(false), 0
    for _, service in ipairs(services or {}) do
        if service.spellID and not (seen and seen[tostring(service.spellID)]) then
            count = count + 1
        elseif service.liveNew then
            count = count + 1
        end
        if not presentationOnly and ns.YieldForBudget then ns.YieldForBudget() end
    end
    return count
end

function ns.ScanClassTrainer()
    if not ns.Get("showClassTrainerSkills") or ns.IsCombatRestricted() then return false end
    if type(IsTradeskillTrainer) ~= "function" or type(GetNumTrainerServices) ~= "function" then return false end

    local tradeOK, isTrade = pcall(IsTradeskillTrainer)
    if not tradeOK or IsSecret(isTrade) or isTrade then return false end
    if type(GetTrainerServiceTypeFilter) == "function" then
        local filterOK, showingAvailable = pcall(GetTrainerServiceTypeFilter, "available")
        if filterOK and not IsSecret(showingAvailable) and showingAvailable == false then return false end
    end

    local countOK, count = pcall(GetNumTrainerServices)
    if not countOK or IsSecret(count) then return false end
    count = math.max(0, math.floor(tonumber(count) or 0))

    local services, total = {}, 0
    for index = 1, count do
        local service = AvailableTrainerService(index, false)
        if service then
            services[#services + 1] = service
            total = total + service.cost
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local currentLevel = tonumber(UnitLevel("player")) or 0
    local previous = TrainerCache()
    -- TRAINER_SHOW can fire before its service list is populated. Preserve the
    -- prior-level comparison until the deferred scan or TRAINER_UPDATE has data.
    if count == 0 and previous then return false end
    local signatureParts = {}
    for _, service in ipairs(services) do
        signatureParts[#signatureParts + 1] = table.concat({
            service.name or "", service.subText or "", service.cost or 0,
        }, "\031")
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local signature = table.concat(signatureParts, "\030")
    if type(previous) == "table" and previous.cacheVersion == CLASS_TRAINER_CACHE_VERSION
        and previous.signature == signature and tonumber(previous.level) == currentLevel then
        return false
    end
    for _, service in ipairs(services) do
        service.tooltipText = TrainerTooltipText(service.trainerIndex, service.name, service.cost)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local previousServices, previousKeys = previous and previous.services, {}
    if type(previousServices) == "table" then
        for index = 1, #previousServices do
            previousKeys[TrainerServiceKey(previousServices[index])] = true
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    local retainedNew = type(previous) == "table" and type(previous.newServiceKeys) == "table"
        and previous.newServiceKeys or {}
    local newServiceKeys = {}
    if not TrainerSkillsExpanded() then
        for index = 1, #services do
            local key = TrainerServiceKey(services[index])
            if retainedNew[key]
                or (previous and currentLevel > (tonumber(previous.level) or currentLevel) and not previousKeys[key]) then
                newServiceKeys[key] = true
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    local newServiceCount = 0
    for _ in pairs(newServiceKeys) do
        newServiceCount = newServiceCount + 1
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local trainerName = UnitName and UnitName("npc")
    if IsSecret(trainerName) or type(trainerName) ~= "string" or trainerName == "" then trainerName = "Class trainer" end
    local className, classToken = UnitClass("player")
    local db = ns.DB()
    if type(db.classTrainerByCharacter) ~= "table" then db.classTrainerByCharacter = {} end
    db.classTrainerByCharacter[ns.CharacterKey()] = {
        cacheVersion = CLASS_TRAINER_CACHE_VERSION,
        signature = signature,
        className = className,
        classToken = classToken,
        level = currentLevel,
        trainerName = trainerName,
        services = services,
        total = total,
        newServiceKeys = newServiceKeys,
        newServiceCount = newServiceCount,
        scannedAt = time and time() or 0,
    }
    staticServiceCache = nil
    return true
end

local lastTalentCount
local function Build()
    local rows = {}
    if ns.Get("showTalentReminder") then
        local count = UnspentTalents()
        lastTalentCount = count
        if count > 0 then
            rows[#rows + 1] = {
                key = "unspent-talents",
                label = string.format("%d unspent talent point%s", count, count == 1 and "" or "s"),
                detail = count == 1 and "Open Talents to spend it." or "Open Talents to spend them.",
                state = "warning",
                attention = "warning",
                icon = TalentIcon(),
                onClick = OpenTalents,
            }
        end
    end

    AddCharacterMilestoneRows(rows)

    if ns.Get("showClassTrainerSkills") then
        local cache = TrainerCache()
        local services = StaticTrainerServices and StaticTrainerServices()
        if type(services) ~= "table" then
            services = type(cache) == "table" and type(cache.services) == "table" and cache.services or {}
        end
        if #services > 0 then
            local className = UnitClass and UnitClass("player")
            className = className or (type(cache) == "table" and cache.className) or "Class"
            local total = 0
            for _, service in ipairs(services) do
                total = total + math.max(0, tonumber(service.cost) or 0)
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
            local expanded = TrainerSkillsExpanded()
            if expanded and ClearTrainerSkillAttention then ClearTrainerSkillAttention() end
            local function ExpandedNow() return TrainerSkillsExpanded() end
            local function NewServiceCount() return NewCatalogServiceCount(services, true) end
            rows[#rows + 1] = {
                key = "class-training-total",
                label = function()
                    return string.format("%s %s trainer skills available",
                        ExpandedNow() and "−" or "+", className)
                end,
                detail = function()
                    local newServiceCount = NewServiceCount()
                    return string.format("%d skill%s • Total training cost: %s%s",
                        #services, #services == 1 and "" or "s", FormatMoney(total),
                        newServiceCount > 0 and string.format(" • %d newly available", newServiceCount) or "")
                end,
                tooltip = function()
                    return string.format("Learn every listed skill for %s. %s", FormatMoney(total),
                        ExpandedNow() and "Collapse the individual skill list."
                            or "Expand the individual skill list.")
                end,
                clickHint = function()
                    return ExpandedNow() and ("Click to collapse " .. className .. " trainer skills.")
                        or ("Click to expand " .. className .. " trainer skills.")
                end,
                onClick = ToggleTrainerSkills,
                disclosure = true,
                expanded = ExpandedNow,
                state = "warning",
                attention = function()
                    return not ExpandedNow() and NewServiceCount() > 0 and "warning" or nil
                end,
                icon = 136243,
            }
            for index = 1, #services do
                local service = services[index]
                local label = service.name or "Unknown skill"
                if service.subText and service.subText ~= "" then
                    label = string.format("%s (%s)", label, service.subText)
                end
                rows[#rows + 1] = {
                    key = "class-training-" .. tostring(service.spellID or index),
                    label = label,
                    detail = "Cost: " .. FormatMoney(service.cost),
                    tooltip = service.spellID and "" or service.tooltipText,
                    tooltipFunc = not service.spellID and function(owner)
                        return ShowLiveTrainerTooltip(owner, service)
                    end or nil,
                    spellID = service.spellID,
                    state = "warning",
                    icon = service.icon or 136243,
                    indentLevel = 1,
                    visible = ExpandedNow,
                }
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
    end

    if #rows == 0 then return {} end
    return {
        id = "character-reminders",
        title = "Character",
        rows = rows,
    }
end

ns.RegisterProvider("character-reminders", 5, Build)

-- Talent events can arrive before the new balance. Recheck once after the
-- burst, without invalidating the trainer cache or other providers.
local talentCheck
local function CheckTalentBalance()
    talentCheck = nil
    if not ns.Get("showTalentReminder") then return end
    if ns.IsCombatRestricted() or UnspentTalents() ~= lastTalentCount then
        ns.RequestRefresh("character-reminders", "talent balance changed")
    end
end

local talentEvents = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED", "PLAYER_TALENT_UPDATE",
    "CHARACTER_POINTS_CHANGED",
    "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED",
    "TRAIT_NODE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "TRAIT_CONFIG_UPDATED",
}) do
    pcall(talentEvents.RegisterEvent, talentEvents, event)
end
talentEvents:SetScript("OnEvent", function()
    if not ns.Get("showTalentReminder") then return end
    if talentCheck then talentCheck:Cancel() end
    talentCheck = C_Timer.NewTimer(0.3, CheckTalentBalance)
end)

local catalogEvents = CreateFrame("Frame")
for _, event in ipairs({
    "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED",
    "PLAYER_TALENT_UPDATE", "SKILL_LINES_CHANGED", "QUEST_TURNED_IN", "NEW_MOUNT_ADDED",
}) do
    pcall(catalogEvents.RegisterEvent, catalogEvents, event)
end
catalogEvents:SetScript("OnEvent", function(_, event)
    staticServiceCache = nil
    if ns.RequestRefresh then ns.RequestRefresh("character-reminders", event) end
end)

-------------------------------------------------------------------------------
-- Blizzard points its talent alert at PlayerSpellsMicroButton. EllesmereUI can
-- hide that microbar, so suppress only this one alert when our replacement is
-- enabled. Other microbutton alerts continue through Blizzard unchanged.
-------------------------------------------------------------------------------
local function IsTalentButton(button)
    return button and (button == _G.PlayerSpellsMicroButton or button == _G.TalentMicroButton)
end

local function IsUnspentTalentAlert(text)
    if type(text) ~= "string" then return false end
    local localized = _G.TALENT_MICRO_BUTTON_UNSPENT_TALENTS
    return (type(localized) == "string" and text == localized)
        or text == "You have unspent Talent points."
end

local function StopTalentPulse(button)
    if not button then return end
    C_Timer.After(0, function()
        if MicroButtonPulseStop then pcall(MicroButtonPulseStop, button) end
    end)
end

local function HideTalentAlert(button, text, force)
    if not ns.Get("hideBlizzardTalentReminder") or not IsTalentButton(button) then return end
    if not force and not IsUnspentTalentAlert(text) then return end

    -- Current Forever/Mainline alerts are HelpTips tracked by the microbutton
    -- manager. Older clients used named alert frames, so retain those fallbacks.
    if type(_G.MainMenuMicroButton_HideAlert) == "function" then
        pcall(_G.MainMenuMicroButton_HideAlert, button)
    elseif HelpTip and HelpTip.HideAllSystem then
        pcall(HelpTip.HideAllSystem, HelpTip, "MicroButtons")
    end
    local legacyAlerts = { _G.MainMenuMicroButtonAlert, _G.TalentMicroButtonAlert, button.alert }
    for index = 1, 3 do
        local alert = legacyAlerts[index]
        if alert and alert.Hide then alert:Hide() end
    end
    StopTalentPulse(button)
end

function ns.ApplyTalentAlertSuppression()
    if not ns.Get("hideBlizzardTalentReminder") then return end
    local button = _G.PlayerSpellsMicroButton or _G.TalentMicroButton
    if not button then return end

    -- Re-evaluating lets Blizzard identify the highest-priority Player Spells
    -- alert. Our ShowAlert hook removes only the unspent-talent message.
    if type(button.EvaluateAlertVisibility) == "function" then
        pcall(button.EvaluateAlertVisibility, button)
        return
    end
    if UnspentTalents() > 0 then HideTalentAlert(button, nil, true) end
end

local alertHooked = false
local function InstallAlertHook()
    if alertHooked or type(_G.MainMenuMicroButton_ShowAlert) ~= "function" or not hooksecurefunc then return end
    hooksecurefunc("MainMenuMicroButton_ShowAlert", function(button, text) HideTalentAlert(button, text, false) end)
    alertHooked = true
end
InstallAlertHook()

local suppressor = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_TALENT_UPDATE", "PLAYER_LEVEL_CHANGED" }) do
    pcall(suppressor.RegisterEvent, suppressor, event)
end
suppressor:SetScript("OnEvent", function()
    InstallAlertHook()
    C_Timer.After(0, function()
        if not ns.Get("hideBlizzardTalentReminder") then return end
        ns.ApplyTalentAlertSuppression()
    end)
end)
