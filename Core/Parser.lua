local _, ns = ...
ns.LegacyChallenges = {}
ns.ReputationStandings = {}

-- Builds reputation standings dynamically from Blizzard globals (works in every client language)
function ns:BuildReputationStandings()
    wipe(ns.ReputationStandings)
    local fallbacks = {
        ["hated"] = 1, ["hostile"] = 2, ["unfriendly"] = 3, ["neutral"] = 4,
        ["friendly"] = 5, ["honored"] = 6, ["revered"] = 7, ["exalted"] = 8,
    }
    for k, v in pairs(fallbacks) do
        ns.ReputationStandings[k] = v
    end

    for i = 1, 8 do
        local label = _G["FACTION_STANDING_LABEL" .. i]
        if label then
            ns.ReputationStandings[string.lower(label)] = i
        end
    end
end

-- Combined dungeon and raid abbreviations -> unique final boss NPC ID(s) (language-independent)
-- Structured catalog for the instance UI (/sagainstances) and automatic keyword detection
ns.InstanceCatalog = {
    -- WoW: Forever Raids
    { cat = "FW_RAID", code = "BD",         name = "The Barrow Deeps (10m)",       lvl = "60",    npcID = 259912, keys = { "bd", "barrow", "barrow deeps" } },
    { cat = "FW_RAID", code = "HS",         name = "Hyjal Summit (20m)",           lvl = "60",    npcID = { 256466, 250079, 256409 }, keys = { "hs", "hyjal", "hyjal summit" } },

    -- WoW: Forever Dungeons
    { cat = "FW_DUNG", code = "HoT",        name = "The Hall of Thanes",           lvl = "13-18", npcID = 261319, keys = { "hot", "thanes" } },
    { cat = "FW_DUNG", code = "RoL",        name = "Ruins of Lordaeron",           lvl = "15-20", npcID = 250657, keys = { "rol", "lordaeron" } },
    { cat = "FW_DUNG", code = "ESW",        name = "Excavation Site: Wetlands",    lvl = "24-29", npcID = 260326, keys = { "esw", "excavation" } },
    { cat = "FW_DUNG", code = "Dal",        name = "City of Dalaran",              lvl = "28-33", npcID = 246020, keys = { "dal", "dalaran" } },
    { cat = "FW_DUNG", code = "TDC",        name = "The Drowned City",             lvl = "35-40", npcID = 260243, keys = { "tdc", "drowned" } },
    { cat = "FW_DUNG", code = "KS",         name = "Krol'dok Stronghold",          lvl = "40-45", npcID = 258968, keys = { "ks", "kroldok" } },
    { cat = "FW_DUNG", code = "Alcaz",      name = "Alcaz Prison",                 lvl = "48-53", npcID = 255707, keys = { "alcaz" } },
    { cat = "FW_DUNG", code = "BMH",        name = "Blackmaw Hold",                lvl = "55-60", npcID = 269111, keys = { "bmh", "blackmaw" } },
    { cat = "FW_DUNG", code = "TST",        name = "The Shaper's Terrace",         lvl = "57-60", npcID = 261809, keys = { "tst", "shapers" } },

    -- Classic Dungeons
    { cat = "CL_DUNG", code = "RFC",        name = "Ragefire Chasm",               lvl = "13-18", npcID = 11520,  keys = { "rfc" } },
    { cat = "CL_DUNG", code = "WC",         name = "Wailing Caverns",              lvl = "17-24", npcID = 3654,   keys = { "wc" } },
    { cat = "CL_DUNG", code = "DM",         name = "The Deadmines",                lvl = "17-26", npcID = 639,    keys = { "dm", "vc" } },
    { cat = "CL_DUNG", code = "SFK",        name = "Shadowfang Keep",              lvl = "22-30", npcID = 4275,   keys = { "sfk" } },
    { cat = "CL_DUNG", code = "BFD",        name = "Blackfathom Deeps",            lvl = "24-32", npcID = 4829,   keys = { "bfd" } },
    { cat = "CL_DUNG", code = "Stocks",     name = "The Stockade",                 lvl = "24-32", npcID = 1716,   keys = { "stocks" } },
    { cat = "CL_DUNG", code = "Gnomer",     name = "Gnomeregan",                   lvl = "29-38", npcID = 7800,   keys = { "gnomer" } },
    { cat = "CL_DUNG", code = "RFK",        name = "Razorfen Kraul",               lvl = "29-38", npcID = 4421,   keys = { "rfk" } },
    { cat = "CL_DUNG", code = "SM:G",       name = "Scarlet Monastery: Graveyard", lvl = "28-38", npcID = 4543,   keys = { "sm:g", "sm:gy" } },
    { cat = "CL_DUNG", code = "SM:Lib",     name = "Scarlet Monastery: Library",   lvl = "29-39", npcID = 6487,   keys = { "sm:lib" } },
    { cat = "CL_DUNG", code = "SM:Arm",     name = "Scarlet Monastery: Armory",    lvl = "32-42", npcID = 3975,   keys = { "sm:arm" } },
    { cat = "CL_DUNG", code = "SM:Cath",    name = "Scarlet Monastery: Cathedral", lvl = "35-45", npcID = 3977,   keys = { "sm:cath" } },
    { cat = "CL_DUNG", code = "RFD",        name = "Razorfen Downs",               lvl = "37-46", npcID = 7358,   keys = { "rfd" } },
    { cat = "CL_DUNG", code = "Ulda",       name = "Uldaman",                      lvl = "41-51", npcID = 2748,   keys = { "ulda" } },
    { cat = "CL_DUNG", code = "ZF",         name = "Zul'Farrak",                   lvl = "44-54", npcID = 7267,   keys = { "zf" } },
    { cat = "CL_DUNG", code = "Mara",       name = "Maraudon",                     lvl = "46-55", npcID = 12201,  keys = { "mara" } },
    { cat = "CL_DUNG", code = "ST",         name = "The Temple of Atal'Hakkar",    lvl = "50-60", npcID = 5709,   keys = { "st" } },
    { cat = "CL_DUNG", code = "BRD",        name = "Blackrock Depths",             lvl = "52-60", npcID = 9019,   keys = { "brd" } },
    { cat = "CL_DUNG", code = "LBRS",       name = "Lower Blackrock Spire",        lvl = "55-60", npcID = 9568,   keys = { "lbrs" } },
    { cat = "CL_DUNG", code = "UBRS",       name = "Upper Blackrock Spire (10m)",  lvl = "58-60", npcID = 10363,  keys = { "ubrs" } },
    { cat = "CL_DUNG", code = "Scholo",     name = "Scholomance",                  lvl = "58-60", npcID = 1853,   keys = { "scholo" } },
    { cat = "CL_DUNG", code = "Strat:Live", name = "Stratholme: Live",             lvl = "58-60", npcID = 10813,  keys = { "strat:live" } },
    { cat = "CL_DUNG", code = "Strat:UD",   name = "Stratholme: Undead",           lvl = "58-60", npcID = 10440,  keys = { "strat:ud" } },
    { cat = "CL_DUNG", code = "DM:E",       name = "Dire Maul: East",              lvl = "55-60", npcID = 11492,  keys = { "dm:e" } },
    { cat = "CL_DUNG", code = "DM:W",       name = "Dire Maul: West",              lvl = "58-60", npcID = 11486,  keys = { "dm:w" } },
    { cat = "CL_DUNG", code = "DM:N",       name = "Dire Maul: North",             lvl = "58-60", npcID = 11501,  keys = { "dm:n" } },

    -- Classic Raids
    { cat = "CL_RAID", code = "MC",         name = "Molten Core (40m)",            lvl = "60",    npcID = 11502,  keys = { "mc", "ragnaros" } },
    { cat = "CL_RAID", code = "Ony",        name = "Onyxia's Lair (40m)",          lvl = "60",    npcID = 10184,  keys = { "ony", "onyxia" } },
    { cat = "CL_RAID", code = "BWL",        name = "Blackwing Lair (40m)",         lvl = "60",    npcID = 11583,  keys = { "bwl", "nefarian" } },
    { cat = "CL_RAID", code = "ZG",         name = "Zul'Gurub (20m)",              lvl = "60",    npcID = 14834,  keys = { "zg", "hakkar" } },
    { cat = "CL_RAID", code = "AQ20",       name = "Ruins of Ahn'Qiraj (20m)",     lvl = "60",    npcID = 15339,  keys = { "aq20", "ossirian" } },
    { cat = "CL_RAID", code = "AQ40",       name = "Temple of Ahn'Qiraj (40m)",    lvl = "60",    npcID = 15727,  keys = { "aq40", "cthun" } },
    { cat = "CL_RAID", code = "Naxx",       name = "Naxxramas (40m)",              lvl = "60",    npcID = 15990,  keys = { "naxx", "kelthuzad" } },
}

-- Builds the lookup table for free-text keywords automatically from the catalog
ns.InstanceBosses = {}
for _, entry in ipairs(ns.InstanceCatalog) do
    for _, key in ipairs(entry.keys) do
        ns.InstanceBosses[key] = entry.npcID
    end
end

-- Reads all current skills and professions from the character skill book
function ns:GetLearnedSkills()
    local skills = {}
    local numSkills = GetNumSkillLines()
    for i = 1, numSkills do
        local skillName, isHeader, _, skillRank = GetSkillLineInfo(i)
        if skillName and not isHeader then
            skills[string.lower(skillName)] = skillRank or 0
        end
    end
    return skills
end

-- Scans Legacy Achievements from the client
function ns:ScanLegacyAchievements()
    wipe(ns.LegacyChallenges)
    local categories = GetCategoryList()
    if not categories then return end

    for _, catID in ipairs(categories) do
        local catTitle = GetCategoryInfo(catID)
        local isLegacyCat = catTitle and string.lower(catTitle):find("legacy")
        local numAchievements = GetCategoryNumAchievements(catID)

        for i = 1, numAchievements do
            local id, name, _, completed = GetAchievementInfo(catID, i)
            if id and name and (isLegacyCat or id >= 60000) then
                table.insert(ns.LegacyChallenges, {
                    id = id,
                    name = name,
                    lowerName = string.lower(name),
                    completed = completed
                })
            end
        end
    end
    table.sort(ns.LegacyChallenges, function(a, b) return a.id < b.id end)
end

-- Extracts an optional #Tag (e.g., "#Dungeon" or "#Farm") from raw input text
local function ExtractTag(input)
    local tag = input:match("#([%w_%-]+)")
    local cleanText = input:gsub("%s*#[%w_%-]+", ""):match("^%s*(.-)%s*$")
    return cleanText, tag
end

-- Parses raw task input, detects smart triggers, and appends the task to the viewed character
function ns:AddTask(rawText)
    local db = ns:GetViewedDB()
    if not db then return end

    local cleanedInput, taskTag = ExtractTag(rawText or "")
    if cleanedInput == "" then return end

    local beforeCount = #db.active
    -- Existing smart-parser logic runs using `cleanedInput` instead of `rawText` ...

    -- Attach extracted tag to the newly created task entry
    if taskTag and #db.active > beforeCount then
        db.active[#db.active].tag = taskTag
    end
end

-- Adds tasks and detects their types intelligently
function ns:AddTask(rawText)
    local db = ns:GetViewedDB()
    if not db then return end
    local isOwnChar = (ns.ViewedCharKey == ns.PlayerCharKey)

    local text = rawText:match("^%s*(.-)%s*$")
    if text == "" then return end
    local lower = string.lower(text)

    -- 1. Explicit ID/prefix imports
    local qId, qLabel = text:match("^quest:(%d+):(.+)$")
    if qId then
        ns:AddActiveTask(db, { type = "quest", id = tonumber(qId), text = qLabel, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end
    local iId, iCount, iLabel = text:match("^item:(%d+):(%d+):(.+)$")
    if iId then
        ns:AddActiveTask(db, { type = "item", id = tonumber(iId), count = tonumber(iCount), text = iLabel, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end
    local aId, aLabel = text:match("^ach:(%d+):(.+)$")
    if aId then
        ns:AddActiveTask(db, { type = "legacy", id = tonumber(aId), text = aLabel, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end
    local bId, bLabel = text:match("^boss:(%d+):(.+)$")
    if bId then
        ns:AddActiveTask(db, { type = "boss", npcID = tonumber(bId), text = bLabel, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end
    local rId, rStanding, rLabel = text:match("^rep:(%d+):([^:]+):(.+)$")
    if rId and ns.ReputationStandings[string.lower(rStanding)] then
        ns:AddActiveTask(db, {
            type = "rep",
            faction = tonumber(rId),
            standing = ns.ReputationStandings[string.lower(rStanding)],
            text = rLabel,
            done = false
        }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end
    local pName, pRank, pLabel = text:match("^prof:([^:]+):(%d+):(.+)$")
    if pName and pRank then
        ns:AddActiveTask(db, {
            type = "prof",
            prof = string.lower(pName),
            rank = tonumber(pRank),
            text = pLabel,
            done = false
        }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end

    -- 2. Dynamic profession detection (including automatic routing to the profession holder)
    local currentSkills = ns:GetLearnedSkills()
    local skillTarget = lower:match("(%d+)")

    if skillTarget then
        -- Case A: The currently viewed character has the profession
        for skillNameLower, _ in pairs(currentSkills) do
            if lower:find(skillNameLower, 1, true) then
                ns:AddActiveTask(db, {
                    type = "prof",
                    prof = skillNameLower,
                    rank = tonumber(skillTarget),
                    text = text,
                    done = false
                }, ns.ViewedCharKey or ns.PlayerCharKey)
                return
            end
        end

        -- Case B: Another character on the account has learned the profession
        if SagaLogDB.chars then
            for charKey, charData in pairs(SagaLogDB.chars) do
                if charData.skills then
                    for skillNameLower, _ in pairs(charData.skills) do
                        if lower:find(skillNameLower, 1, true) then
                            local taskObj = {
                                type = "prof",
                                prof = skillNameLower,
                                rank = tonumber(skillTarget),
                                text = text,
                                done = false
                            }
                            ns:CopyTaskToChar(taskObj, charKey)
                            return
                        end
                    end
                end
            end
        end
    end
    
    -- 3. Dynamic reputation detection based on the client's reputation standings
    for standingWord, standingID in pairs(ns.ReputationStandings) do
        if lower:find(standingWord, 1, true) then
            local cleaned = lower:gsub(standingWord:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"), "")
            cleaned = cleaned:gsub("%f[%w]with%f[^%w]", ""):gsub("%f[%w]at%f[^%w]", ""):gsub("%f[%w]rep%f[^%w]", "")
            cleaned = cleaned:gsub("%f[%w]bei%f[^%w]", ""):gsub("%f[%w]ruf%f[^%w]", "")
            cleaned = cleaned:gsub("[:%-]", " "):match("^%s*(.-)%s*$")

            if cleaned ~= "" then
                ns:AddActiveTask(db, {
                    type = "rep",
                    faction = cleaned,
                    standing = standingID,
                    text = text,
                    done = false
                }, ns.ViewedCharKey or ns.PlayerCharKey)
                return
            end
        end
    end

    -- 4. Level detection
    local localLevelWord = LEVEL and string.lower(LEVEL) or "level"
    local targetLvl = lower:match("level%s*(%d+)") or lower:match("lvl%s*(%d+)") or lower:match(localLevelWord .. "%s*(%d+)")
    if targetLvl then
        ns:AddActiveTask(db, { type = "level", level = tonumber(targetLvl), text = text, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end

    -- 5. Item quantity and name
    local countStr, itemName = text:match("^(%d+)x?%s+(.+)$")
    if countStr and itemName then
        ns:AddActiveTask(db, { type = "item_name", name = string.lower(itemName), count = tonumber(countStr), text = text, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
        return
    end

    -- 6. Legacy Challenges by name
    for _, ach in ipairs(ns.LegacyChallenges) do
        if lower:find(ach.lowerName, 1, true) then
            local alreadyDone = isOwnChar and ach.completed or false
            ns:AddActiveTask(db, { type = "legacy", id = ach.id, text = text, done = alreadyDone }, ns.ViewedCharKey or ns.PlayerCharKey)
            return
        end
    end

    -- 7. Dungeon and raid abbreviations -> NPC ID(s)
    for key, npcTarget in pairs(ns.InstanceBosses) do
        if lower:find("%f[%w_]" .. key:gsub(":", "%%:") .. "%f[^%w_]") then
            ns:AddActiveTask(db, { type = "boss", npcID = npcTarget, text = text, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
            return
        end
    end

    -- 8. Normal text task
    ns:AddActiveTask(db, { type = "text", text = text, done = false }, ns.ViewedCharKey or ns.PlayerCharKey)
end
