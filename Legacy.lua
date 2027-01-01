-------------------------------------------------------------------------------
-- Adventure Tracker: Legacy provider.
-------------------------------------------------------------------------------
local _, ns = ...

local LEGACY_PROFESSIONS = {
    [164] = { "blacksmithing", "blacksmith" },
    [165] = { "leatherworking", "leatherworker" },
    [171] = { "alchemy", "alchemist" },
    [197] = { "tailoring", "tailor" },
    [202] = { "engineering", "engineer" },
    [333] = { "enchanting", "enchanter" },
}
local CHECKPOINTS = { 150, 225, 300 }
-- Each pair represents the same milestone under two achievement IDs.
-- Ordered Novice, Experienced, Master. https://questing.wiki/wow-forever/legacy/
local MILESTONES = {
    DRUID      = { {61502, 63972}, {61503, 63973}, {61504, 63974} },
    HUNTER     = { {61989, 63975}, {61992, 63976}, {61993, 63977} },
    MAGE       = { {61994, 63978}, {61995, 63979}, {61996, 63980} },
    PALADIN    = { {61997, 63981}, {61998, 63982}, {61999, 63983} },
    PRIEST     = { {62000, 63984}, {62001, 63985}, {62002, 63986} },
    ROGUE      = { {62003, 63987}, {62004, 63988}, {62005, 63989} },
    SHAMAN     = { {62006, 63990}, {62007, 63991}, {62008, 63992} },
    WARLOCK    = { {62009, 63993}, {62010, 63994}, {62011, 63995} },
    WARRIOR    = { {61499, 63969}, {61500, 63970}, {61501, 63971} },
    SPELUNKER  = { {62031, 64016}, {62032, 64017}, {62033, 64018} },
}
local CHALLENGE_ICON = 236544
local challengeCatalog

local function PublicNumber(value)
    if type(value) ~= "number" then return nil end
    if _G.issecretvalue and _G.issecretvalue(value) then return nil end
    return value
end

local function Readable(value)
    if type(value) ~= "string" then return nil end
    if _G.issecretvalue and _G.issecretvalue(value) then return nil end
    return value ~= "" and value or nil
end

local function NextCheckpoint(rank)
    for index = 1, #CHECKPOINTS do
        if rank < CHECKPOINTS[index] then return CHECKPOINTS[index] end
    end
end

-- Wiley's pickups use total Legacy rank, independent of spent tree points.
-- https://www.wowhead.com/forever/item=276236
-- https://www.wowhead.com/forever/item=277714
local rewards = {
    { questID=96339, rank=15, itemID=276236, name="Replica Ironforge Air Rifle" },
    { questID=96383, rank=25, itemID=277714, name="Spectral Bear Cub" },
}
local rewardByQuest = {}
for _, reward in ipairs(rewards) do rewardByQuest[reward.questID] = reward end
function ns.IsLegacyRewardQuest(id)
    return rewardByQuest[tonumber(id)] ~= nil
end

local function LegacyRank()
    local constants = _G.Constants and _G.Constants.LegacyConsts
    if not constants or not C_MajorFactions then return nil end
    local factionID = constants.LEGACY_REWARD_TRACK_FACTION_ID
    if not factionID then return nil end
    local ok, rank = pcall(C_MajorFactions.GetCurrentRenownLevel, factionID)
    if ok then return PublicNumber(rank) end
end

-- Working Overtime (spell 1225451) belongs to this character's Professions
-- tree. Only activeRank excludes pending edits in the Legacy window.
local WORKING_OVERTIME_NODE = 110290
local function ProfessionsTreeID()
    local constants = _G.Constants and _G.Constants.LegacyConsts
    return constants and constants.LEGACY_TREE_PROFESSIONS_ID or 1187
end

local function ReadWorkingOvertimeRank()
    if not (C_Traits and C_Traits.GetConfigIDByTreeID and C_Traits.GetNodeInfo) then return 0 end
    local ok, config = pcall(C_Traits.GetConfigIDByTreeID, ProfessionsTreeID())
    if not ok or not PublicNumber(config) or config <= 0 then return 0 end
    local found, node = pcall(C_Traits.GetNodeInfo, config, WORKING_OVERTIME_NODE)
    local rank = found and type(node) == "table" and PublicNumber(node.activeRank)
    return rank and math.max(0, math.min(5, math.floor(rank))) or 0
end

local lastOvertimeRank
function ns.GetWorkingOvertimeRank()
    lastOvertimeRank = ReadWorkingOvertimeRank()
    return lastOvertimeRank
end

local function AvailablePoints(rank)
    if not rank or rank <= 0 or not C_Traits then return nil end
    local constants = _G.Constants.LegacyConsts
    local treeID = constants.LEGACY_TREE_PROFESSIONS_ID
    if not treeID then return nil end
    local configID = C_Traits.GetConfigIDByTreeID(treeID)
    if not configID then return 0 end
    local infos = C_Traits.GetTreeCurrencyInfo(configID, treeID, false)
    local info = infos and infos[1]
    return info and info.quantity or 0
end

local function OpenLegacy()
    if InCombatLockdown and InCombatLockdown() then return end
    if ToggleLegacySystemUI then ToggleLegacySystemUI() end
end

local function AddRewardRows(rows, rank)
    local data = ns.QuestData
    local accountComplete = C_QuestLog and C_QuestLog.IsQuestFlaggedCompletedOnAccount
    if not rank or rank < rewards[1].rank or not data or not accountComplete then return end
    local db = data.GetEntities()
    if not db then return end
    for _, reward in ipairs(rewards) do
        local id = reward.questID
        if rank >= reward.rank and not (ns.IsQuestHidden and ns.IsQuestHidden(id))
            and not data.IsComplete(id) and not data.IsInLog(id) then
            -- A missing character flag alone can't tell us whether an alt
            -- already claimed this account reward.
            local ok, claimed = pcall(accountComplete, id)
            local name = data.Value(db, "name", id)
            if ok and not (_G.issecretvalue and _G.issecretvalue(claimed)) and claimed == false
                and name and data.RequirementsMet(db, id) then
                local context = { id=id, name=name, areaID=17, zoneName="The Barrens", starterKind="npc" }
                rows[#rows + 1] = {
                    key = "legacy-reward-" .. id,
                    label = reward.name,
                    detail = string.format("Legacy Rank %d • Innkeeper Wiley in Ratchet", reward.rank),
                    state = "info",
                    icon = ns.ProfessionItemIcon(reward.itemID),
                    tooltipFunc = ns.ProfessionItemTooltip(reward.itemID),
                    onClick = function() ns.ShowQuestStarterLocation(context) end,
                    onRightClick = function(owner) ns.ShowQuestContextMenu(owner, context) end,
                }
            end
        end
    end
end

-- Forever exposes the achievement-to-Legacy-currency relationship live. The
-- return shape changed during beta builds, so accept table-like and scalar
-- forms while requiring a non-empty positive result.
local function TraitAward(achievementID)
    local api = C_Traits and C_Traits.GetTraitCurrencyForAchievement
    if type(api) ~= "function" then return nil end
    local currency = _G.Constants and Constants.LegacyConsts and Constants.LegacyConsts.LEGACY_POINTS_TRAIT_CURRENCY_ID
    if currency then
        local ok, amount = pcall(api, currency, achievementID)
        if ok and PublicNumber(amount) and amount > 0 then return amount end
        return nil
    end
    local results = { pcall(api, achievementID) }
    if not results[1] then return nil end
    local found, numbers = false, {}
    for index = 2, 8 do
        local value = results[index]
        if type(value) == "table" then
            found = true
            local amount = PublicNumber(value.quantity or value.amount or value.value or value.numPoints)
            if amount and amount > 0 and amount <= 10 then return amount end
        elseif type(value) == "number" and value > 0 then
            found = true
            numbers[#numbers + 1] = value
        elseif value == true then
            found = true
        end
    end
    if not found then return nil end
    for index = #numbers, 1, -1 do
        if numbers[index] <= 10 then return numbers[index] end
    end
    return 1
end

-- Legacy progress is account-wide. Cache the requirement on the challenge,
-- then check the current character when building recommendations.
local classByName, tierByID, tierByTitle = {}, {}, {}
local prefixes = { "novice ", "experienced ", "master " }
for series, tiers in pairs(MILESTONES) do
    local function RegisterName(name)
        if not name then return end
        local label = name:lower()
        if series ~= "SPELUNKER" then classByName[label] = series end
        for index, tier in ipairs(tiers) do
            tierByTitle[prefixes[index] .. label] = tier
        end
    end
    RegisterName(series)
    if series ~= "SPELUNKER" then
        RegisterName(LOCALIZED_CLASS_NAMES_MALE and Readable(LOCALIZED_CLASS_NAMES_MALE[series]))
        RegisterName(LOCALIZED_CLASS_NAMES_FEMALE and Readable(LOCALIZED_CLASS_NAMES_FEMALE[series]))
    end
    for _, tier in ipairs(tiers) do
        tierByID[tier[1]], tierByID[tier[2]] = tier, tier
        if series ~= "SPELUNKER" then tier.classToken = series end
    end
end

local function ChallengeClass(category, description, criteria)
    -- Some clients report the parent "Classes" category. Only recognize
    -- specific leveling goals, never incidental mentions of a class.
    local token = category and classByName[category:lower()]
    if token then return token end
    if description then
        local label = description:lower():match("^reach level %d+ for the first time on an? (.-)%.?$")
        if classByName[label] then return classByName[label] end
    end
    if #criteria == 1 then
        return classByName[criteria[1].name:lower():match("^level %d+ (.+)$")]
    end
end

local localizedProfessions
local function ChallengeProfession(category, name, text)
    if not localizedProfessions then
        localizedProfessions = {}
        local lookup = C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID
        if lookup then
            for id in pairs(LEGACY_PROFESSIONS) do
                local ok, info = pcall(lookup, id)
                local label = ok and type(info) == "table" and Readable(info.professionName)
                if label then localizedProfessions[label] = id end
            end
        end
    end
    if localizedProfessions[category] then return localizedProfessions[category] end
    for label, id in pairs(localizedProfessions) do
        if text:find(label:lower(), 1, true) then return id end
    end
    -- Some clients supply only the category, description or rank title.
    local title = name:lower()
    for id, names in pairs(LEGACY_PROFESSIONS) do
        if text:find("%f[%a]" .. names[1] .. "%f[%A]")
            or title:find("%f[%a]" .. names[2] .. "$") then return id end
    end
end

local function IsSkillCheckpoint(goal, text)
    for _, target in ipairs(CHECKPOINTS) do
        if goal == target or text:find("%f[%d]" .. target .. "%f[%D]") then return true end
    end
    return false
end

local function Criteria(achievementID)
    local rows, complete, quantity, required = {}, 0, 0, 0
    local skillLineID, skillGoal
    local count = 0
    if type(GetAchievementNumCriteria) == "function" then
        local ok, value = pcall(GetAchievementNumCriteria, achievementID)
        if ok then count = math.min(64, math.max(0, tonumber(value) or 0)) end
    end
    for index = 1, count do
        local result = { pcall(GetAchievementCriteriaInfo, achievementID, index, true) }
        if result[1] then
            local name = Readable(result[2])
            local done = result[4] == true
            local current = PublicNumber(result[5]) or 0
            local goal = PublicNumber(result[6]) or 0
            -- Only a skill criterion uses its asset as a skill-line ID.
            -- Quest, creature and exploration assets can share these numbers.
            if PublicNumber(result[3]) == 7 then
                local asset = PublicNumber(result[9])
                if LEGACY_PROFESSIONS[asset] then skillLineID, skillGoal = asset, goal end
            end
            if name then
                rows[#rows + 1] = { name = name, complete = done, quantity = current, required = goal }
            end
            if done then complete = complete + 1 end
            if goal > 0 then
                quantity = quantity + math.min(current, goal)
                required = required + goal
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local progress
    if required > 0 then
        progress = math.max(0, math.min(1, quantity / required))
    elseif count > 0 then
        progress = complete / count
    end
    return rows, complete, count, progress, skillLineID, skillGoal
end

local function ScanChallenges()
    if challengeCatalog then return challengeCatalog end
    -- A discovery can invalidate the catalogue while this scan yields.
    local catalog = {}
    challengeCatalog = catalog
    if type(GetCategoryList) ~= "function" or type(GetCategoryNumAchievements) ~= "function"
        or type(GetAchievementInfo) ~= "function" then return challengeCatalog end
    local ok, categories = pcall(GetCategoryList)
    if not ok or type(categories) ~= "table" then return challengeCatalog end
    local seen = {}
    local tierEntries = {}
    for categoryIndex = 1, #categories do
        local categoryID = categories[categoryIndex]
        local categoryName
        if type(GetCategoryInfo) == "function" then
            local categoryOK, title = pcall(GetCategoryInfo, categoryID)
            if categoryOK then categoryName = Readable(title) end
        end
        local countOK, count = pcall(GetCategoryNumAchievements, categoryID, false)
        count = countOK and math.max(0, tonumber(count) or 0) or 0
        for achievementIndex = 1, count do
            local info = { pcall(GetAchievementInfo, categoryID, achievementIndex) }
            local achievementID = info[1] and PublicNumber(info[2]) or nil
            local completed = info[5] == true
            local tier = tierByID[achievementID]
            -- A completed copy takes precedence regardless of scan order.
            if tier and completed then tierEntries[tier] = false end
            if achievementID and not completed and not seen[achievementID] and not ns.IsExplorerChallenge(achievementID) then
                seen[achievementID] = true
                local points = TraitAward(achievementID)
                if points then
                    local eligible = true
                    if type(IsAchievementEligible) == "function" then
                        local eligibleOK, value = pcall(IsAchievementEligible, achievementID)
                        if eligibleOK and value == false then eligible = false end
                    end
                    if eligible then
                        local criteria, criteriaDone, criteriaCount, progress, skillLineID, skillGoal = Criteria(achievementID)
                        local name = Readable(info[3]) or ("Legacy Challenge " .. tostring(achievementID))
                        tier = tier or tierByTitle[name:lower()]
                        local description = Readable(info[9])
                        local textParts = { name }
                        if description then textParts[#textParts + 1] = description end
                        if categoryName then textParts[#textParts + 1] = categoryName end
                        for criteriaIndex = 1, #criteria do
                            textParts[#textParts + 1] = criteria[criteriaIndex].name
                        end
                        local searchText = string.lower(table.concat(textParts, " "))
                        local professionID = skillLineID or ChallengeProfession(categoryName, name, searchText)
                        local entry = {
                            id = achievementID,
                            name = name,
                            isSpelunker = tier and not tier.classToken,
                            description = description,
                            category = categoryName,
                            icon = info[11] or CHALLENGE_ICON,
                            points = points,
                            criteria = criteria,
                            criteriaDone = criteriaDone,
                            criteriaCount = criteriaCount,
                            progress = progress,
                            searchText = searchText,
                            classToken = tier and tier.classToken or ChallengeClass(categoryName, description, criteria),
                            professionID = professionID,
                            isCheckpoint = professionID and IsSkillCheckpoint(skillGoal, searchText),
                        }
                        if not tier then
                            catalog[#catalog + 1] = entry
                        else
                            local previous = tierEntries[tier]
                            if previous == nil or (previous and (progress or 0) > (previous.progress or 0)) then
                                tierEntries[tier] = entry
                            end
                        end
                    end
                end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    -- Pick one goal per series before relevance scoring. Progress on a
    -- later tier must never displace the next eligible one.
    for _, tiers in pairs(MILESTONES) do
        for _, tier in ipairs(tiers) do
            if tierEntries[tier] then
                catalog[#catalog + 1] = tierEntries[tier]
                break
            end
        end
    end
    return catalog
end

local function Contains(text, value)
    value = Readable(value)
    return value and text:find(string.lower(value), 1, true) ~= nil
end

local function ChallengeScore(entry, activeProfessions, playerClass)
    if entry.classToken and entry.classToken ~= playerClass then return 0 end
    -- Only the dedicated checkpoint rows use the character's actual rank.
    -- Don't promote later milestones on the strength of account progress.
    if entry.isCheckpoint then return 0 end
    local profession = activeProfessions[entry.professionID]
    if entry.professionID and not profession then return 0 end
    local score, reasons = 0, {}
    local zoneName = ns.GetZoneName()
    if Contains(entry.searchText, zoneName) then
        score = score + 100
        reasons[#reasons + 1] = "current zone"
    end

    local instanceName = GetInstanceInfo and GetInstanceInfo()
    if IsInInstance and select(1, IsInInstance()) and Contains(entry.searchText, instanceName) then
        score = score + 100
        reasons[#reasons + 1] = "current instance"
    end

    if entry.classToken then
        score = score + 70
        reasons[#reasons + 1] = "your class"
    end

    if profession then
        score = score + 80
        reasons[#reasons + 1] = profession.name
    end

    local playerLevel = UnitLevel and UnitLevel("player") or 0
    for number in entry.searchText:gmatch("%f[%d](%d+)%f[%D]") do
        local target = tonumber(number)
        if target and target >= playerLevel and target <= playerLevel + 10 then
            score = score + math.max(5, 30 - (target - playerLevel) * 2)
            reasons[#reasons + 1] = "near your level"
            break
        end
    end

    if entry.progress and entry.progress > 0 then
        score = score + 20 + entry.progress * 30
        reasons[#reasons + 1] = "already in progress"
    end
    -- Keep the next tier available even before its first dungeon clear.
    if score == 0 and entry.isSpelunker then score = 1 end
    return score, reasons
end

local function ChallengeDetail(entry, reasons)
    local award = string.format("Awards %d Legacy point%s", entry.points, entry.points == 1 and "" or "s")
    local progress
    if entry.criteriaCount > 0 then
        progress = string.format("%d/%d criteria", entry.criteriaDone, entry.criteriaCount)
    elseif entry.progress then
        progress = string.format("%d%% complete", math.floor(entry.progress * 100 + 0.5))
    end
    local nextCriterion
    for index = 1, #entry.criteria do
        if not entry.criteria[index].complete then
            nextCriterion = entry.criteria[index].name
            break
        end
    end
    local parts = { award }
    if progress then parts[#parts + 1] = progress end
    if nextCriterion then parts[#parts + 1] = "Next: " .. nextCriterion end
    if #reasons > 0 then parts[#parts + 1] = "Relevant: " .. table.concat(reasons, ", ") end
    return table.concat(parts, " • ") .. "."
end

local function BuildChallengeRows(activeProfessions)
    if not ns.Get("showLegacyChallenges") then return {} end
    local catalog = ScanChallenges()
    local playerClass
    if UnitClass then
        local name, token = UnitClass("player")
        playerClass = Readable(token) or (Readable(name) and classByName[name:lower()])
    end
    local candidates = {}
    for index = 1, #catalog do
        local entry = catalog[index]
        local score, reasons = ChallengeScore(entry, activeProfessions, playerClass)
        if score > 0 then
            candidates[#candidates + 1] = { entry = entry, score = score, reasons = reasons }
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        local progressA, progressB = a.entry.progress or 0, b.entry.progress or 0
        if progressA ~= progressB then return progressA > progressB end
        return a.entry.name < b.entry.name
    end)

    local rows = {}
    local limit = math.max(1, math.min(10, tonumber(ns.Get("legacyChallengeLimit")) or 4))
    for index = 1, math.min(limit, #candidates) do
        local candidate = candidates[index]
        local entry = candidate.entry
        local tooltip = entry.description or entry.name
        if entry.category then tooltip = tooltip .. "\n\nCategory: " .. entry.category end
        rows[#rows + 1] = {
            key = "legacy-challenge-" .. tostring(entry.id),
            label = entry.name,
            detail = ChallengeDetail(entry, candidate.reasons),
            tooltip = tooltip,
            state = (entry.progress or 0) >= 0.75 and "warning" or "info",
            icon = entry.icon,
            onClick = OpenLegacy,
        }
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return rows
end

local function Build()
    if not ns.Get("showLegacy") then return {} end
    local rows = {}
    local rank = LegacyRank()
    if ns.Get("showUnspentLegacy") then
        local points = AvailablePoints(rank)
        if points and points > 0 then
            rows[#rows + 1] = {
                key = "unspent-legacy",
                label = string.format("%d unspent Legacy point%s", points, points == 1 and "" or "s"),
                detail = "Open the Legacy tree to plan or spend them.",
                state = "warning",
                icon = CHALLENGE_ICON,
                onClick = OpenLegacy,
            }
        end
    end

    AddRewardRows(rows, rank)
    local professions = ns.GetProfessionList and ns.GetProfessionList() or {}
    local activeProfessions = {}
    local showGoals = ns.Get("showLegacyProfessionGoals")
    for index = 1, #professions do
        local profession = professions[index]
        if LEGACY_PROFESSIONS[profession.skillLineID] and profession.isPrimary ~= false
            and (tonumber(profession.rank) or 0) > 0 then
            activeProfessions[profession.skillLineID] = profession
            if showGoals then
                local checkpoint = NextCheckpoint(profession.rank)
                if checkpoint then
                    local remaining = checkpoint - profession.rank
                    rows[#rows + 1] = {
                        key = "legacy-profession-" .. tostring(profession.skillLineID),
                        label = string.format("Raise %s to %d", profession.name, checkpoint),
                        detail = string.format("Next profession Legacy checkpoint • %d skill-up%s remaining.", remaining, remaining == 1 and "" or "s"),
                        state = remaining <= 10 and "warning" or "info",
                        icon = profession.icon,
                    }
                end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local section = { id = "legacy", title = "Legacy Progress", rows = rows }
    local after = #rows
    local challengeRows = BuildChallengeRows(activeProfessions)
    for index = 1, #challengeRows do rows[#rows + 1] = challengeRows[index] end
    ns.AttachExploration(section, after)
    return section
end

function ns.InvalidateLegacyChallenges()
    challengeCatalog = nil
end

ns.RegisterProvider("legacy", 20, Build)

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ACHIEVEMENT_EARNED",
    "CRITERIA_UPDATE", "RECEIVED_ACHIEVEMENT_LIST", "MAP_EXPLORATION_UPDATED",
    "TRAIT_CONFIG_LIST_UPDATED", "TRAIT_NODE_CHANGED", "TRAIT_TREE_CHANGED",
}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, id)
    -- Tracker.lua already handles config commits. Also catch late config
    -- loading and resets without rebuilding for previews or unrelated talents.
    if event == "TRAIT_CONFIG_LIST_UPDATED" or event == "TRAIT_NODE_CHANGED" or event == "TRAIT_TREE_CHANGED" then
        if event == "TRAIT_NODE_CHANGED" and PublicNumber(id) ~= WORKING_OVERTIME_NODE then return end
        if event == "TRAIT_TREE_CHANGED" and PublicNumber(id) ~= ProfessionsTreeID() then return end
        local previous = lastOvertimeRank
        if previous ~= nil and ns.GetWorkingOvertimeRank() ~= previous and ns.RequestRefresh then
            ns.RequestRefresh("professions", event)
        end
        return
    end
    ns.InvalidateExploration(event, id)
    -- Tracker.lua already schedules a refresh after a map change. Recheck the
    -- destination in case discovery fired before the player map switched.
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then return end
    if event ~= "MAP_EXPLORATION_UPDATED" then challengeCatalog = nil end
    if ns.RequestRefresh then ns.RequestRefresh("legacy", event) end
end)
