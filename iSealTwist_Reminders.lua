local _, iST = ...
local L = iST.L

local FURY_SPELL, OATH_SPELL = 25780, 1328548
local HAMMER_THRESHOLD = 0.20
local HAMMER_REFRESH_SECONDS = 0.05
local BUFF_REFRESH_SECONDS = 0.20
local ABILITY_LAYOUT_REFRESH_SECONDS = 0.50
local FURY_RESTRICTED_READ = "restricted aura lookup unavailable"
local ATTRACTOR_ITEM, CENSER_ITEM, AWARENESS_SPELL = 281371, 275730, 1297774
local WELL_FED_SPELL, WELL_RESTED_SPELL, RESTED_STACK_TARGET = 19705, 429959, 3
local RESTING_SPELL, RESTED_STACK_SECONDS = 1331671, 60
local MEAL_SECONDS = 10
local mealSpellFamilies = {
    [433] = "FOOD", [430] = "DRINK",
    [5004] = "BUFF_FOOD", [5005] = "BUFF_FOOD", [5006] = "BUFF_FOOD", [5007] = "BUFF_FOOD",
    [10256] = "BUFF_FOOD", [24800] = "BUFF_FOOD", [24869] = "BUFF_FOOD", [25660] = "BUFF_FOOD",
    [1225769] = "BUFF_FOOD", [1225771] = "BUFF_FOOD", [1225772] = "BUFF_FOOD", [1225774] = "BUFF_FOOD",
    [1248395] = "BUFF_FOOD", [1249918] = "BUFF_DRINK",
}
local SEAL_IDLE_HIDE_SECONDS = 300
local OWN_BUFF_FILTER = "HELPFUL|PLAYER"
local EXTERNAL_BUFF_FILTER = "HELPFUL|!PLAYER"
local CAPITAL_MAPS = { [1453] = "Alliance", [1454] = "Horde", [1455] = "Alliance",
    [1456] = "Horde", [1457] = "Alliance", [1458] = "Horde" }
local ABILITY_COOLDOWN_MODES = { HIDE = true, TIMER = true, GRAY_TIMER = true, GRAY = true }
local NO_GLOWS = {}

iST.AbilityReminderKinds = { "HAMMER", "JUDGEMENT", "HOLY_STRIKE", "CONSECRATION", "HOLY_SHIELD", "RECKONING", "SWIFT_JUDGEMENT", "HOLY_SHOCK", "DIVINE_FAVOR", "SELF_FLASH", "SELF_HOLY_LIGHT" }
iST.AbilityReminders = {
    HAMMER = { ranks = iST.HammerOfWrathRanks, healthBelow = HAMMER_THRESHOLD, x = 0, y = 100 },
    JUDGEMENT = { ranks = { 20271 }, needsSeal = true, ready = true, cooldownMode = "TIMER", x = 0, y = 144 },
    HOLY_STRIKE = { ranks = { 10333, 10332, 5569, 2495, 680, 1866, 678, 679 }, ready = true, cooldownMode = "TIMER", x = 0, y = 232 },
    CONSECRATION = { ranks = { 20924, 20923, 20922, 20116, 26573 }, ready = true, noTargetRange = true,
        cooldownMode = "TIMER", x = 0, y = 276 },
    HOLY_SHIELD = { ranks = { 1239570, 20928, 20927, 20925 }, talent = 20925, aura = true,
        maxCharges = 4, x = -210, y = 100 },
    RECKONING = { ranks = { 1326084 }, talent = 20177, aura = true, passiveAura = true,
        maxCharges = 4, x = -210, y = 150 },
    SWIFT_JUDGEMENT = { ranks = { 1310994 }, talent = 1310994, needsSeal = true, ready = true, x = 0, y = 188 },
    HOLY_SHOCK = { ranks = { 20930, 20929, 20473, 1311606 }, talent = 1311606, healOrDamage = true, healthBelow = 1, x = 210, y = 100 },
    DIVINE_FAVOR = { ranks = { 20216 }, talent = 20216, aura = true, x = 210, y = 144 },
    SELF_FLASH = { ranks = { 19943, 19942, 19941, 19940, 19939, 19750 }, selfHeal = true,
        healthBelow = 0.6, noTargetRange = true, x = -210, y = 194 },
    SELF_HOLY_LIGHT = { ranks = { 25292, 10329, 10328, 3472, 1042, 1026, 647, 639, 635 }, selfHeal = true,
        healthBelow = 0.6, noTargetRange = true, x = -210, y = 238 },
}
local activeAbilityTalents, abilityTalentsComplete, talentRefreshPending
local activeBlessingSpec

iST.ReminderDefaults = {
    FURY = { enabled = false, showIcon = true, showTime = true, locked = true, scale = 1,
        warningSeconds = 60, protOnly = false, dungeonsOnly = false, partyOnly = false,
        hideInBattlegrounds = false,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Sharp Pulse",
        point = { "CENTER", "CENTER", -180, -120 } },
    SEAL = { enabled = false, showIcon = true, showTime = true, locked = true, scale = 1,
        warningSeconds = 5, onlyInCombat = false, hideAfterIdle = false,
        hideInBattlegrounds = false,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Alert Tick",
        point = { "CENTER", "CENTER", 180, -120 } },
    BLESSING = { enabled = false, showIcon = true, showTime = true, scale = 1,
        warningSeconds = 60, onlyInCombat = false, spell = "MIGHT", secondarySpell = "PRIMARY",
        hideInBattlegrounds = false,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", -180, -165 } },
    AURA = { enabled = false, showIcon = true, showTime = false, scale = 1,
        warningSeconds = 0, onlyInCombat = false, spell = "ANY",
        hideInBattlegrounds = false,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", 180, -165 } },
    OATH = { enabled = false, showIcon = true, showTime = true, scale = 1,
        warningSeconds = 60, onlyInCombat = false, hideInBattlegrounds = false,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", 210, 190 } },
    AWARENESS = { enabled = false, showIcon = true, showTime = true, scale = 1,
        warningSeconds = 60, hideInCombat = true,
        hideInBattlegrounds = true,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", 0, -200 } },
    WELL_FED = { enabled = false, showIcon = true, showTime = true, scale = 1,
        warningSeconds = 60, hideInCombat = true,
        hideInBattlegrounds = true,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", 0, -238 } },
    WELL_RESTED = { enabled = false, showIcon = true, showTime = true, scale = 1,
        warningSeconds = 0, hideInCombat = true,
        hideInBattlegrounds = true,
        hideOnTaxi = false, hideWhileDead = true, hideInCapitals = false, hideOnFishingPole = true,
        soundExpiring = false, soundMissing = false, soundChoice = "FILE:Soft Chime",
        point = { "CENTER", "CENTER", 0, -276 } },
}

iST.BuffReminderKinds = { "FURY", "SEAL", "BLESSING", "AURA", "OATH", "WELL_FED", "AWARENESS", "WELL_RESTED" }
iST.ReminderKinds = { unpack(iST.BuffReminderKinds) }
for _, kind in ipairs(iST.AbilityReminderKinds) do
    local ability = iST.AbilityReminders[kind]
    iST.ReminderKinds[#iST.ReminderKinds + 1] = kind
    iST.ReminderDefaults[kind] = {
        enabled = false, showIcon = true, showText = true, scale = 1,
        glowReminder = false, glowActionButton = false,
        onlyInCombat = kind ~= "HAMMER" and not ability.aura,
        cooldownMode = ability.cooldownMode or "HIDE",
        hideInBattlegrounds = false,
        point = { "CENTER", "CENTER", ability.x, ability.y },
    }
    if ability.maxCharges and not ability.passiveAura then
        iST.ReminderDefaults[kind].showChargeLines = false
        iST.ReminderDefaults[kind].chargeArcSide = "BOTH"
        iST.ReminderDefaults[kind].chargeArcScale = 1
        iST.ReminderDefaults[kind].chargeArcColor = { r = 1, g = 0.78, b = 0.28, a = 1 }
    end
    if ability.selfHeal then
        iST.ReminderDefaults[kind].healthThreshold = 60
    end
end
for _, defaults in pairs(iST.ReminderDefaults) do
    defaults.hideWhileMounted = true
end
iST.ReminderDefaults.HAMMER.retOnly = false
iST.ReminderDefaults.HAMMER.hideBlizzardAlert = false
iST.GenericReminderKinds = { WELL_FED = true, AWARENESS = true, WELL_RESTED = true }
local reminderTitles = {
    FURY = "ReminderFury", SEAL = "ReminderSeal", BLESSING = "ReminderBlessing", AURA = "ReminderAura",
    HAMMER = "ReminderHammer", JUDGEMENT = "ReminderJudgement", SWIFT_JUDGEMENT = "ReminderSwiftJudgement",
    HOLY_STRIKE = "ReminderHolyStrike", CONSECRATION = "ReminderConsecration",
    HOLY_SHIELD = "ReminderHolyShield", RECKONING = "ReminderReckoning", HOLY_SHOCK = "ReminderHolyShock", DIVINE_FAVOR = "ReminderDivineFavor",
    OATH = "ReminderOath", SELF_FLASH = "ReminderSelfFlash", SELF_HOLY_LIGHT = "ReminderSelfHolyLight",
    AWARENESS = "ReminderAwareness", WELL_FED = "ReminderWellFed", WELL_RESTED = "ReminderWellRested",
}
local remindersBySpell = {
    BLESSING = {
        { key = "MIGHT", name = "Blessing of Might", id = 19740, greater = 25782,
            rankIDs = { 19834, 19835, 19836, 19837, 19838, 25291, 25916 } },
        { key = "WISDOM", name = "Blessing of Wisdom", id = 19742, greater = 25894,
            rankIDs = { 19850, 19852, 19853, 19854, 25290, 25918 } },
        { key = "KINGS", name = "Blessing of Kings", id = 20217, greater = 25898 },
    },
    AURA = {
        { key = "DEVOTION", name = "Devotion Aura", id = 465,
            rankIDs = { 10290, 643, 10291, 1032, 10292, 10293 } },
        { key = "RETRIBUTION", name = "Retribution Aura", id = 7294,
            rankIDs = { 10298, 10299, 10300, 10301 } },
        { key = "CONCENTRATION", name = "Concentration Aura", id = 19746 },
        { key = "SHADOW", name = "Shadow Resistance Aura", id = 19876, rankIDs = { 19895, 19896 } },
        { key = "FROST", name = "Frost Resistance Aura", id = 19888, rankIDs = { 19897, 19898 } },
        { key = "FIRE", name = "Fire Resistance Aura", id = 19891, rankIDs = { 19899, 19900 } },
    },
    AWARENESS = { { key = "AWARENESS", id = AWARENESS_SPELL } },
    WELL_FED = { { key = "WELL_FED", id = WELL_FED_SPELL } },
    WELL_RESTED = { { key = "WELL_RESTED", id = WELL_RESTED_SPELL } },
}

local function secret(value) return issecretvalue and issecretvalue(value) end
local function number(value)
    return not secret(value) and type(value) == "number" and value == value and value > -math.huge and value < math.huge
end
local function readableResults(ok, ...)
    if not ok then return nil end
    for index = 1, select("#", ...) do
        local value = select(index, ...)
        if secret(value) then return nil end
    end
    return ...
end
local function read(callback, ...)
    if type(callback) ~= "function" then return nil end
    return readableResults(pcall(callback, ...))
end

local MAIN_HAND_SLOT = INVSLOT_MAINHAND or 16
local WEAPON_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2
local FISHING_POLE_SUBCLASS = Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole or 20
local fishingPoleEquipped, nextFishingPoleCheckAt = nil, 0

local function IsFishingPoleEquipped(now)
    if fishingPoleEquipped ~= nil then return fishingPoleEquipped end
    if now < nextFishingPoleCheckAt then return false end
    nextFishingPoleCheckAt = now + 1

    local ok, itemID = pcall(GetInventoryItemID, "player", MAIN_HAND_SLOT)
    if not ok or secret(itemID) then return false end
    if not itemID or itemID == 0 then
        fishingPoleEquipped = false
        return false
    end
    if not number(itemID) then return false end
    local getItemInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local infoOK, _, _, _, _, _, classID, subclassID = pcall(getItemInfo, itemID)
    if infoOK and number(classID) and number(subclassID) then
        fishingPoleEquipped = classID == WEAPON_CLASS and subclassID == FISHING_POLE_SUBCLASS
    end
    return fishingPoleEquipped == true
end

local reminderInstanceType
local function GetReminderInstanceType()
    if reminderInstanceType == nil then
        local inInstance, kind = read(IsInInstance)
        if inInstance == false then
            reminderInstanceType = "none"
        elseif inInstance == true and type(kind) == "string" then
            reminderInstanceType = kind
        end
    end
    return reminderInstanceType
end

local function HiddenInBattleground(settings)
    return settings.hideInBattlegrounds and GetReminderInstanceType() == "pvp"
end

local function ReplacesBlizzardHammerAlert()
    local settings = iSTSettings and iSTSettings.reminders and iSTSettings.reminders.HAMMER
    return settings and iSTSettings.enabled and settings.enabled and settings.hideBlizzardAlert
        and not HiddenInBattleground(settings)
end

local function CanHideBlizzardHammerAlert()
    if not ReplacesBlizzardHammerAlert() then return false end
    local hammer = iST.ReminderFrames and iST.ReminderFrames.HAMMER
    if not hammer or not number(hammer.abilityRank) then return false end
    -- Blizzard can render the prompt before iST receives the target update.
    local settings = iSTSettings.reminders.HAMMER
    if settings.retOnly and iST.State.ReminderTalentTree ~= "RETRIBUTION" then return false end
    return not settings.onlyInCombat or read(InCombatLockdown) == true or read(UnitAffectingCombat, "player") == true
end

local pendingSpellAlert
local function HideBlizzardHammerAlert(combatText, message, _, _, _, _, displayType)
    pendingSpellAlert = nil
    if not CanHideBlizzardHammerAlert() then return end

    local lines = combatText.activeFontStrings
    local line = lines and lines[#lines]
    if not line then return end
    if secret(message) then
        if not secret(displayType) and displayType == "crit" and line.scrollTime == 0 then pendingSpellAlert = line end
        return
    end

    local name = iST.ReminderFrames.HAMMER.spellName
    if type(message) ~= "string" or not name or not message:find(name, 1, true) then return end
    local label = message:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    label = label:match("^<%s*(.-)%s*>$") or label
    if (label == name or label == name .. "!") and read(line.GetText, line) == message then
        pcall(line.Hide, line)
    end
end

local function HideRestrictedSpellAlert(combatText, event, category)
    local line = pendingSpellAlert
    pendingSpellAlert = nil
    -- Forever exposes the event category even when the displayed spell name is restricted.
    local lines = combatText.activeFontStrings
    if line and lines and lines[#lines] == line and line.scrollTime == 0
        and event == "COMBAT_TEXT_UPDATE" and not secret(category) and category == "SPELL_ACTIVE" then
        pcall(line.Hide, line)
    end
end

local hookedCombatText
function iST:ConfigureBlizzardHammerAlert()
    if not ReplacesBlizzardHammerAlert() then return end
    local frame = _G.CombatText
    if frame and frame ~= hookedCombatText and type(frame.AddMessage) == "function" and type(frame.HookScript) == "function"
        and type(frame.activeFontStrings) == "table" and type(hooksecurefunc) == "function"
        and pcall(frame.HookScript, frame, "OnEvent", HideRestrictedSpellAlert)
        and pcall(hooksecurefunc, frame, "AddMessage", HideBlizzardHammerAlert) then
        hookedCombatText = frame
    end
end

local function buffRemindersEnabled()
    for _, kind in ipairs(iST.BuffReminderKinds) do
        local settings = iSTSettings and iSTSettings.reminders and iSTSettings.reminders[kind]
        if settings and settings.enabled then return true end
    end
    return false
end

local function paladinRemindersEnabled()
    if not iSTSettings.enabled then return false end
    if not iSTSettings.onlyAsPaladin then return true end
    local _, class = read(UnitClass, "player")
    return class == "PALADIN"
end

local function furySpecAllowed(settings)
    return settings.enabled and (not settings.protOnly or iST.State.ReminderTalentTree == "PROTECTION")
end

function iST:CanPlayReminderSound()
    if not C_PvP then return true end
    local inInstance, instanceType = read(IsInInstance)
    if inInstance ~= true or (instanceType ~= "pvp" and instanceType ~= "arena") then return true end
    if read(C_PvP.IsMatchComplete) == true then
        self.State.ReminderMatchComplete = true
        return false
    end
    return read(C_PvP.IsMatchActive) ~= false
end

local previewUntil, nextTalentTreeRead = {}, 0
local lastSealCombatAt = GetTime()
local capitalMap, nextCapitalCheck = nil, 0
local awarenessItem, playerLevel
local awarenessItemLabels = { [ATTRACTOR_ITEM] = "ReminderAttractorItem", [CENSER_ITEM] = "ReminderCenserItem" }
local awarenessItemNames = {}

function iST:CanUseWellRestedReminder()
    if not playerLevel then
        local level = read(UnitLevel, "player")
        if number(level) and level > 0 then playerLevel = level end
    end
    return playerLevel ~= nil and playerLevel < 60
end

function iST:HasEnabledGenericReminder()
    local reminders = iSTSettings.reminders or {}
    for kind in pairs(self.GenericReminderKinds) do
        if reminders[kind] and reminders[kind].enabled
            and (kind ~= "WELL_RESTED" or self:CanUseWellRestedReminder()) then return true end
    end
    return false
end

local function CanShowAwarenessReminder()
    if GetReminderInstanceType() ~= "party" then return false end
    if awarenessItem == nil then
        local getCount = C_Item and C_Item.GetItemCount or GetItemCount
        local attractors = read(getCount, ATTRACTOR_ITEM, false)
        if number(attractors) and attractors > 0 then
            awarenessItem = ATTRACTOR_ITEM
        else
            local censers = read(getCount, CENSER_ITEM, false)
            if number(censers) and censers > 0 then awarenessItem = CENSER_ITEM
            elseif number(attractors) and number(censers) then awarenessItem = false end
        end
    end
    return type(awarenessItem) == "number"
end

local function inCapital(now)
    if now < nextCapitalCheck then return capitalMap == true end
    nextCapitalCheck = now + 2
    local mapAPI = C_Map
    local mapID = read(mapAPI and mapAPI.GetBestMapForUnit, "player")
    if not number(mapID) then return capitalMap == true end
    local faction = read(UnitFactionGroup, "player")
    if faction ~= "Alliance" and faction ~= "Horde" then capitalMap = false; return false end
    for _ = 1, 6 do
        if CAPITAL_MAPS[mapID] then
            capitalMap = CAPITAL_MAPS[mapID] == faction
            return capitalMap
        end
        local info = read(mapAPI and mapAPI.GetMapInfo, mapID)
        if type(info) ~= "table" then break end
        local parentID = read(function() return info.parentMapID end)
        if not number(parentID) or parentID <= 0 or parentID == mapID then break end
        mapID = parentID
    end
    capitalMap = false
    return false
end
local worker = CreateFrame("Frame")
worker:Hide()
local elapsed = 0
local nextAbilityLayoutAt = 0

function iST:GetReminderTitle(kind)
    return L[reminderTitles[kind]]
end

function iST:GetAbilityReminderDescription(kind)
    return L[reminderTitles[kind] .. "Desc"]
end

function iST:GetReminderSpellOptions(kind)
    local options = { { value = "ANY", text = L["ReminderAny" .. kind] } }
    for _, spell in ipairs(remindersBySpell[kind] or {}) do
        options[#options + 1] = {
            value = spell.key, text = read(C_Spell and C_Spell.GetSpellName, spell.id) or spell.name,
        }
    end
    return options
end

local function NormalizeReminderSpell(kind, selection, fallback)
    if selection == "ANY" then return selection end
    for _, spell in ipairs(remindersBySpell[kind]) do
        if spell.key == selection then return selection end
    end
    return fallback
end

function iST:InitializeReminderSettings()
    if type(iSTSettings.reminders) ~= "table" then iSTSettings.reminders = {} end
    for kind, defaults in pairs(self.ReminderDefaults) do
        local settings = iSTSettings.reminders[kind]
        if type(settings) ~= "table" then settings = {}; iSTSettings.reminders[kind] = settings end
        for key, value in pairs(defaults) do
            if settings[key] == nil then
                if type(value) == "table" then
                    settings[key] = {}
                    for field, default in pairs(value) do settings[key][field] = default end
                else settings[key] = value end
            end
            if type(value) == "boolean" and type(settings[key]) ~= "boolean" then settings[key] = value end
        end
        local ability = self.AbilityReminders[kind]
        if ability then
            if ability.selfHeal then
                if not number(settings.healthThreshold) then settings.healthThreshold = defaults.healthThreshold end
                settings.healthThreshold = math.max(10, math.min(95, settings.healthThreshold))
            end
            settings.hideOnTaxi, settings.hideWhileDead, settings.hideInCapitals = nil, nil, nil
            if not (settings.showIcon or settings.showText) then settings.showText = true end
            if ability.passiveAura then
                settings.glowActionButton, settings.cooldownMode = false, "HIDE"
            end
            if not ABILITY_COOLDOWN_MODES[settings.cooldownMode] then settings.cooldownMode = defaults.cooldownMode end
            if ability.maxCharges and not ability.passiveAura then
                if settings.chargeArcSide ~= "LEFT" and settings.chargeArcSide ~= "RIGHT" then
                    settings.chargeArcSide = "BOTH"
                end
                if not number(settings.chargeArcScale) then settings.chargeArcScale = defaults.chargeArcScale end
                settings.chargeArcScale = math.max(0.5, math.min(1.5, settings.chargeArcScale))
                local color = type(settings.chargeArcColor) == "table" and settings.chargeArcColor or {}
                for channel, default in pairs(defaults.chargeArcColor) do
                    color[channel] = number(color[channel]) and math.max(0, math.min(1, color[channel])) or default
                end
                settings.chargeArcColor = color
            end
        end
        if kind == "OATH" then
            settings.auraUnit, settings.showText, settings.glowReminder = nil, nil, nil
            settings.glowActionButton, settings.cooldownMode = nil, nil
        end
        if not number(settings.scale) then settings.scale = defaults.scale end
        settings.scale = math.max(0.5, math.min(3, settings.scale))
        if defaults.warningSeconds then
            if not number(settings.warningSeconds) then settings.warningSeconds = defaults.warningSeconds end
            settings.warningSeconds = math.max(0, math.min(kind == "SEAL" and 30 or 600, settings.warningSeconds))
        end
        if defaults.soundChoice and not self:IsSoundChoiceValid(settings.soundChoice) then
            settings.soundChoice = defaults.soundChoice
        end
        if defaults.spell then settings.spell = NormalizeReminderSpell(kind, settings.spell, defaults.spell) end
        if kind == "BLESSING" then
            settings.secondarySpell = NormalizeReminderSpell(kind, settings.secondarySpell, defaults.secondarySpell)
        end
        local anchors = { CENTER = true, TOP = true, BOTTOM = true, LEFT = true, RIGHT = true,
            TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true }
        local point = settings.point
        if type(point) ~= "table" or not anchors[point[1]] or not anchors[point[2]]
            or not number(point[3]) or not number(point[4]) then settings.point = { unpack(defaults.point) } end
    end
end

local function RefreshBlessingSpec()
    local group = read(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup, false, false)
    if group == 1 or group == 2 then
        activeBlessingSpec = group
    elseif not activeBlessingSpec then
        activeBlessingSpec = 1
    end
end

local function GetBlessingSelection(settings)
    if settings.secondarySpell ~= "PRIMARY" then
        if not activeBlessingSpec then RefreshBlessingSpec() end
        if activeBlessingSpec == 2 then return settings.secondarySpell end
    end
    return settings.spell
end

local function refreshReminderTalentTree()
    local state = iST.State
    local _, class = read(UnitClass, "player")
    if not class then return end
    if class ~= "PALADIN" then
        state.ReminderTalentTree = "NONE"
        return
    end
    local configID = read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not number(configID) then return end
    local traits = C_Traits
    if not traits or type(traits.GetGroupDisplayInfoByTreeID) ~= "function" then return end
    local ok, points = pcall(function()
        local config = traits.GetConfigInfo(configID)
        if secret(config) or type(config) ~= "table" then return nil end
        local treeIDs = config.treeIDs
        if secret(treeIDs) or type(treeIDs) ~= "table" or not number(treeIDs[1]) then return nil end
        local treeID = treeIDs[1]
        local groups = traits.GetGroupDisplayInfoByTreeID(treeID)
        if secret(groups) or type(groups) ~= "table" or #groups < 3 then return nil end
        table.sort(groups, function(a, b) return a.orderIndex < b.orderIndex end)
        local groupIndex, result = {}, { 0, 0, 0 }
        for index = 1, 3 do
            local info = groups[index]
            if secret(info) or not number(info.groupID) then return nil end
            groupIndex[info.groupID] = index
        end
        local nodes = traits.GetTreeNodes(treeID)
        if secret(nodes) or type(nodes) ~= "table" or #nodes == 0 then return nil end
        local hasNode = false
        for _, nodeID in ipairs(nodes) do
            if not number(nodeID) then return nil end
            local node = traits.GetNodeInfo(configID, nodeID)
            if secret(node) then return nil end
            if node then hasNode = true end
            if node and node.isVisible and node.entryIDs and node.entryIDs[1] then
                local rank = node.activeRank or node.currentRank
                if not number(rank) then return nil end
                if rank > 0 then
                    local memberships = node.groupIDs
                    if secret(memberships) or type(memberships) ~= "table" then return nil end
                    for _, groupID in ipairs(memberships) do
                        local index = groupIndex[groupID]
                        if index then result[index] = result[index] + rank; break end
                    end
                end
            end
        end
        return hasNode and result or nil
    end)
    if not ok or not points then return end
    local holy, protection, retribution = unpack(points)
    state.ReminderTalentTree = (holy > protection and holy > retribution and "HOLY")
        or (protection > holy and protection > retribution and "PROTECTION")
        or (retribution > holy and retribution > protection and "RETRIBUTION")
        or "NONE"
    local fury = iSTSettings.reminders.FURY
    if iSTSettings.debugMode and fury.enabled and fury.protOnly then
        local group = read(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup, false, false)
        local message = string.format(
            "Righteous Fury reminder: config %d, group %s. Holy %d / Protection %d / Retribution %d. Protection filter %s.",
            configID, tostring(number(group) and group or "?"), holy, protection, retribution,
            state.ReminderTalentTree == "PROTECTION" and "matched" or "not matched")
        if state.ReminderProtectionDebugMessage ~= message then
            state.ReminderProtectionDebugMessage = message
            iST:DebugMsg(message, 3)
        end
    end
end

local function furyScanAllowed()
    return read(InCombatLockdown) == false and read(UnitAffectingCombat, "player") == false
end

local function queryAura(callback, ...)
    if type(callback) ~= "function" then return nil, false end
    local ok, aura = pcall(callback, ...)
    if not ok or secret(aura) or (aura ~= nil and type(aura) ~= "table") then return nil, false end
    return aura, true
end

local function BuildBuffWatch(kind, selection)
    local api = C_Spell or {}
    local spells = remindersBySpell[kind]
    local watch = { selection = selection, names = {}, ids = {}, auras = {}, familyCount = #spells }
    watch.anyCaster = iST.GenericReminderKinds[kind] == true
    watch.allowOwnAlternative = kind == "BLESSING" or kind == "AURA"
    watch.minimumStacks = kind == "WELL_RESTED" and RESTED_STACK_TARGET or nil
    watch.title = watch.anyCaster and iST:GetReminderTitle(kind) or L["ReminderAny" .. kind]
    for _, spell in ipairs(spells) do
        local name = read(api.GetSpellName, spell.id) or spell.name or watch.title
        if not watch.minimumStacks then watch.names[name] = spell.key end
        watch.ids[spell.id] = spell.key
        if spell.greater then
            local greater = read(api.GetSpellName, spell.greater) or ("Greater " .. spell.name)
            watch.names[greater], watch.ids[spell.greater] = spell.key, spell.key
        end
        if spell.rankIDs then
            for _, id in ipairs(spell.rankIDs) do watch.ids[id] = spell.key end
        end
        if selection == "ANY" or selection == spell.key then
            if selection ~= "ANY" then watch.title = name end
            watch.icon = watch.icon or read(api.GetSpellTexture, spell.id)
        end
    end
    return watch
end

local function IsSelfCast(aura, instanceID, previousOwner)
    local caster = read(function() return aura.sourceUnit end)
    if caster == "player" then return true end
    if type(caster) == "string" and caster ~= "" then
        local own = read(UnitIsUnit, caster, "player")
        if type(own) == "boolean" then return own end
    end
    local own = read(function() return aura.isFromPlayerOrPlayerPet end)
    if type(own) == "boolean" then return own end
    if previousOwner ~= nil then return previousOwner end
    if instanceID then
        local check = C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID
        local filtered = read(check, "player", instanceID, OWN_BUFF_FILTER)
        if type(filtered) == "boolean" then return not filtered end
        if read(check, "player", instanceID, EXTERNAL_BUFF_FILTER) == false then return false end
    end
end

local buffWatches = {}
local nextBuffScan = 0
local oathScan = { nextAt = 0 }
local function BuildEatingWatch()
    local names = {}
    for _, id in ipairs({ 433, 430, 1248395, 1249918 }) do
        local name = read(C_Spell and C_Spell.GetSpellName, id)
        if type(name) == "string" then names[name] = mealSpellFamilies[id] end
    end
    return { ids = mealSpellFamilies, names = names, auras = {}, anyCaster = true }
end

local function BuffReminderVisible(kind, settings, paladinVisible)
    local allowed = iST.GenericReminderKinds[kind] and iSTSettings.enabled or paladinVisible
    return allowed and not HiddenInBattleground(settings)
end

local function SyncBuffWatches(paladinVisible, restedEligible)
    for kind in pairs(remindersBySpell) do
        local settings = iSTSettings.reminders[kind]
        local watch = buffWatches[kind]
        local visible = BuffReminderVisible(kind, settings, paladinVisible)
        if not visible or not settings.enabled or (kind == "WELL_RESTED" and not restedEligible) then
            buffWatches[kind] = nil
            if kind == "BLESSING" then activeBlessingSpec = nil end
        else
            local selection = kind == "BLESSING" and GetBlessingSelection(settings) or settings.spell or kind
            if not watch or watch.selection ~= selection then
                buffWatches[kind] = BuildBuffWatch(kind, selection)
                nextBuffScan = 0
            end
        end
    end
    if restedEligible and iSTSettings.reminders.WELL_RESTED.showTime then
        if not buffWatches.RESTING then
            buffWatches.RESTING = { ids = { [RESTING_SPELL] = "RESTING" }, names = {}, auras = {}, anyCaster = true }
            nextBuffScan = 0
        end
    else
        buffWatches.RESTING = nil
    end
    if buffWatches.WELL_FED and iSTSettings.reminders.WELL_FED.showTime then
        if not buffWatches.EATING then
            buffWatches.EATING = BuildEatingWatch()
            nextBuffScan = 0
        end
    else
        buffWatches.EATING = nil
    end
end

local function ObserveBuffAura(aura, seen, instanceID, ownKind, ownFamily)
    if secret(aura) or type(aura) ~= "table" then return false end
    local name = read(function() return aura.name end)
    local id = read(function() return aura.spellId end)
    instanceID = instanceID or read(function() return aura.auraInstanceID end)
    if not number(instanceID) or instanceID <= 0 then instanceID = nil end
    local identified = type(name) == "string" or number(id)
    local matched = false

    for kind, watch in pairs(buffWatches) do
        local previous = instanceID and watch.auras[instanceID]
        local ownMatch = kind == ownKind and ownFamily
        local family = ownMatch or watch.ids[id] or watch.names[name] or (not identified and previous and previous.family)
        if family then
            matched = true
            local selfCast = watch.anyCaster or ownMatch and true or IsSelfCast(aura, instanceID, previous and previous.selfCast)
            local fallbackKey = family .. ":" .. tostring(selfCast)
            local key = instanceID or fallbackKey
            previous = previous or watch.auras[fallbackKey]
            local expires = read(function() return aura.expirationTime end)
            local icon = read(function() return aura.icon end)
            local stacks, startedAt
            if watch.minimumStacks then
                local applications = read(function() return aura.applications end)
                stacks = number(applications) and math.max(1, applications) or (previous and previous.stacks)
            end
            if kind == "RESTING" or kind == "EATING" then
                startedAt = previous and previous.startedAt or GetTime()
                if kind == "EATING" and number(expires) and expires > 0 then
                    local duration = read(function() return aura.duration end)
                    if number(duration) and duration > 0 and expires >= duration then startedAt = expires - duration end
                end
            end
            if instanceID then watch.auras[fallbackKey] = nil end
            if selfCast == true then
                watch.known = true
                -- One Blessing and one Aura per Paladin can be active on the player.
                for oldKey, other in pairs(watch.auras) do
                    if oldKey ~= key and other.selfCast == true and (kind ~= "EATING" or other.family == family) then
                        watch.auras[oldKey] = nil
                    end
                end
            end
            watch.auras[key] = { family = family, selfCast = selfCast, stacks = stacks,
                expires = number(expires) and expires or (previous and previous.expires),
                icon = icon or (previous and previous.icon),
                startedAt = startedAt }
            if seen then seen[kind][key] = true end
        end
    end
    return identified, matched
end

local paladinBuffKinds = { "BLESSING", "AURA" }
local function ConfirmOwnSelectedBuffs(seen)
    local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
    if type(lookup) ~= "function" then return end
    for _, kind in ipairs(paladinBuffKinds) do
        local watch = buffWatches[kind]
        if watch and watch.selection ~= "ANY" then
            local confirmed
            for key in pairs(seen[kind]) do
                local aura = watch.auras[key]
                if aura and aura.family == watch.selection and aura.selfCast then
                    confirmed = true
                    break
                end
            end
            if not confirmed then
                -- A player-only lookup can confirm the selected buff even when
                -- its caster fields are missing from the general buff list.
                for name, family in pairs(watch.names) do
                    if family == watch.selection then
                        local aura = queryAura(lookup, "player", name, OWN_BUFF_FILTER)
                        if aura then
                            ObserveBuffAura(aura, seen, nil, kind, family)
                            break
                        end
                    end
                end
            end
        end
    end
end

local function scanBuffReminders(now, inCombat, auraRestricted, awarenessEligible)
    if not (awarenessEligible or buffWatches.BLESSING or buffWatches.AURA
        or buffWatches.WELL_FED or buffWatches.WELL_RESTED) or now < nextBuffScan then return end
    nextBuffScan = now + 1
    local seen = {}
    for kind in pairs(buffWatches) do seen[kind] = {} end
    local identifiedAll, sawAura, complete = true, false, false
    local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for index = 1, 255 do
        local aura, readable = queryAura(lookup, "player", index, "HELPFUL")
        if not readable then break end
        if not aura then
            -- A restricted combat scan can end without exposing any buffs.
            complete = identifiedAll and not auraRestricted and (not inCombat or sawAura)
            break
        end
        sawAura = true
        if not ObserveBuffAura(aura, seen) then identifiedAll = false end
    end
    if not auraRestricted then ConfirmOwnSelectedBuffs(seen) end
    if not complete then return end
    for kind, watch in pairs(buffWatches) do
        watch.known = true
        for key in pairs(watch.auras) do
            if not seen[kind][key] then watch.auras[key] = nil end
        end
    end
end

local function UpdateBuffAuras(info)
    if not next(buffWatches) then return false end
    local changed = read(function() return info.isFullUpdate end) == true
    if changed then nextBuffScan = 0 end
    local removed = read(function() return info.removedAuraInstanceIDs end)
    if type(removed) == "table" then
        for _, id in ipairs(removed) do
            if number(id) then
                for _, watch in pairs(buffWatches) do
                    if watch.auras[id] then
                        watch.auras[id] = nil
                        changed = true
                    end
                end
            end
        end
    end
    local added = read(function() return info.addedAuras end)
    if type(added) == "table" then
        for _, aura in ipairs(added) do
            local _, matched = ObserveBuffAura(aura)
            changed = changed or matched
        end
    end
    local updated = read(function() return info.updatedAuraInstanceIDs end)
    if type(updated) == "table" then
        local lookup = C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID
        for _, id in ipairs(updated) do
            if number(id) then
                local _, matched = ObserveBuffAura(queryAura(lookup, "player", id), nil, id)
                changed = changed or matched
            end
        end
    end
    return changed
end

local function GetBuffStatus(watch, now, auraRestricted)
    local covered, count = {}, 0
    local activeAura, unknownCaster, ownAlternative
    for _, aura in pairs(watch.auras) do
        local expires, family = aura.expires, aura.family
        if not expires or expires == 0 or expires > now then
            if not covered[family] then
                covered[family] = true
                count = count + 1
            end
            if watch.selection == "ANY" or watch.selection == family then
                if aura.selfCast == true then activeAura = aura
                elseif aura.selfCast == nil then unknownCaster = true end
            elseif aura.selfCast == true then
                ownAlternative = true
            end
        end
    end
    if activeAura then return true, true, activeAura.expires, activeAura.icon, nil, activeAura.stacks end
    if count == watch.familyCount or (watch.allowOwnAlternative and covered[watch.selection] and ownAlternative) then
        return true, true
    end
    return watch.known and not unknownCaster and not auraRestricted, false, nil, nil, covered[watch.selection], nil, unknownCaster
end

local function GetSleepingBagTime(now, stacks, expires)
    local watch = buffWatches.RESTING
    if not watch then return end
    local _, aura = next(watch.auras)
    if not aura or (aura.expires and aura.expires > 0 and aura.expires <= now) then
        watch.restingSince, watch.nextStackAt, watch.lastStacks = nil, nil, nil
        watch.refreshing, watch.refreshFrom = nil, nil
        return
    end
    -- Start the first minute when Resting appears, then restart it when a stack lands.
    if watch.restingSince ~= aura.startedAt then
        watch.restingSince = aura.startedAt
        watch.nextStackAt = aura.startedAt + RESTED_STACK_SECONDS
        watch.refreshing = stacks >= RESTED_STACK_TARGET
        watch.refreshFrom = expires
    elseif stacks > watch.lastStacks then
        watch.nextStackAt = now + RESTED_STACK_SECONDS
    end
    watch.lastStacks = stacks
    local remaining = math.max(0, watch.nextStackAt - now)
    if stacks < RESTED_STACK_TARGET then
        watch.refreshing = false
        return remaining + (RESTED_STACK_TARGET - stacks - 1) * RESTED_STACK_SECONDS
    end
    if watch.refreshing then
        -- At three stacks, a later expiry confirms the refresh.
        if expires and watch.refreshFrom and expires > watch.refreshFrom then
            watch.refreshing = false
            return
        end
        watch.refreshFrom = watch.refreshFrom or expires
        return remaining
    end
end

local function RecordMealCast(spellID)
    local watch = buffWatches.EATING
    if not watch then return false end
    local family = watch.ids[spellID] or watch.names[read(C_Spell and C_Spell.GetSpellName, spellID)]
    if family ~= "BUFF_FOOD" and family ~= "BUFF_DRINK" then return false end
    watch.castAt = GetTime()
    watch.castFamily = family == "BUFF_FOOD" and "FOOD" or "DRINK"
    nextBuffScan = 0
    return true
end

local function GetMealTime(now, fed, fedExpires)
    local watch = buffWatches.EATING
    if not watch then return end
    local startedAt, drinking
    for _, aura in pairs(watch.auras) do
        local start = aura.startedAt
        -- Nutritious Food and Drink can be hidden while the visible aura is plain Food or Drink.
        local buffMeal = aura.family == "BUFF_FOOD" or aura.family == "BUFF_DRINK"
        local matchingCast = watch.castAt and watch.castFamily == aura.family and math.abs(watch.castAt - start) <= 1
        if (buffMeal or matchingCast) and (not aura.expires or aura.expires == 0 or aura.expires > now)
            and (not startedAt or start > startedAt) then
            startedAt = start
            drinking = aura.family == "DRINK" or aura.family == "BUFF_DRINK"
        end
    end
    if not startedAt then watch.mealStartedAt = nil; return end
    if watch.mealStartedAt ~= startedAt then
        watch.mealStartedAt, watch.mealFinished = startedAt, false
        watch.hadWellFed, watch.previousFedExpiry = fed, fedExpires
    elseif fed and (not watch.hadWellFed or fedExpires ~= watch.previousFedExpiry) then
        watch.mealFinished = true
    end
    local remaining = startedAt + MEAL_SECONDS - now
    if not watch.mealFinished and remaining > 0 then return math.min(remaining, MEAL_SECONDS), drinking end
end

local function isFuryAura(aura)
    if secret(aura) or type(aura) ~= "table" then return false, false end
    local ok, spellID, name = pcall(function() return aura.spellId, aura.name end)
    if not ok then return false, false end
    if number(spellID) then return spellID == FURY_SPELL, true end
    if not secret(name) and type(name) == "string" then
        local localized = read(C_Spell and C_Spell.GetSpellName, FURY_SPELL)
        return name == (localized or L["ReminderFury"]), true
    end
    return false, false
end

local function findFuryAura()
    local api, state = C_UnitAuras or {}, iST.State
    local aura = queryAura(api.GetPlayerAuraBySpellID, FURY_SPELL)
    if aura then return aura, "present", "spell lookup" end
    -- A spell lookup may be hidden while the instance learned before combat
    -- remains readable. The cached ID is public; no secret ID is passed back.
    if number(state.FuryAuraID) and state.FuryAuraID > 0 then
        aura = queryAura(api.GetAuraDataByAuraInstanceID, "player", state.FuryAuraID)
        if aura then return aura, "present", "cached aura instance" end
    end
    if iST:ArePlayerAurasRestricted() then return nil, "unknown", FURY_RESTRICTED_READ end
    if not furyScanAllowed() then return nil, "unknown", "combat lookup unavailable" end
    if type(api.GetAuraDataByIndex) ~= "function" then return nil, "unknown", "buff scan unavailable" end
    local incomplete = false
    for index = 1, 255 do
        local readable
        aura, readable = queryAura(api.GetAuraDataByIndex, "player", index, "HELPFUL")
        if not readable then return nil, "unknown", "buff scan restricted" end
        if not aura then
            return nil, incomplete and "unknown" or "missing", "helpful buff scan"
        end
        local matches, identityKnown = isFuryAura(aura)
        if matches then return aura, "present", "helpful buff scan" end
        if not identityKnown then incomplete = true end
    end
    return nil, "unknown", "buff scan incomplete"
end

function iST:ObserveReminderFury(aura, source)
    local state, now = self.State, GetTime()
    local wasPresent, oldExpiry, oldID = state.FuryPresent, state.FuryExpiresAt, state.FuryAuraID
    state.FuryKnown, state.FuryPresent = true, true
    state.FuryPendingMissingAt, state.FuryReadDeferred = nil, nil
    local fieldsOK, expires, duration, auraID = pcall(function()
        return aura.expirationTime, aura.duration, aura.auraInstanceID
    end)
    if fieldsOK then
        if number(expires) and (expires == 0 or expires > now) then state.FuryExpiresAt = expires
        elseif state.FuryExpiresAt and state.FuryExpiresAt <= now then state.FuryExpiresAt = nil end
        if number(duration) and duration >= 0 then state.FuryDuration = duration end
        if number(auraID) and auraID > 0 then state.FuryAuraID = auraID end
    end
    local removal = state.FuryRemovalPending
    if removal and (state.FuryAuraID ~= removal.id or now >= removal.at + 0.3) then state.FuryRemovalPending = nil end
    state.FuryNextCheckAt = state.FuryRemovalPending and state.FuryRemovalPending.at + 0.3 or now + 1
    if wasPresent ~= true or oldExpiry ~= state.FuryExpiresAt or oldID ~= state.FuryAuraID then
        self:DebugMsg(string.format("Righteous Fury confirmed by %s: %.1fs left; duration=%s; instance=%s.",
            source, state.FuryExpiresAt and math.max(0, state.FuryExpiresAt - now) or 0,
            tostring(state.FuryDuration), tostring(state.FuryAuraID)), 3)
    end
end

local function confirmFuryMissing(source)
    local state = iST.State
    if state.FuryPresent ~= false or state.FuryKnown ~= true then
        iST:DebugMsg("Righteous Fury confirmed missing by " .. source .. ".", 3)
    end
    state.FuryKnown, state.FuryPresent, state.FuryExpiresAt, state.FuryAuraID = true, false, nil, nil
    state.FuryRemovalPending, state.FuryPendingMissingAt, state.FuryConfirmUntil = nil, nil, nil
    state.FuryReadDeferred = nil
end

local function resetFuryAuraState(state)
    state.FuryKnown, state.FuryPresent, state.FuryExpiresAt, state.FuryAuraID = nil, nil, nil, nil
    state.FuryRemovalPending, state.FuryPendingMissingAt, state.FuryConfirmUntil = nil, nil, nil
    state.FuryReadDeferred, state.FuryNextCheckAt = nil, nil
end

function iST:RefreshReminderFury()
    local now, state = GetTime(), self.State
    local aura, result, source = findFuryAura()
    state.FuryNextCheckAt = now + 1
    if aura then self:ObserveReminderFury(aura, source); return end
    if state.FuryConfirmUntil and now < state.FuryConfirmUntil then
        state.FuryNextCheckAt = state.FuryConfirmUntil
        return
    end
    state.FuryConfirmUntil = nil
    local removal = state.FuryRemovalPending
    if removal then
        if now >= removal.at + 0.3 then confirmFuryMissing("aura removal after replacement check")
        else state.FuryNextCheckAt = removal.at + 0.3 end
        return
    end
    if result == "missing" then
        -- A transient empty read at combat entry must not destroy a live timer.
        -- Require another complete out-of-combat scan before clearing that buff.
        if state.FuryPresent == true and not state.FuryPendingMissingAt then state.FuryPendingMissingAt = now end
        if state.FuryPendingMissingAt and now < state.FuryPendingMissingAt + 0.3 then
            state.FuryNextCheckAt = state.FuryPendingMissingAt + 0.3
            return
        end
        confirmFuryMissing(source)
    else
        state.FuryPendingMissingAt = nil
        if state.FuryReadDeferred ~= source then
            state.FuryReadDeferred = source
            -- The shared restriction notice covers this case unless there is
            -- an active Fury state to preserve.
            if source ~= FURY_RESTRICTED_READ or state.FuryPresent == true then
                self:DebugMsg(string.format("Righteous Fury %s; keeping confirmed state=%s, expiry=%s.",
                    source, tostring(state.FuryPresent), tostring(state.FuryExpiresAt)), 3)
            end
        end
    end
end

local function UpdateFuryAuras(info)
    local state = iST.State
    local oldID = state.FuryAuraID
    local addedFury, unknownAddition = false, false
    local needsRefresh = read(function() return info.isFullUpdate end) == true
    local additionsOK, added = pcall(function() return info.addedAuras end)
    if additionsOK and not secret(added) and type(added) == "table" then
        for _, aura in ipairs(added) do
            local matches, readable = isFuryAura(aura)
            if matches then
                iST:ObserveReminderFury(aura, "UNIT_AURA addition")
                addedFury = true
            elseif not readable then unknownAddition = true end
        end
    elseif not additionsOK or secret(added) then unknownAddition = true end
    if unknownAddition and state.FuryRemovalPending then
        state.FuryRemovalPending = nil
        needsRefresh = true
    end
    local ok, removed = pcall(function() return info.removedAuraInstanceIDs end)
    if ok and not secret(removed) and type(removed) == "table" then
        for _, id in ipairs(removed) do
            if not secret(id) and id == oldID and not addedFury and not unknownAddition then
                state.FuryRemovalPending = { id = oldID, at = GetTime() }
                needsRefresh = true
                iST:DebugMsg("Righteous Fury removal received; checking for a replacement before clearing the timer.", 3)
            end
        end
    end
    local updated = read(function() return info.updatedAuraInstanceIDs end)
    if oldID and type(updated) == "table" then
        for _, id in ipairs(updated) do
            if not secret(id) and id == oldID then needsRefresh = true break end
        end
    end
    return addedFury, needsRefresh
end

local function remainingText(seconds)
    seconds = math.max(0, math.ceil(seconds))
    if seconds >= 3600 then return string.format("%dh %02dm", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)) end
    if seconds >= 60 then return string.format("%dm %02ds", math.floor(seconds / 60), seconds % 60) end
    return seconds .. "s"
end

local function CreateReminderArtwork(frame, parent, abilityDisplay)
    local art = CreateFrame("Frame", nil, parent or frame)
    art:SetAllPoints(frame)
    art:EnableMouse(false)
    frame.artwork = art
    -- Only the icon has a border. The warning text floats over the world.
    frame.iconFrame = CreateFrame("Frame", nil, art, "BackdropTemplate")
    frame.iconFrame:SetSize(30, 30)
    frame.iconFrame:SetPoint("LEFT", frame, "LEFT", 0, 0)
    frame.iconFrame:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8", edgeFile = "Interface\\BUTTONS\\WHITE8X8", edgeSize = 1 })
    frame.iconFrame:SetBackdropColor(0, 0, 0, 0.8)
    frame.iconFrame:EnableMouse(false)
    frame.icon = frame.iconFrame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetPoint("TOPLEFT", frame.iconFrame, "TOPLEFT", 2, -2)
    frame.icon:SetPoint("BOTTOMRIGHT", frame.iconFrame, "BOTTOMRIGHT", -2, 2)
    frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local textParent = art
    if abilityDisplay then
        textParent = CreateFrame("Frame", nil, art)
        textParent:SetAllPoints(art)
        textParent:SetFrameLevel(frame.iconFrame:GetFrameLevel() + 1)
        textParent:EnableMouse(false)
    end
    frame.title = textParent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    frame.timer = textParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.timer:SetJustifyH("LEFT")
    frame.timer:SetWordWrap(false)
    frame.timer:SetPoint("TOPLEFT", frame.title, "BOTTOMLEFT", 0, -1)
    frame.timer:SetTextColor(1, 0.88, 0.62)
    local font = frame.title:GetFont()
    frame.title:SetFont(font, 16, "OUTLINE")
    frame.timer:SetFont(font, 11, "OUTLINE")
    for _, label in ipairs({ frame.title, frame.timer }) do
        label:SetShadowColor(0, 0, 0, 1)
        label:SetShadowOffset(1, -1)
    end
end

local function CreateAbilityGlow(parent, anchor)
    local glow = CreateFrame("Frame", nil, parent)
    glow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -9, 9)
    glow:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 9, -9)
    glow:SetFrameLevel(parent:GetFrameLevel() + 5)
    glow:EnableMouse(false)
    local border = glow:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints(glow)
    border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    border:SetDesaturated(true)
    border:SetVertexColor(1, 0.78, 0.25)
    border:SetBlendMode("ADD")
    local pulse = border:CreateAnimationGroup()
    if pulse then
        pulse:SetLooping("BOUNCE")
        local alpha = pulse:CreateAnimation("Alpha")
        alpha:SetFromAlpha(0.65)
        alpha:SetToAlpha(1)
        alpha:SetDuration(0.65)
        glow:SetScript("OnShow", function() pulse:Play() end)
        glow:SetScript("OnHide", function() pulse:Stop() end)
    end
    glow:Hide()
    return glow
end

function iST:InitializeReminders()
    if self.ReminderFrames then return end
    self.ReminderFrames = {}
    for _, kind in ipairs(self.ReminderKinds) do
        local reminderKind = kind
        local frame = CreateFrame("Frame", nil, UIParent)
        frame:SetSize(180, 34)
        frame:SetFrameStrata("MEDIUM")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(false)
        frame:RegisterForDrag("LeftButton")
        local ability = self.AbilityReminders[kind]
        frame.chargeCountOnly = ability and ability.passiveAura and ability.maxCharges ~= nil
        if ability and (not ability.aura or (ability.maxCharges and not ability.passiveAura)) then
            frame.readyGate = CreateFrame("Frame", nil, frame)
            frame.readyGate:SetAllPoints(frame)
            frame.readyGate:EnableMouse(false)
        end
        if ability and not ability.aura then
            local parent = frame.readyGate or frame
            frame.rangeGate = CreateFrame("Frame", nil, parent)
            frame.rangeGate:SetAllPoints(parent)
            frame.usabilityGate = CreateFrame("Frame", nil, frame.rangeGate)
            frame.usabilityGate:SetAllPoints(frame.rangeGate)
        end
        CreateReminderArtwork(frame, frame.usabilityGate or frame.readyGate, ability ~= nil)
        frame:SetScript("OnDragStart", function(self)
            if iST.State.EditMode and not iSTSettings.barLocked and iST:IsReminderEnabled(reminderKind)
                and not (InCombatLockdown and InCombatLockdown()) then
                self.isDragging = true
                iST:BeginMoveGuides(self)
            end
        end)
        frame:SetScript("OnDragStop", function(self)
            if not self.isDragging then return end
            iST:EndMoveGuides(self)
            self.isDragging = nil
            local point, _, relativePoint, x, y = self:GetPoint()
            iSTSettings.reminders[reminderKind].point = { point, relativePoint, x, y }
        end)
        frame:SetScript("OnMouseUp", function(self, button)
            if button == "RightButton" and iST:CanResetMovePosition(self) then
                iST:ResetReminderPosition(reminderKind)
            end
        end)
        frame:Hide()
        self.ReminderFrames[kind] = frame
    end
    self:ApplyReminderSettings()
end

function iST:ApplyReminderSettings()
    if not self.ReminderFrames then return end
    nextBuffScan = 0
    if iSTSettings.reminders.OATH.enabled and not oathScan.talentKnown then oathScan.talentChecked = nil end
    if iSTSettings.reminders.BLESSING.secondarySpell == "PRIMARY" then activeBlessingSpec = nil end
    for kind, frame in pairs(self.ReminderFrames) do
        local settings = iSTSettings.reminders[kind]
        frame:SetScale(settings.scale)
        frame:ClearAllPoints()
        local point = settings.point
        frame:SetPoint(point[1], UIParent, point[2], point[3], point[4])
    end
    self.State.FuryNextCheckAt = 0
    self:UpdateReminders()
    self:ConfigureBlizzardHammerAlert()
end

function iST:PreviewReminder(kind)
    if not self.ReminderFrames or not self.ReminderFrames[kind] then return end
    if previewUntil[kind] then previewUntil[kind] = nil else previewUntil[kind] = GetTime() + 30 end
    self:UpdateReminders()
end

function iST:ResetReminderPosition(kind)
    local defaults = self.ReminderDefaults[kind]
    if not defaults then return end
    iSTSettings.reminders[kind].point = { unpack(defaults.point) }
    self:ApplyReminderSettings()
end

local function RenderReminder(frame, showIcon, icon, message, timerText, danger)
    local remeasure = false
    if frame.displayIcon ~= showIcon then
        frame.iconFrame:SetShown(showIcon)
        frame.icon:SetShown(showIcon)
        frame.displayIcon = showIcon
        remeasure = true
    end
    if showIcon and frame.displayTexture ~= icon then
        frame.icon:SetTexture(icon)
        frame.displayTexture = icon
    end
    if frame.displayDanger ~= danger then
        frame.title:SetTextColor(1, danger and 0.25 or 0.82, danger and 0.15 or 0.35)
        frame.iconFrame:SetBackdropBorderColor(1, danger and 0.25 or 0.75, danger and 0.15 or 0.25, 0.9)
        frame.displayDanger = danger
    end
    if frame.displayMessage ~= message then
        frame.title:SetText(message)
        frame.displayMessage = message
        remeasure = true
    end
    if frame.displayTimer ~= timerText then
        frame.timer:SetText(timerText)
        frame.displayTimer = timerText
        remeasure = true
    end
    local left, hasTimer = showIcon and 38 or 0, timerText ~= ""
    if frame.displayLeft ~= left or frame.displayHasTimer ~= hasTimer then
        frame.title:SetPoint("LEFT", frame, "LEFT", left, hasTimer and 7 or 0)
        frame.timer:SetShown(hasTimer)
        frame.displayLeft, frame.displayHasTimer = left, hasTimer
    end
    if remeasure then
        local width = left + math.max(frame.title:GetStringWidth(), frame.timer:GetStringWidth()) + 4
        if frame.displayWidth ~= width then
            frame:SetWidth(width)
            frame.displayWidth = width
        end
    end
end

local function HasReminderTalent(spellID)
    if activeAbilityTalents == nil then
        local talents, complete = iST:ReadActiveTalentSpells()
        activeAbilityTalents, abilityTalentsComplete = talents or false, complete
    end
    return activeAbilityTalents and activeAbilityTalents[spellID] == true
end

local function HasOathTalent()
    if oathScan.talentChecked then return oathScan.talentKnown end
    -- Oath is a castable talent. The active spellbook can confirm it even
    -- when Forever's talent tree has not finished loading or exposes a
    -- different definition for the learned spell.
    local book = C_SpellBook and C_SpellBook.IsSpellKnown
    local known = read(book, OATH_SPELL) == true or read(IsPlayerSpell, OATH_SPELL) == true
        or read(IsSpellKnown, OATH_SPELL) == true
    if not known then
        local slot = read(C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell,
            OATH_SPELL, false, false, false, false)
        known = number(slot) and slot > 0
    end
    if known then
        oathScan.talentKnown, oathScan.talentSource = true, "spellbook"
    elseif HasReminderTalent(OATH_SPELL) then
        oathScan.talentKnown, oathScan.talentSource = true, "talent tree"
    else
        oathScan.talentKnown, oathScan.talentSource = false, "not confirmed"
    end
    oathScan.talentChecked = true
    return oathScan.talentKnown
end

local function KnownAbilityRank(ability)
    if ability.talent and not HasReminderTalent(ability.talent) then return false end
    if ability.passiveAura then return ability.ranks[1] end
    local spellBook = C_SpellBook and (C_SpellBook.IsSpellKnown or C_SpellBook.IsSpellInSpellBook)
    for _, spellID in ipairs(ability.ranks) do
        local known = read(spellBook, spellID)
        if known == nil then known = read(IsPlayerSpell or IsSpellKnown, spellID) end
        if known == true then return spellID end
    end
    return false
end

function iST:IsReminderEnabled(kind)
    if not iSTSettings.reminders[kind].enabled then return false end
    if kind == "OATH" then return HasOathTalent() end
    local ability = self.AbilityReminders[kind]
    if kind == "HOLY_SHIELD" or (ability and ability.passiveAura) then
        local frame = self.ReminderFrames and self.ReminderFrames[kind]
        return frame ~= nil and type(frame.abilityRank) == "number"
    end
    return true
end

local function InvalidateAbilityRanks()
    activeAbilityTalents, abilityTalentsComplete = nil, nil
    oathScan.nextAt = 0
    oathScan.talentChecked = nil
    for _, kind in ipairs(iST.AbilityReminderKinds) do
        iST.ReminderFrames[kind].abilityRank = nil
    end
end

function iST:RefreshReminderSpec()
    if not self.ReminderFrames then return end
    InvalidateAbilityRanks()
    self.State.ReminderTalentTree = nil
    nextTalentTreeRead = 0
end

local function CreateAbilityHealthCurve(threshold)
    local step = Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step
    if not (step and C_CurveUtil and C_CurveUtil.CreateCurve and UnitHealthPercent) then return end
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(step)
    curve:AddPoint(0, 1)
    if threshold < 1 then curve:AddPoint(threshold, 0) end
    curve:AddPoint(1, 0)
    return curve
end

local function SetAbilityHealthAlpha(frame, alpha)
    frame.artwork:SetAlpha(alpha)
    if frame.cooldownRow then frame.cooldownRow.artwork:SetAlpha(alpha) end
    for _, glow in ipairs(frame.activeActionGlows or NO_GLOWS) do glow.health:SetAlpha(alpha) end
end

local function UpdateAbilityHealth(frame, ability)
    -- Holy Shock also deals damage, so enemies need no missing-health check.
    if ability.healOrDamage and read(UnitCanAttack, "player", "target") == true then
        SetAbilityHealthAlpha(frame, 1)
        return
    end
    local threshold = ability.selfHeal and iSTSettings.reminders[frame.abilityKind].healthThreshold / 100 or ability.healthBelow
    local unit = ability.selfHeal and "player" or "target"
    if frame.healthCurveThreshold ~= threshold then
        frame.healthCurve, frame.healthCurveThreshold = nil, threshold
    end
    if frame.healthCurve == nil then
        local ok, curve = pcall(CreateAbilityHealthCurve, threshold)
        frame.healthCurve = ok and curve or false
    end
    if frame.healthCurve then
        -- WoW evaluates the threshold for display, including when health is restricted.
        local ok, alpha = pcall(UnitHealthPercent, unit, false, frame.healthCurve)
        if ok and (secret(alpha) or number(alpha)) and pcall(SetAbilityHealthAlpha, frame, alpha) then return end
    end
    local current = read(UnitHealth, unit, false)
    local maximum = read(UnitHealthMax, unit)
    local below = number(current) and number(maximum) and current > 0 and maximum > 0
        and current / maximum < threshold
    SetAbilityHealthAlpha(frame, below and 1 or 0)
end

local function ApplyAbilityGate(frame, value, whenTrue, whenFalse)
    if secret(value) then
        if pcall(frame.SetAlphaFromBoolean, frame, value, whenTrue, whenFalse) then return end
        frame:SetAlpha(0)
    elseif type(value) == "boolean" then
        frame:SetAlpha(value and whenTrue or whenFalse)
    else
        frame:SetAlpha(0)
    end
end

local function HideActionReadiness(frame)
    for _, glow in ipairs(frame.activeActionGlows or NO_GLOWS) do glow.cooldown:SetAlpha(0) end
end

local function ReadAbilityCooldown(spellID)
    local cooldown = read(C_Spell.GetSpellCooldown, spellID)
    if not cooldown then return end
    local start, length, enabled = read(function() return cooldown.startTime, cooldown.duration, cooldown.isEnabled end)
    if enabled ~= true or not number(start) or not number(length) then return end
    if length > 0 then
        -- The isOnGCD flag can be stale between cooldown events.
        local gcd = read(C_Spell.GetSpellCooldown, 61304)
        if gcd then
            local gcdStart, gcdLength = read(function() return gcd.startTime, gcd.duration end)
            if start == gcdStart and length == gcdLength then return start, 0 end
        end
    end
    return start, length
end

local function ReadAbilityCooldownState(spellID)
    local ok, duration = pcall(C_Spell.GetSpellCooldownDuration, spellID, true)
    if ok and not secret(duration) then
        if duration == nil then return false end
        local activeOK, active = pcall(duration.IsActive, duration)
        if activeOK and (secret(active) or type(active) == "boolean") then
            return active, duration
        end
    end
    local start, length = ReadAbilityCooldown(spellID)
    if length then
        local remaining = length > 0 and start + length - GetTime() or 0
        return remaining > 0, nil, remaining, start, length
    end
end

local function UpdateCooldownSweep(sweep, spellID, duration, start, length)
    if duration and pcall(sweep.SetCooldownFromDurationObject, sweep, duration, true) then
        sweep:Show()
        return
    end
    if duration then start, length = ReadAbilityCooldown(spellID) end
    if length and length > 0 then
        sweep:SetCooldown(start, length)
        sweep:Show()
    else
        sweep:Hide()
    end
end

local function UpdateAbilityCooldown(row, spellID, active, duration, remaining, start, length)
    ApplyAbilityGate(row, active, 1, 0)
    local coolingDown = secret(active) or active == true
    if row.cooldownSweep then
        if row.displayIcon and coolingDown then
            UpdateCooldownSweep(row.cooldownSweep, spellID, duration, start, length)
        else
            row.cooldownSweep:Hide()
        end
    end
    if not row.displayHasDetail or not coolingDown then return end
    if duration then
        local ok, seconds = pcall(duration.GetRemainingDuration, duration)
        if ok and (secret(seconds) or number(seconds))
            and pcall(row.timer.SetFormattedText, row.timer, "%.1fs", seconds) then
            return
        end
    end
    row.timer:SetText(remaining and remainingText(remaining) or "")
end

local function HasLivingAbilityTarget(ability)
    if ability.selfHeal then return read(UnitIsDeadOrGhost, "player") == false end
    if read(UnitIsDead, "target") ~= false then return false end
    return read(UnitCanAttack, "player", "target") == true
        or (ability.healOrDamage == true and read(UnitCanAssist, "player", "target") == true)
end

local function ReadAbilityAvailability(frame, spellCheck, bookCheck, ...)
    local ok, value = pcall(spellCheck, frame.abilityRank, ...)
    if ok and (secret(value) or type(value) == "boolean") then return value end
    if type(bookCheck) ~= "function" then return nil end

    -- Some spells only return a range or usability result through their spellbook entry.
    if frame.abilityBookSlot == nil then
        local slot, bank = read(C_SpellBook.FindSpellBookSlotForSpell, frame.abilityRank, false, false, false, false)
        frame.abilityBookSlot = number(slot) and number(bank) and slot or false
        frame.abilityBookBank = bank
    end
    if not frame.abilityBookSlot then return nil end
    ok, value = pcall(bookCheck, frame.abilityBookSlot, frame.abilityBookBank, ...)
    if ok then return value end
end

local function ReadAbilityUsability(frame, checkRange)
    local book = C_SpellBook
    local usable = ReadAbilityAvailability(frame, C_Spell.IsSpellUsable, book and book.IsSpellBookItemUsable)
    local inRange = true
    if checkRange then
        inRange = ReadAbilityAvailability(frame, C_Spell.IsSpellInRange, book and book.IsSpellBookItemInRange, "target")
    end
    return usable, inRange
end

local function AbilityUnavailable(usable, inRange)
    return (not secret(usable) and usable ~= true) or (not secret(inRange) and inRange ~= true)
end

local function UpdateAbilityReadiness(frame, ability)
    local display = frame.castRow or frame.readyGate
    local cooldown = frame.cooldownLive and frame.cooldownRow
    if not (ability.aura and not ability.maxCharges) and not HasLivingAbilityTarget(ability) then
        if display then display:SetAlpha(0) end
        if cooldown then cooldown:SetAlpha(0) end
        HideActionReadiness(frame)
        return
    end
    local active
    if cooldown then
        local duration, remaining, start, length
        active, duration, remaining, start, length = ReadAbilityCooldownState(frame.abilityRank)
        UpdateAbilityCooldown(cooldown, frame.abilityRank, active, duration, remaining, start, length)
    end
    if not frame.abilityLive and not frame.actionGlowLive then return end
    if ability.needsSeal and not iST:HasActiveSeal() then
        if display then display:SetAlpha(0) end
        HideActionReadiness(frame)
        return
    end
    local checkRange = frame.rangeGate and not ability.noTargetRange
    local usable, inRange = ReadAbilityUsability(frame, checkRange)
    local unavailable = AbilityUnavailable(usable, inRange)
    local usability = frame.usabilityGate or (frame.castRow and frame.castRow.artwork) or frame.artwork
    if not cooldown and not unavailable then active = ReadAbilityCooldownState(frame.abilityRank) end
    if frame.abilityLive then
        if unavailable then
            display:SetAlpha(0)
        else
            ApplyAbilityGate(usability, usable, 1, 0)
            if frame.rangeGate then ApplyAbilityGate(frame.rangeGate, inRange, 1, 0) end
            ApplyAbilityGate(display, active, 0, 1)
        end
    end
    for _, glow in ipairs(frame.activeActionGlows or NO_GLOWS) do
        local buttonUsable, buttonRange, buttonCooldown = usable, inRange, active
        local buttonUnavailable = unavailable
        if glow.abilityRank ~= frame.abilityRank then
            buttonUsable, buttonRange = ReadAbilityUsability(glow, checkRange)
            buttonUnavailable = AbilityUnavailable(buttonUsable, buttonRange)
            if not buttonUnavailable then buttonCooldown = ReadAbilityCooldownState(glow.abilityRank) end
        end
        if buttonUnavailable then
            glow.cooldown:SetAlpha(0)
        else
            ApplyAbilityGate(glow.usable, buttonUsable, 1, 0)
            ApplyAbilityGate(glow.range, buttonRange, 1, 0)
            ApplyAbilityGate(glow.cooldown, buttonCooldown, 0, 1)
        end
    end
end

local UpdateAbilityDisplay

local function TickAbilityDisplay(frame, delta)
    frame.abilityElapsed = frame.abilityElapsed + delta
    local hammer = frame.abilityKind == "HAMMER"
    -- Usability events cover spell state changes. A short check also catches
    -- range changes and cooldown expiry without waiting for another cast.
    if frame.abilityElapsed < (hammer and HAMMER_REFRESH_SECONDS or 0.15) then return end
    frame.abilityElapsed = 0
    if frame.abilityAuraExpiry then
        local now = GetTime()
        if now >= frame.abilityAuraExpiry then
            UpdateAbilityDisplay(frame, frame.abilityKind, now)
        else
            local text = remainingText(frame.abilityAuraExpiry - now)
            if frame.displayDuration ~= text then
                local label = frame.durationText or frame.timer
                label:SetText(text)
                frame.displayDuration = text
            end
        end
    elseif frame.abilityLive or frame.cooldownLive or frame.actionGlowLive then
        local ability = iST.AbilityReminders[frame.abilityKind]
        -- The health and usability reads can update after the threshold event.
        if hammer or ability.selfHeal then UpdateAbilityHealth(frame, ability) end
        UpdateAbilityReadiness(frame, ability)
    end
end

local function ApplyAbilityDisplayStyle(row, settings, icon, message, hasDetail, useParentSize, gray)
    local showIcon, showText = settings.showIcon, settings.showText
    local showGlow = settings.glowReminder and showIcon and gray == nil
    if showGlow and not row.readyGlow and not row.readyGlowFailed then
        local ok, glow = pcall(CreateAbilityGlow, row.iconFrame, row.iconFrame)
        if ok then row.readyGlow = glow else row.readyGlowFailed = true end
    elseif not showGlow then
        row.readyGlowFailed = nil
    end
    if row.readyGlow and row.readyGlowShown ~= (showGlow == true) then
        if pcall(row.readyGlow.SetShown, row.readyGlow, showGlow == true) then
            row.readyGlowShown = showGlow == true
        end
    end
    local fontPath = iST:GetBarFontPath()
    if row.abilityFont == fontPath and row.displayIcon == showIcon and row.displayText == showText
        and row.displayTexture == icon and row.displayMessage == message and row.displayHasDetail == hasDetail
        and row.displayGray == gray then return end

    row.title:SetFont(fontPath, 24, "THICKOUTLINE")
    if gray then
        row.title:SetTextColor(0.70, 0.70, 0.70)
        row.timer:SetTextColor(0.85, 0.85, 0.85)
        row.iconFrame:SetBackdropBorderColor(0.47, 0.47, 0.47, 0.9)
    else
        row.title:SetTextColor(1, 0.84, 0.40)
        row.timer:SetTextColor(1, 0.88, 0.62)
        row.iconFrame:SetBackdropBorderColor(0.82, 0.64, 0.29, 0.9)
    end
    row.title:SetText(message)
    row.title:SetShown(showText)
    row.iconFrame:SetSize(40, 40)
    row.iconFrame:SetShown(showIcon)
    row.icon:SetTexture(icon)
    if gray ~= nil then row.icon:SetDesaturated(gray) end

    row.title:ClearAllPoints()
    row.timer:ClearAllPoints()
    local hasDuration = row.durationText and hasDetail
    local hasCharges = hasDetail and (hasDuration or row.chargeCountOnly)
    row.timer:SetFont(fontPath, hasCharges and 24 or 15, "THICKOUTLINE")
    row.timer:SetJustifyH("CENTER")
    row.timer:SetShown(hasDetail)
    if showIcon then
        row.title:SetPoint("LEFT", row.iconFrame, "RIGHT", 7, hasDuration and 7 or 0)
        row.timer:SetPoint("CENTER", row.iconFrame, "CENTER", 0, hasCharges and 0 or -8)
    elseif hasCharges then
        row.timer:SetPoint("CENTER", row, "CENTER")
        row.title:SetPoint("BOTTOM", row.timer, "TOP", 0, 2)
    else
        row.title:SetPoint("CENTER", row, "CENTER", 0, hasDetail and 9 or 0)
        row.timer:SetPoint("TOP", row.title, "BOTTOM", 0, -2)
    end
    if row.durationText then
        row.durationText:SetFont(fontPath, 13, "THICKOUTLINE")
        row.durationText:SetShown(hasDetail)
        row.durationText:ClearAllPoints()
        if showIcon and showText then
            row.durationText:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
        else
            row.durationText:SetPoint("TOP", showIcon and row.iconFrame or row.timer, "BOTTOM", 0, -2)
        end
    end
    if not useParentSize then
        local width = showText and math.ceil(row.title:GetStringWidth()) or 0
        if showIcon then width = width + (showText and 47 or 40) end
        local height = (showIcon or hasDetail) and 42 or 30
        if hasCharges and not showIcon then height = hasDuration and 76 or 58 end
        row:SetSize(math.max(40, width), height)
    end

    row.abilityFont, row.displayIcon, row.displayText = fontPath, showIcon, showText
    row.displayTexture, row.displayMessage = icon, message
    row.displayHasDetail, row.displayGray = hasDetail, gray
end

local AURA_WARNING_WIDTH = 640
local AURA_WARNING_SPAN = AURA_WARNING_WIDTH + 1

local function CreateBuffContainer(parent)
    local container = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    container:EnableMouse(false)
    container:SetUnit("player")
    return container
end

local function AddBuffPresenceGroup(container, key, filter, ids, width)
    container:AddAuraGroup(key, filter, {
        candidateFilters = { includeSpellIDs = ids },
        maxFrameCount = 1,
        layout = { elementWidth = width or AURA_WARNING_SPAN, elementHeight = 1 },
        initializeFrame = function(button) button:EnableMouse(false) end,
    })
end

local function CreateBuffClip(parent)
    local clip = CreateFrame("Frame", nil, parent, "DisableUntrustedLayoutScriptsTemplate")
    clip:SetClipsChildren(true)
    clip:EnableMouse(false)
    return clip
end

local function CreateBuffAbsenceClip(root, container, threshold, parent)
    container:SetPoint("TOPLEFT", root, "TOPLEFT", -1 - (threshold - 1) * AURA_WARNING_SPAN, 0)
    local clip = CreateBuffClip(parent or root)
    clip:SetPoint("TOPLEFT", container, "TOPRIGHT")
    clip:SetPoint("BOTTOMRIGHT", root, "BOTTOMLEFT", AURA_WARNING_WIDTH, 0)
    return clip
end

local function CreateAbilityDurationLabel(row)
    local label = row.artwork:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetTextColor(1, 0.88, 0.62)
    label:SetShadowColor(0, 0, 0, 1)
    label:SetShadowOffset(1, -1)
    row.durationText = label
end

local function UpdateShieldChargeArcs(row, settings, charges, count, native, editing)
    local shown = settings.showChargeLines and (native or count ~= nil)
    local bindCharges = false
    if settings.showChargeLines and not row.chargeArcs then
        if native and not row.SetApplicationBar then return end
        row.chargeArcs, row.chargeBar = iST:CreateHolyShieldChargeArcs(row.artwork, charges, not native)
        bindCharges = native
    end
    if not row.chargeArcs then return end
    if shown or row.chargeArcs.editing then
        iST:LayoutHolyShieldChargeArcs(row.chargeArcs, settings, shown and editing)
    end
    if bindCharges then
        row:SetApplicationBar(row.chargeBar, { minApplications = 0, maxApplications = charges })
    end
    if row.chargeArcsShown ~= shown then
        row.chargeArcs:SetShown(shown)
        row.chargeArcsShown = shown
    end
    if count and row.chargeCount ~= count then
        row.chargeBar:SetValue(count)
        row.chargeCount = count
    end
end

local function CreateAbilityRow(frame, parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetAllPoints(frame)
    row:EnableMouse(false)
    CreateReminderArtwork(row, nil, true)
    return row
end

local function CreateAbilityCooldownSweep(row)
    local sweep = CreateFrame("Cooldown", nil, row.iconFrame, "CooldownFrameTemplate")
    sweep:SetAllPoints(row.icon)
    sweep:SetFrameLevel(row.iconFrame:GetFrameLevel() + 1)
    sweep:EnableMouse(false)
    sweep:SetDrawSwipe(true)
    sweep:SetSwipeColor(0, 0, 0, 0.72)
    sweep:SetDrawEdge(false)
    sweep:SetDrawBling(false)
    sweep:SetReverse(false)
    sweep:SetHideCountdownNumbers(true)
    sweep.noCooldownCount = true
    sweep:Hide()
    row.timer:GetParent():SetFrameLevel(sweep:GetFrameLevel() + 1)
    return sweep
end

local function CreateAbilityAura(frame, ability, settings)
    if frame.auraHost or frame.auraFailed or read(InCombatLockdown) ~= false then return end
    local host = CreateFrame("Frame", nil, frame)
    host:SetAllPoints(frame)
    host:EnableMouse(false)
    host:Hide()
    local ok, native, presence, inactive, castRow = pcall(function()
        if C_AddOns and C_AddOns.LoadAddOn and C_AddOns.IsAddOnLoaded
            and not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
            C_AddOns.LoadAddOn("Blizzard_AuraContainer")
        end
        local container = CreateBuffContainer(host)
        container:SetAllPoints(host)
        local spellIDs = {}
        for _, spellID in ipairs(ability.ranks) do spellIDs[spellID] = true end
        local charges, formatter, durationFormatter = ability.maxCharges
        if charges then
            formatter = C_StringUtil.CreateNumericRuleFormatter()
            formatter:SetBreakpoints({
                { threshold = 0, format = "" },
                { threshold = 1, format = "%d" },
            })
            if not ability.passiveAura then
                durationFormatter = C_StringUtil.CreateNumericRuleFormatter()
                durationFormatter:SetBreakpoints({ { threshold = 0, format = "%.0fs" } })
            end
        end
        local filter = ability.passiveAura and "HELPFUL" or OWN_BUFF_FILTER
        container:AddAuraSlot("abilityBuff", filter, {
            candidateFilters = { includeSpellIDs = spellIDs },
            initializeFrame = function(button)
                button:SetAllPoints(container)
                button:EnableMouse(false)
                CreateReminderArtwork(button, nil, true)
                button.chargeCountOnly = ability.passiveAura and charges ~= nil
                if durationFormatter and charges then CreateAbilityDurationLabel(button) end
                ApplyAbilityDisplayStyle(button, settings, frame.abilityIcon, frame.abilityMessage, charges ~= nil, true)
                if formatter then
                    button.timer:SetText("")
                    button:SetApplicationCount(button.timer, { formatter = formatter })
                    if durationFormatter then
                        button:SetDurationText(button.durationText, { textFormatter = durationFormatter })
                        UpdateShieldChargeArcs(button, settings, charges, nil, true)
                    end
                end
                frame.auraRow = button
            end,
        })
        if ability.passiveAura then
            container:SetEnabled(true)
            return container
        end
        local presence = CreateBuffContainer(host)
        AddBuffPresenceGroup(presence, "activeBuff", OWN_BUFF_FILTER, spellIDs)
        local clip = CreateBuffAbsenceClip(host, presence, 1)
        local castRow = charges and CreateAbilityRow(frame, clip)
        presence:SetEnabled(true)
        container:SetEnabled(true)
        return container, presence, clip, castRow
    end)
    if ok then
        frame.auraHost = host
        frame.auraContainer = native
        frame.auraPresence = presence
        frame.auraInactive = inactive
        frame.castRow = castRow
        frame.auraTracking = true
        frame:UnregisterEvent("UNIT_AURA")
    else
        frame.auraFailed = true
    end
end

local function SetAbilityAuraTracking(frame, enabled)
    if not frame.auraContainer or frame.auraTracking == enabled or read(InCombatLockdown) ~= false then return end
    local ok = pcall(frame.auraContainer.SetEnabled, frame.auraContainer, enabled)
    if ok and frame.auraPresence then ok = pcall(frame.auraPresence.SetEnabled, frame.auraPresence, enabled) end
    if ok then
        frame.auraTracking = enabled
    end
end

local function ReadAbilityAura(ranks)
    for _, spellID in ipairs(ranks) do
        local aura = read(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID, spellID)
        if type(aura) == "table" then return aura end
    end
end

local actionButtonsBySpell, actionGlowEventsActive, actionScanPending
local actionGlowEvents = CreateFrame("Frame")

local function CollectActionButtons()
    local buttons = {}
    local function Add(button)
        if not button or secret(button) or read(button.IsForbidden, button) == true then return end
        local slot = read(function() return button.action end)
        if not number(slot) then slot = read(button.GetAttribute, button, "action") end
        if not number(slot) then slot = read(ActionButton_GetPagedID, button) end
        if not number(slot) or slot < 1 then return end
        local actionType, id = read(GetActionInfo, slot)
        if actionType == "macro" then id = read(GetMacroSpell, id)
        elseif actionType ~= "spell" then return end
        if not number(id) then return end
        buttons[id] = buttons[id] or {}
        buttons[id][#buttons[id] + 1] = button
    end
    for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
        "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }) do
        for index = 1, 12 do Add(_G[prefix .. index]) end
    end
    for _, prefix in ipairs({ "BT4Button", "DominosActionButton" }) do
        if _G[prefix .. "1"] then
            for index = 1, 180 do Add(_G[prefix .. index]) end
        end
    end
    if _G.ElvUI_Bar1Button1 then
        for bar = 1, 15 do
            for index = 1, 12 do Add(_G["ElvUI_Bar" .. bar .. "Button" .. index]) end
        end
    end
    return buttons
end

local function ConfigureActionGlowEvents(enabled)
    if actionGlowEventsActive == enabled then return end
    actionGlowEventsActive = enabled
    actionButtonsBySpell = nil
    actionGlowEvents:UnregisterAllEvents()
    if enabled then
        for _, event in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
            "UPDATE_SHAPESHIFT_FORM", "UPDATE_MACROS", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
            "ADDON_LOADED" }) do
            if C_EventUtils.IsEventValid(event) then actionGlowEvents:RegisterEvent(event) end
        end
    end
end

actionGlowEvents:SetScript("OnEvent", function()
    if actionScanPending then return end
    actionScanPending = true
    C_Timer.After(0, function()
        actionScanPending = nil
        actionButtonsBySpell = nil
        if actionGlowEventsActive then iST:UpdateReminders() end
    end)
end)

local function CreateActionGlowRow(button, ability)
    local root = CreateFrame("Frame", nil, button)
    root:Hide()
    root:EnableMouse(false)
    root:SetPoint("TOPLEFT", button, "TOPLEFT", -12, 12)
    root:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 12, -12)
    root:SetFrameLevel(button:GetFrameLevel() + 5)
    local row = { root = root }
    local parent = root
    if ability.aura then
        local host = CreateFrame("Frame", nil, root)
        host:SetAllPoints(root)
        host:EnableMouse(false)
        host:Hide()
        local ok, container, clip = pcall(function()
            if not iST.EnsureNativeAuraContainer() then return end
            local presence = CreateBuffContainer(host)
            local ids = {}
            for _, id in ipairs(ability.ranks) do ids[id] = true end
            AddBuffPresenceGroup(presence, "activeBuff", OWN_BUFF_FILTER, ids)
            local inactive = CreateBuffAbsenceClip(host, presence, 1)
            presence:SetEnabled(true)
            return presence, inactive
        end)
        if ok and container and clip then
            row.presence, row.tracking = container, true
            parent = clip
            host:Show()
        end
    end
    for _, key in ipairs({ "health", "usable", "range", "cooldown" }) do
        local gate = CreateFrame("Frame", nil, parent)
        gate:SetAllPoints(root)
        gate:EnableMouse(false)
        row[key], parent = gate, gate
    end
    row.cooldown:SetAlpha(0)
    row.visual = CreateAbilityGlow(parent, button)
    row.visual:Show()
    return row
end

local function SynchronizeActionGlows(frame, ability, requested, eligible)
    if not requested and not frame.actionRequested and not frame.actionCleanupPending then return false, false end
    frame.actionRequested = requested
    local rows = frame.actionGlows or {}
    local active = frame.activeActionGlows or {}
    frame.actionGlows, frame.activeActionGlows = rows, active
    local count, changed = 0, false
    for _, row in pairs(rows) do row.matched = false end
    local unlocked = read(InCombatLockdown) == false
    if requested and number(frame.abilityRank) then
        if not actionButtonsBySpell then actionButtonsBySpell = CollectActionButtons() end
        if frame.actionFailureScan ~= actionButtonsBySpell then
            frame.actionFailureScan, frame.actionFailures = actionButtonsBySpell, {}
        end
        local fallbackAuraAvailable
        for _, spellID in ipairs(ability.ranks) do
            for _, button in ipairs(actionButtonsBySpell[spellID] or NO_GLOWS) do
                local row = rows[button]
                if not row and unlocked and not frame.actionFailures[button] then
                    local ok, result = pcall(CreateActionGlowRow, button, ability)
                    if ok then row = result; rows[button] = row end
                    if not ok then frame.actionFailures[button] = true end
                end
                if row and not row.matched then
                    row.matched = true
                    if row.abilityRank ~= spellID then
                        row.abilityRank = spellID
                        row.abilityBookSlot, row.abilityBookBank = nil, nil
                        changed = true
                    end
                    if row.presence and not row.tracking and unlocked then
                        row.tracking = pcall(row.presence.SetEnabled, row.presence, true)
                    end
                    local show = eligible
                    if show and ability.aura then
                        if row.presence then
                            show = row.tracking
                        else
                            if fallbackAuraAvailable == nil then
                                fallbackAuraAvailable = not iST:ArePlayerAurasRestricted()
                                    and not ReadAbilityAura(ability.ranks)
                            end
                            show = fallbackAuraAvailable
                        end
                    end
                    if row.shown ~= show then
                        row.root:SetShown(show)
                        row.shown = show
                        changed = true
                    end
                    if show then
                        count = count + 1
                        active[count] = row
                    end
                end
            end
        end
    end
    frame.actionCleanupPending = false
    for _, row in pairs(rows) do
        if not row.matched then
            if row.shown then row.root:Hide(); row.shown = false; changed = true end
            if row.presence and row.tracking then
                if unlocked and pcall(row.presence.SetEnabled, row.presence, false) then
                    row.tracking = false
                else
                    frame.actionCleanupPending = true
                end
            end
        end
    end
    if #active ~= count then changed = true end
    for index = #active, count + 1, -1 do active[index] = nil end
    return count > 0, changed
end

UpdateAbilityDisplay = function(frame, kind, now, event)
    local ability = iST.AbilityReminders[kind]
    local settings = iSTSettings.reminders[kind]
    local enabled = iSTSettings.enabled and (settings.enabled or (not ability.passiveAura and settings.glowActionButton))
        and not HiddenInBattleground(settings)
    if frame.abilityWatching ~= enabled then
        frame.abilityWatching = enabled
        frame.abilityRank = nil
        if enabled then
            if kind == "HAMMER" then iST:ConfigureBlizzardHammerAlert() end
            frame.abilityKind = kind
            frame:SetScript("OnEvent", function(self, name)
                if name == "SPELLS_CHANGED" or name == "PLAYER_ENTERING_WORLD" then
                    if not abilityTalentsComplete then activeAbilityTalents = nil end
                    self.abilityRank = nil
                elseif name == "SPELL_UPDATE_COOLDOWN" or name == "SPELL_UPDATE_USABLE" then
                    if self.abilityLive or self.cooldownLive or self.actionGlowLive then UpdateAbilityReadiness(self, ability) end
                    return
                end
                UpdateAbilityDisplay(self, kind, GetTime(), name)
            end)
            local events = { "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }
            if not ability.passiveAura then
                events[#events + 1] = "SPELL_UPDATE_COOLDOWN"
                events[#events + 1] = "SPELL_UPDATE_USABLE"
            end
            if ability.aura then
                if not frame.auraContainer and C_EventUtils.IsEventValid("UNIT_AURA") then
                    frame:RegisterUnitEvent("UNIT_AURA", "player")
                end
            end
            if not ability.aura or (ability.maxCharges and not ability.passiveAura) then
                events[#events + 1] = "PLAYER_TARGET_CHANGED"
                local unitEvents = { "UNIT_FACTION", "UNIT_FLAGS" }
                if ability.healthBelow then
                    unitEvents[#unitEvents + 1] = "UNIT_HEALTH"
                    unitEvents[#unitEvents + 1] = "UNIT_MAXHEALTH"
                end
                for _, name in ipairs(unitEvents) do
                    if C_EventUtils.IsEventValid(name) then frame:RegisterUnitEvent(name, ability.selfHeal and "player" or "target") end
                end
            end
            for _, event in ipairs(events) do
                if C_EventUtils.IsEventValid(event) then frame:RegisterEvent(event) end
            end
        else
            frame:UnregisterAllEvents()
            frame:SetScript("OnUpdate", nil)
            frame.abilityLive, frame.cooldownLive, frame.actionGlowLive = false, false, false
            frame.abilityAuraExpiry = nil
            if frame.auraHost then frame.auraHost:Hide() end
        end
    end
    if not enabled then
        SynchronizeActionGlows(frame, ability, false, false)
        SetAbilityAuraTracking(frame, false)
        if frame.chargeArcs and frame.chargeArcs.editing then
            iST:LayoutHolyShieldChargeArcs(frame.chargeArcs, settings, false)
        end
        frame:Hide()
        frame:EnableMouse(false)
        previewUntil[kind] = nil
        return
    end
    local rankChanged = frame.abilityRank == nil
    if rankChanged then
        frame.abilityRank = KnownAbilityRank(ability)
        frame.abilityBookSlot, frame.abilityBookBank = nil, nil
    end
    local spellID = frame.abilityRank or ability.ranks[1]
    if frame.abilityArtSpellID ~= spellID then
        frame.abilityIcon = read(C_Spell.GetSpellTexture, spellID) or 134400
        local spellName = read(C_Spell.GetSpellName, spellID) or iST:GetReminderTitle(kind)
        local locale = read(GetLocale)
        frame.spellName = spellName
        if ability.ready then
            frame.abilityMessage = L["AbilityDisplayReady"]:format(spellName)
        elseif ability.aura or (locale and locale ~= "enUS" and locale ~= "enGB") then
            frame.abilityMessage = spellName
        elseif kind == "HAMMER" then
            frame.abilityMessage = L["AbilityDisplayThrowHammer"]
        else
            frame.abilityMessage = L["AbilityDisplayCast"]:format(spellName)
        end
        frame.abilityArtSpellID = spellID
    end
    local maxCharges = ability.maxCharges
    if maxCharges and not ability.passiveAura and not frame.durationText then CreateAbilityDurationLabel(frame) end
    if ability.aura then
        if settings.enabled and frame.abilityRank then CreateAbilityAura(frame, ability, settings) end
        SetAbilityAuraTracking(frame, settings.enabled and frame.abilityRank ~= false)
        if settings.enabled and frame.auraRow and read(InCombatLockdown) == false then
            pcall(ApplyAbilityDisplayStyle, frame.auraRow, settings, frame.abilityIcon, frame.abilityMessage,
                maxCharges ~= nil, true)
            if maxCharges and not ability.passiveAura then
                pcall(UpdateShieldChargeArcs, frame.auraRow, settings, maxCharges, nil, true)
            end
        end
    end
    if previewUntil[kind] and now >= previewUntil[kind] then previewUntil[kind] = nil end
    local available = read(UnitIsDeadOrGhost, "player") ~= true and read(UnitOnTaxi, "player") ~= true
    local moving = settings.enabled and available and iST:IsLayoutUnlocked()
    local preview = settings.enabled and available and (frame.abilityRank ~= false or not ability.talent)
        and (moving or (previewUntil[kind] ~= nil and read(InCombatLockdown) == false
            and read(UnitAffectingCombat, "player") == false))
    local eligible = available and not preview and not iST:IsMountedHidden(settings) and frame.abilityRank ~= false
        and (not settings.retOnly or iST.State.ReminderTalentTree == "RETRIBUTION")
        and (not settings.onlyInCombat or read(InCombatLockdown) == true or read(UnitAffectingCombat, "player") == true)
    frame:EnableMouse(moving and preview)
    if frame.chargeArcs and frame.chargeArcs.editing and not (moving and preview) then
        iST:LayoutHolyShieldChargeArcs(frame.chargeArcs, settings, false)
    end

    local nativeAura = settings.enabled and eligible and frame.auraHost ~= nil
    local aura = settings.enabled and eligible and ability.aura and not nativeAura and ReadAbilityAura(ability.ranks)
    local expiry = aura and aura.expirationTime
    if number(expiry) and expiry > 0 and expiry <= now then aura = nil end
    local validTarget = eligible and not ability.passiveAura
        and ((ability.aura and not maxCharges) or HasLivingAbilityTarget(ability))
    local actionLive, actionChanged = SynchronizeActionGlows(frame, ability,
        not ability.passiveAura and settings.glowActionButton, validTarget)
    local canShowCue = settings.enabled and validTarget
        and (not ability.aura or nativeAura or (not aura and not iST:ArePlayerAurasRestricted()))
    local live = canShowCue and (not ability.aura or maxCharges ~= nil) or false
    local cooldownMode = settings.cooldownMode
    local cooldownLive = settings.enabled and canShowCue and cooldownMode ~= "HIDE" or false
    local liveChanged = frame.abilityLive ~= live or frame.cooldownLive ~= cooldownLive or frame.actionGlowLive ~= actionLive
    local modeChanged = frame.cooldownMode ~= cooldownMode
    frame.cooldownMode = cooldownMode
    local auraExpiry = maxCharges and not ability.passiveAura and aura and number(expiry) and expiry > now and expiry or nil
    if liveChanged or frame.abilityAuraExpiry ~= auraExpiry then
        frame.abilityLive, frame.cooldownLive, frame.actionGlowLive = live, cooldownLive, actionLive
        frame.abilityAuraExpiry = auraExpiry
        frame.abilityElapsed = 0
        frame:SetScript("OnUpdate", (live or cooldownLive or actionLive or auraExpiry) and TickAbilityDisplay or nil)
    end
    if not (live or cooldownLive or actionLive or preview or nativeAura or aura) then
        if frame.auraHost then frame.auraHost:Hide() end
        frame:Hide()
        return
    end

    local strata = preview and "DIALOG" or "MEDIUM"
    if frame.displayStrata ~= strata then
        frame:SetFrameStrata(strata)
        frame.displayStrata = strata
    end
    local showCharges = maxCharges ~= nil and (preview or not not aura)
    local castMessage = maxCharges and not ability.passiveAura and L["AbilityDisplayCast"]:format(frame.spellName)
    if frame.castRow then
        ApplyAbilityDisplayStyle(frame.castRow, settings, frame.abilityIcon, castMessage, false, true)
        frame.castRow:SetShown(live and nativeAura)
    end
    if cooldownLive then
        -- Native buff displays hide the cooldown row while the ability's aura is active.
        local parent = nativeAura and frame.auraInactive or frame
        if not frame.cooldownRow then frame.cooldownRow = CreateAbilityRow(frame, parent) end
        if frame.cooldownRow:GetParent() ~= parent then frame.cooldownRow:SetParent(parent) end
        local hasTimer = cooldownMode == "TIMER" or cooldownMode == "GRAY_TIMER"
        local gray = cooldownMode == "GRAY" or cooldownMode == "GRAY_TIMER"
        ApplyAbilityDisplayStyle(frame.cooldownRow, settings, frame.abilityIcon, frame.spellName, hasTimer, true, gray)
        if settings.showIcon and not frame.cooldownRow.cooldownSweep then
            frame.cooldownRow.cooldownSweep = CreateAbilityCooldownSweep(frame.cooldownRow)
        end
    end
    if frame.cooldownRow then frame.cooldownRow:SetShown(cooldownLive) end
    frame.artwork:SetShown(not nativeAura and (live or preview or not not aura))
    if frame.auraHost then
        frame.auraHost:SetShown(nativeAura)
        if nativeAura then frame:SetAlpha(1) end
    end
    ApplyAbilityDisplayStyle(frame, settings, frame.abilityIcon,
        castMessage and live and not (showCharges or nativeAura) and castMessage or frame.abilityMessage,
        showCharges or (maxCharges ~= nil and nativeAura), false)
    if maxCharges then
        local charges = preview and maxCharges or (aura and aura.applications)
        if not number(charges) or charges <= 0 then charges = nil end
        local detail = charges and tostring(charges) or ""
        if frame.displayTimer ~= detail then
            frame.timer:SetText(detail)
            frame.displayTimer = detail
        end
        if frame.durationText then
            local duration = preview and "8s" or (auraExpiry and remainingText(auraExpiry - now) or "")
            if frame.displayDuration ~= duration then
                frame.durationText:SetText(duration)
                frame.displayDuration = duration
            end
            UpdateShieldChargeArcs(frame, settings, maxCharges, charges, false, moving and preview)
        end
    end
    if (live or cooldownLive or actionLive) and (liveChanged or actionChanged or modeChanged or rankChanged or event) then
        if ability.healthBelow then UpdateAbilityHealth(frame, ability) end
        UpdateAbilityReadiness(frame, ability)
    elseif preview then
        if frame.rangeGate then
            frame.rangeGate:SetAlpha(1)
            frame.usabilityGate:SetAlpha(1)
        end
        if frame.readyGate then frame.readyGate:SetAlpha(1) end
        frame.artwork:SetAlpha(1)
        frame:SetAlpha(1)
    elseif not live then
        frame:SetAlpha(1)
        if frame.readyGate then frame.readyGate:SetAlpha(1) end
        frame.artwork:SetAlpha(1)
    end
    frame:SetAlpha(settings.enabled and 1 or 0)
    frame:Show()
end

local function MissingBuffMessage(kind, selection, title, stacks)
    if kind == "SEAL" then return L["ReminderCastSeal"] end
    if kind == "WELL_FED" then return L["ReminderEatBuffFood"] end
    if kind == "WELL_RESTED" then return L["ReminderRestedStacks"]:format(stacks or 0, RESTED_STACK_TARGET) end
    if kind == "AWARENESS" then
        if not awarenessItem then return L["ReminderApplyAwareness"] end
        local name = awarenessItemNames[awarenessItem] or read(C_Item and C_Item.GetItemNameByID, awarenessItem)
        awarenessItemNames[awarenessItem] = name
        return string.format(L["ReminderUseItem"], name or L[awarenessItemLabels[awarenessItem]])
    end
    if selection == "ANY" then
        if kind == "AURA" then return L["ReminderActivateAura"] end
        if kind == "BLESSING" then return L["ReminderCastBlessing"] end
    end
    return string.format(L["ReminderCastBuff"], title)
end

local nativeSelfWatches = {}
local function GetNativeSelfWatch(kind)
    local watch = nativeSelfWatches[kind]
    local sealID = kind == "SEAL" and iST.State.CurrentSealID
    local fallbackSeal = kind == "SEAL" and iSTSettings.twistFromSeal
    if watch and watch.fallbackSeal == fallbackSeal and (not sealID or watch.ids[sealID]) then return watch end

    local ids = {}
    local iconID = FURY_SPELL
    if kind == "SEAL" then
        for id, seal in pairs(iST.SEALS) do ids[id] = seal end
        iconID = iST.SEAL_SPELL_IDS[fallbackSeal]
    else
        ids[FURY_SPELL] = kind
    end
    watch = { ids = ids, selection = "ANY", familyCount = 1, selfOnly = true, fallbackSeal = fallbackSeal,
        title = iST:GetReminderTitle(kind), icon = iconID and read(C_Spell and C_Spell.GetSpellTexture, iconID) }
    nativeSelfWatches[kind] = watch
    return watch
end

local function GetNativeBuffFilters(watch)
    local own, families = {}, {}
    for id, family in pairs(watch.ids) do
        if not families[family] then families[family] = {} end
        families[family][id] = true
        if watch.selection == "ANY" or watch.selection == family then own[id] = true end
    end
    return own, families
end

local function CreateBuffWarningRow(root, clip)
    local row = CreateFrame("Frame", nil, clip)
    row:SetSize(180, 34)
    row:SetPoint("LEFT", root, "LEFT")
    row:EnableMouse(false)
    row:Show()
    CreateReminderArtwork(row)
    return row
end

local function CreateBuffTextSlot(root, key, filter, ids, container)
    local slot = container and {} or CreateBuffContainer(root)
    if not container then
        container = slot
        container:SetPoint("TOPLEFT", root, "TOPLEFT")
    end
    container:AddAuraSlot(key, filter, {
        candidateFilters = { includeSpellIDs = ids },
        initializeFrame = function(button)
            button:SetAllPoints(root)
            button:EnableMouse(false)
            local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:SetPoint("LEFT", button, "LEFT")
            label:SetJustifyH("LEFT")
            label:SetWordWrap(false)
            label:SetFont(label:GetFont(), 16, "OUTLINE")
            label:SetShadowColor(0, 0, 0, 1)
            label:SetShadowOffset(1, -1)
            if key == "stacks" then label:SetTextColor(1, 0.25, 0.15)
            else label:SetTextColor(1, 0.82, 0.35) end
            slot.button, slot.label = button, label
        end,
    })
    return slot
end

local function CreateNativeBuffWarning(root, kind, watch)
    local ownIDs, families = GetNativeBuffFilters(watch)
    local native = { root = root, presence = CreateBuffContainer(root), watch = watch }
    local filter = watch.anyCaster and "HELPFUL" or OWN_BUFF_FILTER
    local checkCoverage = not watch.anyCaster and not watch.selfOnly
    AddBuffPresenceGroup(native.presence, "own", filter, ownIDs)
    local missingClip = CreateBuffAbsenceClip(root, native.presence, 1)
    if checkCoverage then
        -- Handle your chosen buff separately so other casters' buffs never
        -- compete with the self-cast check in the native container.
        native.coverage = CreateBuffContainer(root)
        for family, ids in pairs(families) do AddBuffPresenceGroup(native.coverage, family, "HELPFUL", ids) end
        missingClip = CreateBuffAbsenceClip(root, native.coverage, watch.familyCount, missingClip)
    end
    if not checkCoverage then
        native.missing = CreateBuffWarningRow(root, missingClip)
    else
        -- A matching buff from another caster selects the general reminder.
        native.tracked = CreateBuffContainer(root)
        AddBuffPresenceGroup(native.tracked, "tracked", EXTERNAL_BUFF_FILTER, ownIDs)
        local specificClip = CreateBuffAbsenceClip(root, native.tracked, 1, missingClip)
        local generalClip = CreateBuffClip(missingClip)
        generalClip:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT")
        generalClip:SetPoint("TOPRIGHT", native.tracked, "TOPRIGHT")
        native.missing = CreateBuffWarningRow(root, specificClip)
        if watch.allowOwnAlternative then
            -- When someone else supplies the chosen buff, hide this prompt if you cast your own.
            local selfCastIDs = {}
            for id in pairs(watch.ids) do selfCastIDs[id] = true end
            native.ownAlternative = CreateBuffContainer(root)
            AddBuffPresenceGroup(native.ownAlternative, "own", OWN_BUFF_FILTER, selfCastIDs)
            generalClip = CreateBuffAbsenceClip(root, native.ownAlternative, 1, generalClip)
        end
        native.general = CreateBuffWarningRow(root, generalClip)
    end
    if watch.minimumStacks then
        native.stacks = CreateBuffTextSlot(root, "stacks", filter, ownIDs)
    elseif kind == "SEAL" then
        -- Each seal has its own icon and duration text. The aura engine selects
        -- the active slot even when the spell ID is restricted in combat.
        native.expiring = CreateBuffContainer(root)
        native.expiring:SetPoint("TOPLEFT", root, "TOPLEFT")
        native.sealExpirations = {}
        for seal, ids in pairs(families) do
            native.sealExpirations[seal] = CreateBuffTextSlot(root, seal, filter, ids, native.expiring)
        end
    elseif kind ~= "AURA" then
        native.expiring = CreateBuffTextSlot(root, "expiring", filter, ownIDs)
    end
    return native
end

local function CreateBuffExpiryFormatter(settings, icon, title)
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    local refresh = string.format(L["ReminderRefreshBuff"], title):gsub("%%", "%%%%")
    if settings.showIcon then refresh = ("|T%d:28:28|t  "):format(icon) .. refresh end
    if settings.showTime then refresh = refresh .. "  |cffffe09e" .. L["ReminderTimeLeft"]:format("%.0fs") .. "|r" end
    local limit = settings.warningSeconds
    formatter:SetBreakpoints({
        { threshold = 0, format = limit > 0 and refresh or "" },
        { threshold = limit + 0.001, format = "" },
    })
    return formatter
end

local function ConfigureBuffExpiry(slot, settings, icon, title)
    slot.button:SetDurationText(slot.label, { textFormatter = CreateBuffExpiryFormatter(settings, icon, title) })
end

local function ConfigureNativeBuffWarning(native, kind, watch, settings)
    if native.watch ~= watch then
        local ownIDs, families = GetNativeBuffFilters(watch)
        native.presence:SetAuraGroupCandidateFilters("own", { includeSpellIDs = ownIDs })
        if native.tracked then native.tracked:SetAuraGroupCandidateFilters("tracked", { includeSpellIDs = ownIDs }) end
        if native.sealExpirations then
            for seal in pairs(native.sealExpirations) do
                native.expiring:SetAuraSlotCandidateFilters(seal, { includeSpellIDs = families[seal] })
            end
        elseif native.expiring then
            native.expiring:SetAuraSlotCandidateFilters("expiring", { includeSpellIDs = ownIDs })
        end
    end
    local icon = watch.icon or 134400
    local missing = kind == "AWARENESS" and L["ReminderApplyAwareness"] or MissingBuffMessage(kind, watch.selection, watch.title)
    RenderReminder(native.missing, settings.showIcon, icon, missing, "", true)
    if native.general then
        RenderReminder(native.general, settings.showIcon, icon, MissingBuffMessage(kind, "ANY", watch.title), "", true)
    end
    if native.sealExpirations then
        for seal, slot in pairs(native.sealExpirations) do
            local sealIcon = read(C_Spell.GetSpellTexture, iST.SEAL_SPELL_IDS[seal]) or 134400
            ConfigureBuffExpiry(slot, settings, sealIcon, iST:GetSealDisplayName(seal))
        end
    elseif native.expiring then
        ConfigureBuffExpiry(native.expiring, settings, icon, watch.title)
    end
    if native.stacks then
        local formatter = C_StringUtil.CreateNumericRuleFormatter()
        local prefix = settings.showIcon and ("|T%d:28:28|t  "):format(icon) or ""
        local breakpoints = {}
        for count = 1, watch.minimumStacks - 1 do
            breakpoints[#breakpoints + 1] = { threshold = count == 1 and 0 or count,
                format = prefix .. MissingBuffMessage(kind, watch.selection, watch.title, count):gsub("%%", "%%%%") }
        end
        breakpoints[#breakpoints + 1] = { threshold = watch.minimumStacks, format = "" }
        formatter:SetBreakpoints(breakpoints)
        native.stacks.button:SetApplicationCount(native.stacks.label, { formatter = formatter })
    end
    native.watch = watch
    native.showIcon, native.showTime, native.warningSeconds = settings.showIcon, settings.showTime, settings.warningSeconds
    native.configured = true
end

local function EnableNativeBuffWarning(native, enabled)
    native.presence:SetEnabled(enabled)
    if native.coverage then native.coverage:SetEnabled(enabled) end
    if native.tracked then native.tracked:SetEnabled(enabled) end
    if native.ownAlternative then native.ownAlternative:SetEnabled(enabled) end
    if native.expiring then native.expiring:SetEnabled(enabled) end
    if native.stacks then native.stacks:SetEnabled(enabled) end
    native.enabled = enabled
end

local function SyncNativeBuffWarning(frame, kind, watch, settings)
    local native = frame.nativeBuff
    if not watch or not settings.enabled then
        if native and native.enabled then
            if not pcall(EnableNativeBuffWarning, native, false) then native.enabled = false end
        end
        return
    end
    if frame.nativeBuffFailed then return end
    if not native then
        if not iST.EnsureNativeAuraContainer() then return end
        if kind ~= "AURA" and not (C_StringUtil and C_StringUtil.CreateNumericRuleFormatter) then return end
        local root = CreateFrame("Frame", nil, frame)
        root:SetAllPoints(frame)
        root:EnableMouse(false)
        root:Hide()
        local ok, result = pcall(CreateNativeBuffWarning, root, kind, watch)
        if not ok then
            frame.nativeBuffFailed = true
            iST:DebugMsg("Native reminder could not be created: " .. tostring(result), 2)
            return
        end
        native = result
        frame.nativeBuff = native
    end
    if not native.configured or native.watch ~= watch or native.showIcon ~= settings.showIcon
        or native.showTime ~= settings.showTime or native.warningSeconds ~= settings.warningSeconds then
        local ok, err = pcall(ConfigureNativeBuffWarning, native, kind, watch, settings)
        if not ok then
            native.configured = false
            frame.nativeBuffFailed = true
            pcall(EnableNativeBuffWarning, native, false)
            iST:DebugMsg("Native reminder could not be configured: " .. tostring(err), 2)
            return
        end
    end
    if not native.enabled then
        local ok, err = pcall(EnableNativeBuffWarning, native, true)
        if not ok then
            frame.nativeBuffFailed = true
            pcall(EnableNativeBuffWarning, native, false)
            iST:DebugMsg("Native reminder could not be enabled: " .. tostring(err), 2)
        end
    end
end

-- Oath is placed on one recipient. A solo player, party and raid use
-- different unit tokens, so keep the group roster separate from self buffs.
local function GetOathUnits()
    local inRaid, grouped = read(IsInRaid), read(IsInGroup)
    local count = read(GetNumGroupMembers)
    if inRaid == true then
        if not number(count) or count < 1 or count > 40 then return end
        local units = {}
        for index = 1, count do units[index] = "raid" .. index end
        return units, "raid:" .. count
    end
    if grouped == false or count == 0 then return { "player" }, "solo" end
    if inRaid ~= false or not number(count) or count < 1 or count > 5 then return end
    local units = { "player" }
    for index = 1, count - 1 do units[#units + 1] = "party" .. index end
    return units, "party:" .. count
end

local function OathCasterIsPlayer(aura, unit)
    local caster = read(function() return aura.sourceUnit end)
    if caster == "player" then return true end
    if type(caster) == "string" and caster ~= "" then
        local own = read(UnitIsUnit, caster, "player")
        if type(own) == "boolean" then return own end
    end
    local instanceID = read(function() return aura.auraInstanceID end)
    if number(instanceID) then
        local filtered = read(C_UnitAuras and C_UnitAuras.IsAuraFilteredOutByInstanceID,
            unit, instanceID, OWN_BUFF_FILTER)
        if type(filtered) == "boolean" then return not filtered end
    end
    if read(function() return aura.isFromPlayerOrPlayerPet end) == false then return false end
end

local function ReadOathOnUnit(unit, name)
    local api = C_UnitAuras
    if not api then return nil, false end
    if read(UnitIsConnected, unit) == false then return nil, true end
    if unit ~= "player" and type(UnitExists) == "function" and read(UnitExists, unit) ~= true then return nil, false end
    -- A direct ID lookup can confirm absence without depending on localized
    -- spell names or the player's other buffs. If it finds someone else's
    -- Oath, continue with the player-filtered lookup for our own application.
    local aura, readable
    if unit == "player" and type(api.GetPlayerAuraBySpellID) == "function" then
        aura, readable = queryAura(api.GetPlayerAuraBySpellID, OATH_SPELL)
    else
        aura, readable = queryAura(api.GetUnitAuraBySpellID, unit, OATH_SPELL)
    end
    local observable = unit == "player" or read(UnitIsVisible, unit) ~= false
    local idAbsent = readable and not aura and observable
    if readable and aura and OathCasterIsPlayer(aura, unit) == true then return aura, true end
    if name and type(api.GetAuraDataBySpellName) == "function" then
        aura, readable = queryAura(api.GetAuraDataBySpellName, unit, name, OWN_BUFF_FILTER)
        if readable then
            if not aura then return nil, observable end
            local id = read(function() return aura.spellId end)
            if (not id or id == OATH_SPELL) and OathCasterIsPlayer(aura, unit) ~= false then return aura, true end
        end
    end
    if idAbsent then return nil, true end
    local complete = true
    for index = 1, 255 do
        aura, readable = queryAura(api.GetAuraDataByIndex, unit, index, OWN_BUFF_FILTER)
        if not readable then return nil, false end
        if not aura then return nil, complete and observable end
        local id = read(function() return aura.spellId end)
        if not number(id) then complete = false end
        if id == OATH_SPELL and OathCasterIsPlayer(aura, unit) ~= false then return aura, true end
    end
    return nil, false
end

local function ScanOath(now, restricted)
    if now < oathScan.nextAt then return end
    oathScan.nextAt = now + 1
    oathScan.lastAt = now
    oathScan.known, oathScan.present, oathScan.expires = false, false, nil
    oathScan.units, oathScan.key = GetOathUnits()
    oathScan.complete = false
    if not oathScan.units then return end
    oathScan.complete = true
    for _, unit in ipairs(oathScan.units) do
        if unit ~= "player" and type(UnitExists) == "function" and read(UnitExists, unit) == false
            and read(UnitIsConnected, unit) ~= false then oathScan.complete = false end
    end
    if restricted then return end
    local name = read(C_Spell and C_Spell.GetSpellName, OATH_SPELL)
    local complete = oathScan.complete
    for _, unit in ipairs(oathScan.units) do
        local aura, readable = ReadOathOnUnit(unit, name)
        if not readable then complete = false end
        if aura then
            local expires = read(function() return aura.expirationTime end)
            if not number(expires) or expires == 0 or expires > now then
                oathScan.known, oathScan.present = true, true
                oathScan.expires = number(expires) and expires or nil
                return
            end
        end
    end
    oathScan.known = complete
end

local function SetOathDuration(native, slot)
    if not native.formatter or slot.durationFailed then return end
    local ok, err = pcall(function()
        if not slot.label then
            local label = slot.button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            label:SetPoint("LEFT", native.root, "LEFT")
            label:SetJustifyH("LEFT")
            label:SetWordWrap(false)
            label:SetFont(label:GetFont(), 16, "OUTLINE")
            label:SetTextColor(1, 0.82, 0.35)
            label:SetShadowColor(0, 0, 0, 1)
            label:SetShadowOffset(1, -1)
            slot.label = label
        end
        slot.button:SetDurationText(slot.label, { textFormatter = native.formatter })
    end)
    if not ok then
        slot.durationFailed = true
        if slot.label then pcall(slot.label.Hide, slot.label) end
        if not native.durationWarning then
            native.durationWarning = true
            iST:DebugMsg("Native Oath duration unavailable: " .. tostring(err), 2)
        end
    end
end

-- Use one native presence group per recipient. All missing-aura clips must
-- be open for the single warning to be visible. The same aura button renders
-- the expiry message, so a separate set of raid aura containers is avoidable.
local function CreateOathEntry(native, previous)
    local entry = { buttons = {}, container = CreateBuffContainer(native.root), formatter = native.formatter }
    entry.container:SetEnabled(false)
    entry.container:AddAuraGroup("own", OWN_BUFF_FILTER, {
        candidateFilters = { includeSpellIDs = { [OATH_SPELL] = true } },
        maxFrameCount = 1,
        layout = { elementWidth = AURA_WARNING_SPAN, elementHeight = 1 },
        initializeFrame = function(button)
            button:EnableMouse(false)
            local slot = { button = button }
            entry.buttons[#entry.buttons + 1] = slot
            SetOathDuration(native, slot)
        end,
    })
    entry.clip = CreateBuffAbsenceClip(native.root, entry.container, 1, previous and previous.clip)
    return entry
end

local function ConfigureOathNative(native, units, key, settings, icon, title)
    local styleChanged = not native.formatter or native.showIcon ~= settings.showIcon
        or native.showTime ~= settings.showTime or native.warningSeconds ~= settings.warningSeconds
    if styleChanged then
        local ok, formatter = pcall(CreateBuffExpiryFormatter, settings, icon, title)
        native.formatter = ok and formatter or nil
    end
    local count = units and #units or 0
    for index = 1, count do
        local entry = native.entries[index]
        if not entry then
            entry = CreateOathEntry(native, native.entries[index - 1])
            native.entries[index] = entry
        elseif entry.formatter ~= native.formatter then
            for _, slot in ipairs(entry.buttons) do
                SetOathDuration(native, slot)
            end
            entry.formatter = native.formatter
        end
        if entry.unit ~= units[index] then
            local result = entry.container:SetUnit(units[index])
            if secret(result) or result == false then error("Oath recipient unavailable") end
            entry.unit = units[index]
        end
        if not entry.enabled then entry.container:SetEnabled(true); entry.enabled = true end
    end
    for index = count + 1, #native.entries do
        local entry = native.entries[index]
        if entry.enabled then entry.container:SetEnabled(false); entry.enabled = false end
    end
    if count > 0 then
        local clip = native.entries[count].clip
        if not native.missing then native.missing = CreateBuffWarningRow(native.root, clip)
        elseif native.missing:GetParent() ~= clip then native.missing:SetParent(clip) end
        RenderReminder(native.missing, settings.showIcon, icon, MissingBuffMessage("OATH", nil, title), "", true)
    end
    native.key, native.enabled, native.configured = key, count > 0, count > 0
    native.showIcon, native.showTime, native.warningSeconds = settings.showIcon, settings.showTime, settings.warningSeconds
end

local function SyncOathNative(frame, settings, enabled, icon, title)
    local native = frame.nativeBuff
    local key = enabled and oathScan.complete and oathScan.key or nil
    if not key and (not native or not native.enabled) then return end
    if native and native.key == key and native.configured and native.showIcon == settings.showIcon
        and native.showTime == settings.showTime and native.warningSeconds == settings.warningSeconds then return end
    if iST:AreNativeAuraUpdatesRestricted() or frame.nativeBuffFailed then return end
    if not native then
        if not iST.EnsureNativeAuraContainer() then return end
        local root = CreateFrame("Frame", nil, frame)
        root:SetAllPoints(frame)
        root:EnableMouse(false)
        root:Hide()
        native = { root = root, entries = {} }
        frame.nativeBuff = native
    end
    local ok, err = pcall(ConfigureOathNative, native, key and oathScan.units, key, settings, icon, title)
    if not ok then
        native.configured, native.enabled = false, false
        native.root:Hide()
        for _, entry in ipairs(native.entries) do pcall(entry.container.SetEnabled, entry.container, false) end
        frame.nativeBuffFailed = true
        iST:DebugMsg("Native Oath reminder could not be configured: " .. tostring(err), 2)
    end
end

function iST:UpdateReminders(fromBuffUpdate)
    if not self.ReminderFrames then return end
    local now, state = GetTime(), self.State
    local fury, hammer = iSTSettings.reminders.FURY, iSTSettings.reminders.HAMMER
    local retryTalentTree = state.ReminderTalentTree == nil
        and ((fury.enabled and fury.protOnly and not HiddenInBattleground(fury))
            or ((hammer.enabled or hammer.glowActionButton) and hammer.retOnly and not HiddenInBattleground(hammer)))
        and paladinRemindersEnabled()
        and read(InCombatLockdown) == false and read(UnitAffectingCombat, "player") == false
    local refreshedTalentTree = retryTalentTree and now >= nextTalentTreeRead
    if refreshedTalentTree then
        nextTalentTreeRead = now + 1
        refreshReminderTalentTree()
        retryTalentTree = state.ReminderTalentTree == nil
    end
    -- Ability frames already poll their own readiness and cooldowns. Refresh
    -- their layout periodically during buff updates, and immediately on settings
    -- changes, previews, talent changes and other gameplay events.
    if not fromBuffUpdate or now >= nextAbilityLayoutAt or refreshedTalentTree or state.EditMode or next(previewUntil) then
        nextAbilityLayoutAt = now + ABILITY_LAYOUT_REFRESH_SECONDS
        local watchActionButtons = false
        for _, kind in ipairs(self.AbilityReminderKinds) do
            local settings = iSTSettings.reminders[kind]
            if iSTSettings.enabled and settings.glowActionButton and not HiddenInBattleground(settings) then
                watchActionButtons = true
                break
            end
        end
        ConfigureActionGlowEvents(watchActionButtons)
        for _, kind in ipairs(self.AbilityReminderKinds) do
            local frame = self.ReminderFrames[kind]
            local settings = iSTSettings.reminders[kind]
            if settings.enabled or settings.glowActionButton or frame.abilityWatching or frame.auraTracking
                or frame.actionCleanupPending then
                UpdateAbilityDisplay(frame, kind, now)
            end
        end
    end
    local oathNative = self.ReminderFrames.OATH.nativeBuff
    if not (buffRemindersEnabled() or next(previewUntil) or state.EditMode or worker:IsShown()
        or (oathNative and oathNative.enabled)) then
        if retryTalentTree then worker:Show() end
        return
    end
    local paladinVisible = paladinRemindersEnabled()
    local awareness = iSTSettings.reminders.AWARENESS
    local rested = iSTSettings.reminders.WELL_RESTED
    local awarenessEligible = awareness.enabled and BuffReminderVisible("AWARENESS", awareness, paladinVisible)
        and CanShowAwarenessReminder()
    local restedEligible = rested.enabled and BuffReminderVisible("WELL_RESTED", rested, paladinVisible)
        and self:CanUseWellRestedReminder()
    local dead = iSTSettings.enabled and read(UnitIsDeadOrGhost, "player") == true
    local mounted = self:IsPlayerMounted()
    local ticking = retryTalentTree
    local onTaxi
    -- A Seal rescan can refresh reminders while combat-end events are still being dispatched.
    local lockdown = read(InCombatLockdown)
    local unitCombat = lockdown ~= true and read(UnitAffectingCombat, "player")
    local confirmedCombat = lockdown == true or unitCombat == true
    local inCombat = confirmedCombat or (lockdown == nil and unitCombat == nil and state.InCombat == true)
    local auraRestricted = self:ArePlayerAurasRestricted()
    if state.ReminderAuraRestricted ~= auraRestricted then
        state.ReminderAuraRestricted = auraRestricted
        nextBuffScan = 0
        oathScan.nextAt = 0
        self:DebugMsg(auraRestricted and "Reminder aura reads are restricted."
            or "Reminder aura reads are available.", 3)
    end
    local furyVisible = paladinVisible and not HiddenInBattleground(fury)
    local furyActive = furyVisible and furySpecAllowed(fury)
    local furySpecPending = furyVisible and fury.enabled and fury.protOnly and state.ReminderTalentTree == nil
    if furyActive then
        if now >= (state.FuryNextCheckAt or 0) then self:RefreshReminderFury() end
    elseif not furySpecPending and state.FuryNextCheckAt then
        resetFuryAuraState(state)
    end
    SyncBuffWatches(paladinVisible, restedEligible)
    scanBuffReminders(now, inCombat, auraRestricted, awarenessEligible)
    local oathSettings = iSTSettings.reminders.OATH
    local oathEnabled = oathSettings.enabled and paladinVisible and HasOathTalent()
        and not HiddenInBattleground(oathSettings)
    local oathRestricted = oathEnabled and (auraRestricted
        or read(C_Secrets and C_Secrets.ShouldSpellAuraBeSecret, OATH_SPELL) == true)
    if oathEnabled then
        if oathScan.restricted ~= oathRestricted then oathScan.nextAt = 0 end
        oathScan.restricted = oathRestricted
        ScanOath(now, oathRestricted)
    else oathScan.nextAt = 0 end
    for _, kind in ipairs(self.BuffReminderKinds) do
        local frame = self.ReminderFrames[kind]
        local settings = iSTSettings.reminders[kind]
        local awareness = kind == "AWARENESS"
        local generic = self.GenericReminderKinds[kind]
        local visible = BuffReminderVisible(kind, settings, paladinVisible)
        if kind == "WELL_RESTED" then visible = restedEligible end
        if kind == "OATH" then visible = oathEnabled end
        if visible and settings.enabled and (not awareness or awarenessEligible)
            and (kind ~= "FURY" or furyActive) then ticking = true end
        if previewUntil[kind] and now >= previewUntil[kind] then previewUntil[kind] = nil end
        local preview = previewUntil[kind] ~= nil or state.EditMode and settings.enabled
        local known, active, expires, icon, title, trackedPresent, stacks, unknownCaster
        local watch = buffWatches[kind]
        if kind == "FURY" then
            known, active, expires = state.FuryKnown, state.FuryPresent, state.FuryExpiresAt
            title = L["ReminderFury"]
        elseif kind == "SEAL" then
            known, expires = state.SealStatusKnown, state.SealExpiresAt
            active = state.CurrentSealName ~= nil and expires and expires > now
            title = state.CurrentSealName or L["ReminderSeal"]
            icon = state.CurrentSealIcon
            if secret(icon) then icon = nil end
        elseif kind == "OATH" then
            title = self:GetReminderTitle(kind)
            if oathEnabled then
                known, active, expires = oathScan.known, oathScan.present, oathScan.expires
                if not frame.fallbackIcon then frame.fallbackIcon = read(C_Spell and C_Spell.GetSpellTexture, OATH_SPELL) end
                icon = frame.fallbackIcon
            end
        else
            title = self:GetReminderTitle(kind)
            if watch then
                known, active, expires, icon, trackedPresent, stacks, unknownCaster = GetBuffStatus(watch, now, auraRestricted)
                title, icon = watch.title, icon or watch.icon
            end
        end
        if secret(icon) then icon = nil end
        local remaining = number(expires) and expires > 0 and math.max(0, expires - now) or nil
        if remaining == 0 then active = false end
        if auraRestricted then
            if kind == "SEAL" and (not active or state.SealGeneration == state.ReminderSealGenerationAtEntry) then known = false end
            if kind == "FURY" and not active then known = false end
        end
        local eligible = not (settings.hideWhileMounted and mounted) and not (settings.hideWhileDead and dead)
        if awareness and not awarenessEligible then eligible = false end
        if kind == "FURY" then
            if not furyActive then eligible = false end
            if settings.dungeonsOnly then
                local inInstance, instanceType = read(IsInInstance)
                if inInstance ~= true or (instanceType ~= "party" and instanceType ~= "raid") then
                    eligible = false
                end
            end
            if settings.partyOnly and read(IsInGroup) ~= true then eligible = false end
        else
            if not generic and settings.onlyInCombat and not inCombat then eligible = false end
            if kind == "SEAL" and settings.hideAfterIdle and not inCombat
                and now - lastSealCombatAt >= SEAL_IDLE_HIDE_SECONDS then
                eligible = false
            end
        end
        if visible and settings.enabled and eligible and not preview then
            if settings.hideOnFishingPole and IsFishingPoleEquipped(now) then eligible = false end
            if eligible and settings.hideOnTaxi then
                if onTaxi == nil then onTaxi = not not read(UnitOnTaxi, "player") end
                if onTaxi then eligible = false end
            end
            if eligible and settings.hideInCapitals and inCapital(now) then eligible = false end
        end
        local needsStacks = watch and watch.minimumStacks and stacks and stacks < watch.minimumStacks
        local restingTime = kind == "WELL_RESTED" and not auraRestricted and GetSleepingBagTime(now, stacks or 0, expires)
        local mealTime, drinking
        if kind == "WELL_FED" and not inCombat and not auraRestricted then
            mealTime, drinking = GetMealTime(now, active, expires)
        end
        local activityTime = restingTime or mealTime
        local expiring = kind ~= "WELL_RESTED" and remaining and settings.warningSeconds > 0
            and remaining <= settings.warningSeconds
        local warning = known and (not active or needsStacks or expiring)
        -- Well Fed has many spell IDs. Its localized aura name covers food ranks
        -- without a fixed list that could show a false missing warning in combat.
        if kind == "OATH" then
            SyncOathNative(frame, settings, oathEnabled, icon or 134400, title)
        elseif kind ~= "WELL_FED" and not inCombat then
            local nativeWatch = watch
            if (kind == "SEAL" and visible and settings.enabled) or (kind == "FURY" and furyActive) then
                nativeWatch = GetNativeSelfWatch(kind)
            end
            SyncNativeBuffWarning(frame, kind, visible and nativeWatch or nil, settings)
        end
        local native = frame.nativeBuff
        local displayVisible = visible and not (generic and inCombat and settings.hideInCombat)
        local useNative = auraRestricted or unknownCaster or (inCombat and watch ~= nil)
        if kind == "OATH" then
            useNative = (oathRestricted or not known or (active and expires == nil and settings.warningSeconds > 0))
                and oathScan.complete == true
                and native and native.key == oathScan.key
        end
        local showNative = (useNative and not preview and displayVisible and settings.enabled and eligible
            and native and native.enabled and native.configured) == true
        local show = showNative or (displayVisible and (preview or (settings.enabled and eligible
            and (activityTime ~= nil or warning)))) == true
        if kind == "OATH" and settings.enabled and iSTSettings.debugMode then
            local status = not paladinVisible and "addon disabled or class filter"
                or not oathEnabled and "spell or visibility filter not confirmed"
                or not eligible and "hidden by reminder settings"
                or showNative and "native aura display"
                or not known and "aura status unavailable"
                or not active and "missing" or expiring and "expiring" or "active"
            local message = string.format("Oath of Light: %s; %s; %s; display %s.",
                oathScan.talentSource or "spell not checked", oathScan.key or "roster unavailable",
                status, show and "shown" or "hidden")
            if oathScan.debugMessage ~= message then
                oathScan.debugMessage = message
                self:DebugMsg(message, 3)
            end
        end
        -- A Fury timer can become stale while its aura is unreadable in combat.
        -- Sound "missing" only after Fury itself was confirmed absent.
        local soundActive = kind == "FURY" and state.FuryPresent == true or active and not needsStacks
        -- Preserve the last sound stage if combat itself is temporarily unreadable.
        if confirmedCombat or not inCombat then
            self:UpdateReminderSound(kind, settings, confirmedCombat, eligible, displayVisible, preview, known, soundActive, warning)
        end
        if frame.displayShown ~= show then
            frame:SetShown(show)
            frame.displayShown = show
        end
        if frame.nativeVisible ~= showNative then
            if native then native.root:SetShown(showNative) end
            frame.artwork:SetShown(not showNative)
            frame.nativeVisible = showNative
        end
        local strata = preview and "DIALOG" or "MEDIUM"
        if frame.displayStrata ~= strata then
            frame:SetFrameStrata(strata)
            frame.displayStrata = strata
        end
        local movable = visible and state.EditMode == true and not iSTSettings.barLocked and settings.enabled and not inCombat
        if frame:IsMouseEnabled() ~= movable then frame:EnableMouse(movable) end
        if show and not showNative then
            if preview then
                if kind == "FURY" or kind == "SEAL" then title = self:GetReminderTitle(kind) end
                active, remaining = true, math.max(1, settings.warningSeconds)
            end
            local danger = not activityTime and (not active or needsStacks == true)
            local message
            if preview then message = title
            elseif restingTime then
                local count = stacks or 0
                local label = count >= RESTED_STACK_TARGET and "ReminderRefreshingWellRested" or "ReminderRestingStacks"
                message = L[label]:format(count, RESTED_STACK_TARGET)
            elseif mealTime then message = L[drinking and "ReminderDrinking" or "ReminderEating"]
            elseif active and not needsStacks then message = string.format(L["ReminderRefreshBuff"], title)
            else message = MissingBuffMessage(kind, trackedPresent and "ANY" or watch and watch.selection, title, stacks) end
            local timerText = preview and L["ReminderPreview"]
                or activityTime and L["ReminderTimeLeft"]:format(remainingText(activityTime))
                or kind ~= "WELL_RESTED" and settings.showTime and active and remaining
                    and string.format(L["ReminderTimeLeft"], remainingText(remaining)) or ""
            if settings.showIcon and not icon then
                local spell = remindersBySpell[kind] and remindersBySpell[kind][1]
                local spellID = spell and spell.id or kind == "FURY" and FURY_SPELL
                    or kind == "OATH" and OATH_SPELL
                    or kind == "SEAL" and self.SEAL_SPELL_IDS[iSTSettings.twistFromSeal]
                if frame.fallbackSpellID ~= spellID or not frame.fallbackIcon then
                    frame.fallbackIcon = spellID and read(C_Spell and C_Spell.GetSpellTexture, spellID)
                    frame.fallbackSpellID = spellID
                end
                icon = frame.fallbackIcon
            end
            RenderReminder(frame, settings.showIcon, icon or 134400, message, timerText, danger)
        end
    end
    if iSTSettings.enabled and (ticking or next(previewUntil) or state.EditMode) then
        worker:Show()
    else
        worker:Hide()
    end
    if state.EditMode then self:UpdateMoveOutlines() end
end

worker:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < BUFF_REFRESH_SECONDS then return end
    elapsed = 0
    iST:UpdateReminders(true)
end)

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    "PVP_MATCH_ACTIVE", "PVP_MATCH_COMPLETE",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
    "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "GROUP_ROSTER_UPDATE", "SPELLS_CHANGED",
    "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "BAG_UPDATE_DELAYED",
    "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED",
    "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_NODE_CHANGED",
    "TRAIT_TREE_CURRENCY_INFO_UPDATED" }) do
    if C_EventUtils.IsEventValid(event) then
        local registered = false
        if (event == "UNIT_AURA" or event == "UNIT_SPELLCAST_SUCCEEDED") and type(events.RegisterUnitEvent) == "function" then
            local ok, result = pcall(events.RegisterUnitEvent, events, event, "player")
            registered = ok and result == true
        end
        if not registered then events:RegisterEvent(event) end
    end
end
events:SetScript("OnEvent", function(_, event, ...)
    if not iSTSettings or not iST.ReminderFrames then return end
    if event == "SPELLS_CHANGED" then
        oathScan.talentChecked = nil
        if iSTSettings.reminders.OATH.enabled then
            oathScan.nextAt = 0
            iST:UpdateReminders(true)
        end
        return
    end
    if event == "GROUP_ROSTER_UPDATE" then
        if iSTSettings.reminders.OATH.enabled then
            oathScan.nextAt = math.min(oathScan.nextAt, math.max(GetTime(), (oathScan.lastAt or 0) + 0.5))
        end
        return
    end
    if event == "UNIT_AURA" or event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit = ...
        if secret(unit) or unit ~= "player" then return end
    end
    if event == "PLAYER_EQUIPMENT_CHANGED" then
        local slot = ...
        if number(slot) and slot ~= MAIN_HAND_SLOT then return end
        fishingPoleEquipped, nextFishingPoleCheckAt = nil, 0
        iST:UpdateReminders()
        return
    end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        fishingPoleEquipped, nextFishingPoleCheckAt = nil, 0
    end
    if event == "PVP_MATCH_COMPLETE" then
        iST.State.ReminderMatchComplete = true
        return
    elseif event == "PVP_MATCH_ACTIVE" then
        if iST.State.ReminderMatchComplete then iST.State.ReminderSoundStages = nil end
        iST.State.ReminderMatchComplete = nil
        local wasBattleground = reminderInstanceType == "pvp"
        reminderInstanceType = nil
        if not wasBattleground and GetReminderInstanceType() == "pvp" then iST:UpdateReminders() end
        return
    end
    if event == "BAG_UPDATE_DELAYED" then
        awarenessItem = nil
        if iSTSettings.reminders.AWARENESS.enabled then
            nextBuffScan = 0
            iST:UpdateReminders()
        end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        lastSealCombatAt = GetTime()
        nextBuffScan = 0
        oathScan.nextAt = 0
        if not oathScan.talentKnown then oathScan.talentChecked = nil end
        if not abilityTalentsComplete then activeAbilityTalents = nil end
        for _, kind in ipairs(iST.AbilityReminderKinds) do
            local frame = iST.ReminderFrames[kind]
            if frame.abilityRank == false then frame.abilityRank = nil end
        end
    elseif event == "PLAYER_LOGIN" then
        lastSealCombatAt = GetTime()
        oathScan.talentChecked = nil
        reminderInstanceType, awarenessItem, playerLevel = nil, nil, nil
        if activeBlessingSpec then RefreshBlessingSpec() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        nextBuffScan = 0
        oathScan.nextAt = 0
        if activeBlessingSpec then RefreshBlessingSpec() end
        InvalidateAbilityRanks()
        for _, watch in pairs(buffWatches) do
            watch.auras, watch.known = {}, nil
        end
        buffWatches.RESTING, buffWatches.EATING = nil, nil
        local state = iST.State
        state.ReminderSealGenerationAtEntry = state.SealGeneration
        state.ReminderMatchComplete = nil
        resetFuryAuraState(state)
    elseif event == "PLAYER_LEVEL_UP" then
        local level = ...
        playerLevel = number(level) and level > 0 and level or nil
    end
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS"
        or event == "ZONE_CHANGED_NEW_AREA" then
        nextCapitalCheck = 0
        reminderInstanceType = nil
        if iSTSettings.reminders.AWARENESS.enabled then nextBuffScan = 0 end
        if event == "PLAYER_ENTERING_WORLD" then awarenessItem = nil end
    end
    if event == "PLAYER_TALENT_UPDATE" or event == "TRAIT_CONFIG_UPDATED" or event == "ACTIVE_TALENT_GROUP_CHANGED"
        or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "TRAIT_NODE_CHANGED" or event == "TRAIT_TREE_CURRENCY_INFO_UPDATED" then
        if event == "PLAYER_SPECIALIZATION_CHANGED" and (secret((...)) or (...) ~= "player") then return end
        -- Talent events can arrive before the active tree reflects the edit.
        -- Wait for the event burst to settle, then cache the next readable result.
        iST.State.ReminderTalentTree = nil
        nextTalentTreeRead = GetTime() + 0.3
        if activeBlessingSpec and (event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED"
            or event == "PLAYER_SPECIALIZATION_CHANGED") then RefreshBlessingSpec() end
        local hadTalentRead = activeAbilityTalents ~= nil
        InvalidateAbilityRanks()
        if (hadTalentRead or activeBlessingSpec) and not talentRefreshPending then
            talentRefreshPending = true
            C_Timer.After(0.3, function()
                talentRefreshPending = nil
                if activeBlessingSpec then RefreshBlessingSpec() end
                InvalidateAbilityRanks()
                iST:UpdateReminders()
            end)
        end
    end
    if not buffRemindersEnabled() then
        if event ~= "UNIT_AURA" and event ~= "UNIT_SPELLCAST_SUCCEEDED" then iST:UpdateReminders() end
        return
    end
    local fury = iSTSettings.reminders.FURY
    local furyActive = furySpecAllowed(fury) and paladinRemindersEnabled() and not HiddenInBattleground(fury)
    if event == "UNIT_AURA" then
        local _, info = ...
        if not secret(info) and type(info) == "table" then
            local changed = UpdateBuffAuras(info)
            local furyFromEvent, furyRefresh
            if furyActive then
                furyFromEvent, furyRefresh = UpdateFuryAuras(info)
                if furyRefresh and not furyFromEvent then iST:RefreshReminderFury() end
            end
            if changed or furyFromEvent or furyRefresh then iST:UpdateReminders(true) end
        end
        -- Unknown or unrelated aura changes are covered by the periodic buff
        -- scan. They do not need to rebuild all of the reminder displays.
        return
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if secret(unit) or unit ~= "player" or not number(spellID) then return end
        if spellID ~= FURY_SPELL then
            local blessing, aura = buffWatches.BLESSING, buffWatches.AURA
            if spellID == OATH_SPELL and iSTSettings.reminders.OATH.enabled then
                oathScan.nextAt = 0
                C_Timer.After(0.1, function()
                    oathScan.nextAt = 0
                    if iSTSettings.reminders.OATH.enabled then iST:UpdateReminders() end
                end)
            elseif (blessing and blessing.ids[spellID]) or (aura and aura.ids[spellID]) then
                nextBuffScan = 0
                iST:UpdateReminders()
            elseif RecordMealCast(spellID) then
                iST:UpdateReminders()
            end
            return
        end
        if not furyActive then return end
        local state = iST.State
        state.FuryKnown, state.FuryPresent, state.FuryAuraID = true, true, nil
        state.FuryRemovalPending, state.FuryPendingMissingAt = nil, nil
        state.FuryExpiresAt = state.FuryDuration and state.FuryDuration > 0 and GetTime() + state.FuryDuration or nil
        state.FuryConfirmUntil = GetTime() + 0.75
    end
    if furyActive then iST:RefreshReminderFury() end
    iST:UpdateReminders()
end)
