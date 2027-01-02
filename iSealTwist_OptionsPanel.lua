-- Settings window and shared controls.

local addonName, iST = ...
local L = iST.L or {}
local Colors = iST.Colors or {}

local print = function(...) iST:PrintToChat(...) end

local BACKDROP_TEMPLATE = "BackdropTemplate"
local CHECKBOX_TEMPLATE = InterfaceOptionsCheckButtonTemplate and "InterfaceOptionsCheckButtonTemplate" or "UICheckButtonTemplate"
local iconPath = iST.AddonPath .. "Images\\Logo_iST.blp"
local ORANGE = { 1, 0.59, 0.09 }
local DESCRIPTION_COLOR = { 0.75, 0.71, 0.64 }
local openDropdown

local function DisplayVisibilityOptions()
    return {
        { value = "ALWAYS", text = L["VisibilityAlways"] },
        { value = "COMBAT", text = L["VisibilityCombat"] },
        { value = "COMBAT_OR_AURA", text = L["VisibilityCombatAura"] },
    }
end

local function CombatLocked()
    if type(InCombatLockdown) ~= "function" then return false end
    local locked = InCombatLockdown()
    return (issecretvalue and issecretvalue(locked)) or locked == true
end

local function HideOwnedTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local function ShowDisabledTooltip(owner)
    if not GameTooltip or not owner.disabledReason then return end
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
    GameTooltip:SetText(owner.disabledReason, 1, 0.86, 0.63, 1, true)
    GameTooltip:Show()
end

local function SetDisabledReason(owner, reason)
    if owner.disabledReason == reason then return end
    owner.disabledReason = reason
    if GameTooltip and GameTooltip:IsOwned(owner) then
        if reason then ShowDisabledTooltip(owner) else HideOwnedTooltip(owner) end
    end
end

local function CreateDisabledHover(control)
    -- A separate hit area can receive mouse motion even when the control is disabled.
    local parent = control:GetParent()
    local hover = CreateFrame("Frame", nil, parent)
    local row = control.disabledHoverRow
    if row then
        hover:SetPoint("TOPLEFT", parent, "TOPLEFT", row[1], row[2])
        hover:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", -(row[4] or 20), row[3])
    else
        hover:SetAllPoints(control)
    end
    hover:SetFrameLevel(control:GetFrameLevel() + 1)
    hover:EnableMouse(true)
    hover:EnableMouseWheel(false)
    hover:SetScript("OnEnter", ShowDisabledTooltip)
    hover:SetScript("OnLeave", HideOwnedTooltip)
    hover:SetScript("OnHide", HideOwnedTooltip)
    return hover
end

local function OtherSealSelected(key, label)
    local reason = L["SettingsSealAlreadySelected"]:format(L[label])
    return function(option)
        if option.value == iSTSettings[key] then return reason end
    end
end

local function GetSealPairOptions()
    local options = {}
    for seal, spellID in pairs(iST.SEAL_SPELL_IDS) do
        local texture = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)
        local icon = texture and ("|T" .. tostring(texture) .. ":16:16:0:0|t ") or ""
        options[#options + 1] = { value = seal, text = icon .. iST:GetSealDisplayName(seal) }
    end
    table.sort(options, function(first, second) return first.value < second.value end)
    return options
end

local PANEL_BACKDROP = {
    bgFile = "Interface\\BUTTONS\\WHITE8X8",
    edgeFile = "Interface\\BUTTONS\\WHITE8X8",
    edgeSize = 1,
}

local PANEL_COLORS = {
    window = { 0.023, 0.020, 0.017, 0.98 },
    header = { 0.048, 0.039, 0.030, 0.98 },
    sidebar = { 0.039, 0.033, 0.027, 0.98 },
    content = { 0.027, 0.024, 0.021, 0.98 },
    raised = { 0.057, 0.048, 0.038, 0.98 },
    control = { 0.075, 0.061, 0.044, 0.98 },
    controlBorder = { 0.36, 0.29, 0.20, 1 },
    selected = { 0.15, 0.10, 0.047, 1 },
    edge = { 0.38, 0.29, 0.18, 1 },
    rule = { 0.26, 0.21, 0.15, 0.90 },
    category = { 0.93, 0.75, 0.48 },
    text = { 0.97, 0.92, 0.83 },
    muted = { 0.77, 0.71, 0.62 },
}

local function StyleSettingsSurface(frame, header, role)
    frame:SetBackdrop(PANEL_BACKDROP)
    frame:SetBackdropColor(unpack(PANEL_COLORS[role or (header and "header" or "window")]))
    if header or role == "sidebar" or role == "content" then frame:SetBackdropBorderColor(0, 0, 0, 0)
    else frame:SetBackdropBorderColor(unpack(role and PANEL_COLORS.rule or PANEL_COLORS.edge)) end
end

local function AddPanelRule(parent, inset, y)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("BOTTOMLEFT", inset, y)
    rule:SetPoint("BOTTOMRIGHT", -inset, y)
    rule:SetHeight(1)
    rule:SetColorTexture(unpack(PANEL_COLORS.rule))
end

local function CreateSettingsHeader(frame, height, onClose)
    local header = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(height)
    StyleSettingsSurface(header, true)
    AddPanelRule(header, 0, 0)
    local close = CreateFrame("Button", nil, header)
    close:SetSize(28, 28)
    close:SetPoint("TOPRIGHT", -6, -5)
    local hover = close:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(close)
    hover:SetColorTexture(1, 0.72, 0.35, 0.12)
    for _, direction in ipairs({ -1, 1 }) do
        local line = close:CreateLine(nil, "ARTWORK")
        line:SetStartPoint("CENTER", close, -4, direction * 4)
        line:SetEndPoint("CENTER", close, 4, -direction * 4)
        line:SetThickness(1.5)
        line:SetColorTexture(unpack(PANEL_COLORS.text))
    end
    close:SetScript("OnClick", onClose or function() frame:Hide() end)
    header.CloseButton = close
    return header, close
end
iST.StyleSettingsSurface = StyleSettingsSurface
iST.CreateSettingsHeader = CreateSettingsHeader

local SIDEBAR_CHEVRON_OPEN = { -13, 2, -10, -1, -7, 2 }
local SIDEBAR_CHEVRON_CLOSED = { -11, 3, -8, 0, -11, -3 }
local function UpdateSidebarHeader(header, collapsed, active)
    local x1, y1, x2, y2, x3, y3 = unpack(collapsed and SIDEBAR_CHEVRON_CLOSED or SIDEBAR_CHEVRON_OPEN)
    local color = active and ORANGE or PANEL_COLORS.category
    header.label:SetTextColor(unpack(color))
    header.chevronStart:SetColorTexture(unpack(color))
    header.chevronStart:SetStartPoint("RIGHT", header, x1, y1)
    header.chevronStart:SetEndPoint("RIGHT", header, x2, y2)
    header.chevronEnd:SetColorTexture(unpack(color))
    header.chevronEnd:SetStartPoint("RIGHT", header, x2, y2)
    header.chevronEnd:SetEndPoint("RIGHT", header, x3, y3)
end

local function StylePanelNavigation(button, horizontal)
    button.face = button:CreateTexture(nil, "BACKGROUND")
    button.face:SetAllPoints(button)
    button.face:SetColorTexture(unpack(PANEL_COLORS.control))
    button.selection = button:CreateTexture(nil, "BACKGROUND")
    button.selection:SetAllPoints(button)
    button.selection:SetColorTexture(unpack(PANEL_COLORS.selected))
    button.accent = button:CreateTexture(nil, "ARTWORK")
    if horizontal then
        button.accent:SetPoint("BOTTOMLEFT", 3, 0)
        button.accent:SetPoint("BOTTOMRIGHT", -3, 0)
        button.accent:SetHeight(2)
    else
        button.accent:SetPoint("TOPLEFT", 0, -4)
        button.accent:SetPoint("BOTTOMLEFT", 0, 4)
        button.accent:SetWidth(2)
    end
    button.accent:SetColorTexture(unpack(ORANGE))
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints(button)
    hover:SetColorTexture(1, 0.78, 0.48, 0.08)
end

local function UpdatePanelNavigation(button, label, active)
    button.face:SetShown(not active)
    button.selection:SetShown(active)
    button.accent:SetShown(active)
    label:SetTextColor(unpack(active and PANEL_COLORS.text or PANEL_COLORS.muted))
end

local function ReadPlayerManaTrim(mana)
    local container = PlayerFrame and PlayerFrame.PlayerFrameContainer
    local art = container and container.FrameTexture
    if not (mana and art) then return end
    local atlas = art:GetAtlas()
    if (issecretvalue and issecretvalue(atlas)) or type(atlas) ~= "string" or atlas == "" then return end
    local x, y, width, height = art:GetRect()
    local manaX, manaY = mana:GetRect()
    if width <= 0 or height <= 0 then return end
    return atlas, x - manaX, y - manaY, width, height
end

local function StyleSettingsCheckbox(cb)
    cb:SetSize(24, 24)
    cb:SetNormalTexture("Interface\\BUTTONS\\WHITE8X8")
    cb:GetNormalTexture():SetVertexColor(0, 0, 0, 0)
    cb:SetPushedTexture("Interface\\BUTTONS\\WHITE8X8")
    cb:GetPushedTexture():SetVertexColor(0.18, 0.13, 0.06, 1)
    cb:SetHighlightTexture("Interface\\BUTTONS\\WHITE8X8", "ADD")
    cb:GetHighlightTexture():SetVertexColor(0.5, 0.32, 0.09, 0.25)
    local background = CreateFrame("Frame", nil, cb, BACKDROP_TEMPLATE)
    background:SetAllPoints(cb)
    background:SetFrameLevel(math.max(0, cb:GetFrameLevel() - 1))
    background:SetBackdrop(PANEL_BACKDROP)
    background:SetBackdropColor(0.035, 0.030, 0.022, 1)
    background:SetBackdropBorderColor(0.42, 0.32, 0.15, 1)
    cb:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    cb:GetCheckedTexture():SetVertexColor(1, 0.76, 0.30, 1)
    cb:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
    cb.Text:ClearAllPoints()
    cb.Text:SetPoint("LEFT", cb, "RIGHT", 8, 0)
end

local function StyleSettingsScroll(scrollFrame)
    local bar = scrollFrame.ScrollBar
    if not bar then return end
    for _, texture in ipairs({ bar:GetRegions() }) do
        if texture.IsObjectType and texture:IsObjectType("Texture") then texture:SetAlpha(0) end
    end
    -- The template can expose arrows under different keys. Hide its actual
    -- button children and prevent range updates from showing them again.
    local hiddenButtons = {}
    local function HideArrow(button)
        if not button or hiddenButtons[button] then return end
        if not button.IsObjectType or not button:IsObjectType("Button") then return end
        hiddenButtons[button] = true
        button:SetAlpha(0)
        button:EnableMouse(false)
        button:Hide()
        button:HookScript("OnShow", function(self) self:Hide() end)
    end
    HideArrow(bar.ScrollUpButton)
    HideArrow(bar.ScrollDownButton)
    for _, owner in ipairs({ bar, scrollFrame }) do
        for _, child in ipairs({ owner:GetChildren() }) do HideArrow(child) end
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", 6, -3)
    bar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", 6, 3)
    bar:SetWidth(8)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints(bar)
    track:SetColorTexture(0.11, 0.09, 0.06, 0.7)
    bar:SetThumbTexture("Interface\\BUTTONS\\WHITE8X8")
    bar:GetThumbTexture():SetSize(8, 28)
    bar:GetThumbTexture():SetVertexColor(0.72, 0.48, 0.17, 1)
    bar:GetThumbTexture():SetAlpha(1)
end
iST.StyleSettingsScroll = StyleSettingsScroll

-- Layout helpers return the next free row so descriptions can wrap naturally.

local SETTING_DESCRIPTIONS = {
    [L["BarVisibility"]] = L["BarVisibilityDesc"],
    [L["WrathCueCounter"]] = L["WrathCueCounterDesc"],
    [L["WrathCueCircles"]] = L["WrathCueCirclesDesc"],
    [L["WrathCueBarColor"]] = L["WrathCueBarColorDesc"],
    [L["StackBubbleStyle"]] = L["StackBubbleStyleDesc"],
    [L["StackCounterTextSize"]] = L["StackCounterTextSizeDesc"],
    [L["WrathCircleSize"]] = L["WrathCircleSizeDesc"],
    [L["PlayerPipSize"]] = L["PlayerPipSizeDesc"],
    [L["PlayerPipFrameStyle"]] = L["PlayerPipFrameStyleDesc"],
    [L["VerticalSwordHeight"]] = L["VerticalSwordHeightDesc"],
    [L["VerticalSwordOpacity"]] = L["VerticalSwordOpacityDesc"],
    [L["VerticalSwordCorrectGlowSize"]] = L["VerticalSwordCorrectGlowSizeDesc"],
    [L["VerticalSwordWrongGlowSize"]] = L["VerticalSwordWrongGlowSizeDesc"],
    [L["CenterSwitchMode"]] = L["CenterSwitchModeDesc"],
    [L["CenterSwitchPhrase"]] = L["CenterSwitchPhraseDesc"],
    [L["CenterAttackPhrase"]] = L["CenterAttackPhraseDesc"],
    [L["ReminderEnable"]] = L["ReminderEnableDesc"],
    [L["ReminderChooseBlessing"]] = L["ReminderChooseBlessingDesc"],
    [L["ReminderChooseAura"]] = L["ReminderChooseAuraDesc"],
    [L["OnlyInCombat"]] = L["ReminderOnlyInCombatDesc"],
    [L["ReminderThreshold"]] = L["ReminderThresholdDesc"],
    [L["ReminderShowIcon"]] = L["ReminderShowIconDesc"],
    [L["ReminderShowTime"]] = L["ReminderShowTimeDesc"],
    [L["ReminderScale"]] = L["ReminderScaleDesc"],
    [L["AbilityDisplayScale"]] = L["AbilityDisplayScaleDesc"],
    [L["SelfHealThreshold"]] = L["SelfHealThresholdDesc"],
    [L["AbilityDisplayChargeArcSize"]] = L["AbilityDisplayChargeArcSizeDesc"],
    [L["AbilityDisplayChargeArcColor"]] = L["AbilityDisplayChargeArcColorDesc"],
    [L["ReminderSoundExpiring"]] = L["ReminderSoundExpiringDesc"],
    [L["ReminderSoundMissing"]] = L["ReminderSoundMissingDesc"],
    [L["SoundChoice"]] = L["SoundChoiceDesc"],
    [L["BarStyle"]] = L["BarStyleDesc"],
    [L["BarTexture"]] = L["BarTextureDesc"],
    [L["BarWidth"]] = L["BarWidthDesc"],
    [L["BarHeight"]] = L["BarHeightDesc"],
    [L["IconSize"]] = L["IconSizeDesc"],
    [L["SwingTextSize"]] = L["SwingTextSizeDesc"],
    [L["CurrentSealTextSize"]] = L["CurrentSealTextSizeDesc"],
    [L["LatencyTextSize"]] = L["LatencyTextSizeDesc"],
    [L["ColorBar"]] = L["ColorBarDesc"],
    [L["ColorWrongSeal"]] = L["ColorWrongSealDesc"],
    [L["ColorBorderNormal"]] = L["ColorBorderNormalDesc"],
    [L["PreviewSealColor"]] = L["PreviewSealColorDesc"],
    [L["WrathColorScheme"]] = L["WrathColorSchemeDesc"],
    [L["ColorSwitchMessage"]] = L["ColorSwitchMessageDesc"],
    [L["ColorAttackMessage"]] = L["ColorAttackMessageDesc"],
    [L["ColorNameplateEcho"]] = L["ColorNameplateEchoDesc"],
    [L["ColorEchoTimerText"]] = L["ColorEchoTimerTextDesc"],
    [L["EchoSideLineHeight"]] = L["EchoSideLineHeightDesc"],
    [L["EchoSideLineSpacing"]] = L["EchoSideLineSpacingDesc"],
    [L["EchoSideLineColor"]] = L["EchoSideLineColorDesc"],
    [L["NameplateEchoStyle"]] = L["NameplateEchoStyleDesc"],
    [L["NameplateEchoScale"]] = L["NameplateEchoScaleDesc"],
    [L["NameplateEchoPipSize"]] = L["NameplateEchoPipSizeDesc"],
    [L["NameplateEchoOffset"]] = L["NameplateEchoOffsetDesc"],
    [L["NameplateEchoGlow"]] = L["NameplateEchoGlowDesc"],
    [L["ProfileChoose"]] = L["ProfileChooseDesc"],
    [L["DebugMode"]] = L["DebugModeDesc"],
}

local function SetDescriptionText(label, text)
    if Colors.Gray then text = text:gsub("^" .. Colors.Gray .. "(.*)|r$", "%1") end
    label:SetTextColor(unpack(DESCRIPTION_COLOR))
    label:SetText(text)
end

local function CreateSettingDescription(parent, text, xOffset, yOffset, width)
    if not text or text == "" then return nil, yOffset end
    local description = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    description:SetPoint("TOPLEFT", parent, "TOPLEFT", xOffset, yOffset)
    description:SetWidth(width)
    description:SetJustifyH("LEFT")
    description:SetWordWrap(true)
    SetDescriptionText(description, text)
    return description, yOffset - math.max(12, description:GetStringHeight()) - 8
end

local function CreateSectionHeader(parent, text, yOffset)
    parent.settingsSection = text
    if parent.indexSetting then parent:indexSetting(text, yOffset) end
    local header = CreateFrame("Frame", nil, parent)
    header:SetHeight(24)
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, yOffset)
    header:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, yOffset)
    AddPanelRule(header, 0, 0)

    local label = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", header, "LEFT", 8, 0)
    label:SetText(((text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    label:SetTextColor(unpack(PANEL_COLORS.category))

    return header, yOffset - 34
end

local setupRefreshers
local function TrackSetupRefresh(callback)
    if setupRefreshers then setupRefreshers[#setupRefreshers + 1] = callback end
end

local function CreateSettingsCheckbox(parent, label, descText, yOffset, getFunc, setFunc, indent)
    if parent.indexSetting then parent:indexSetting(label, yOffset, descText or SETTING_DESCRIPTIONS[label]) end
    indent = indent or 0
    local cb = CreateFrame("CheckButton", nil, parent, CHECKBOX_TEMPLATE)
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", 20 + indent, yOffset)
    if not cb.Text then
        cb.Text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        cb.Text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    end
    StyleSettingsCheckbox(cb)
    cb.Text:SetText(label)
    cb.Text:SetFontObject(GameFontHighlight)
    cb.Text:SetTextColor(0.96, 0.90, 0.78)
    cb:SetChecked(getFunc())
    TrackSetupRefresh(function() cb:SetChecked(getFunc()) end)
    cb:SetScript("OnClick", function(self)
        setFunc(self:GetChecked() and true or false)
        if iST.InvalidateBarState then iST:InvalidateBarState() end
        if iST.SettingsFrame and iST.SettingsFrame.RefreshAvailability then
            iST.SettingsFrame.RefreshAvailability()
        end
    end)

    -- The checkbox template is taller than its label. Reserve the whole control
    -- before placing descriptions or the next row underneath it.
    local nextY = yOffset - math.max(24, cb:GetHeight()) - 6
    local description
    description, nextY = CreateSettingDescription(parent, descText or SETTING_DESCRIPTIONS[label],
        52 + indent, nextY, parent:GetWidth() - 72 - indent)
    cb.disabledHoverRow = { 20 + indent, yOffset, nextY + 4 }

    function cb:SetControlEnabled(enabled)
        enabled = enabled == true
        if self:IsEnabled() == enabled then return end
        if enabled then self:Enable() else self:Disable() end
        self:SetAlpha(enabled and 1 or 0.4)
        if description then description:SetAlpha(enabled and 1 or 0.4) end
    end

    return cb, nextY
end

local function CreateCustomSlider(parent, label, yOffset, minVal, maxVal, step, getFunc, setFunc, formatFunc)
    if parent.indexSetting then parent:indexSetting(label, yOffset, SETTING_DESCRIPTIONS[label]) end
    local ROW_HEIGHT = 36
    local TRACK_WIDTH = 420
    local TRACK_HEIGHT = 6
    local THUMB_SIZE = 14

    local sliderLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    sliderLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, yOffset)
    sliderLabel:SetText(label)
    sliderLabel:SetTextColor(0.96, 0.90, 0.78)

    local valueText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("LEFT", sliderLabel, "RIGHT", 10, 0)
    local description, nextY = CreateSettingDescription(parent, SETTING_DESCRIPTIONS[label],
        20, yOffset - ROW_HEIGHT, parent:GetWidth() - 40)

    local function UpdateValueText(val)
        if formatFunc then
            valueText:SetText(Colors.iST .. formatFunc(val))
        else
            valueText:SetText(Colors.iST .. tostring(val))
        end
    end

    local track = CreateFrame("Frame", nil, parent, BACKDROP_TEMPLATE)
    track.disabledHoverRow = { 20, yOffset, nextY + 4 }
    track:SetSize(TRACK_WIDTH, TRACK_HEIGHT)
    track:SetPoint("TOPLEFT", parent, "TOPLEFT", 25, yOffset - 18)
    track:EnableMouse(true)
    track:SetBackdrop({
        bgFile = "Interface\\BUTTONS\\WHITE8X8",
        edgeFile = "Interface\\BUTTONS\\WHITE8X8",
        edgeSize = 1,
    })
    track:SetBackdropColor(0.025, 0.022, 0.018, 1)
    track:SetBackdropBorderColor(0.52, 0.33, 0.09, 0.95)

    local trackBg = track:CreateTexture(nil, "BACKGROUND")
    trackBg:SetAllPoints()
    trackBg:SetColorTexture(0.055, 0.045, 0.032, 0.96)

    local trackEdgeTop = track:CreateTexture(nil, "BACKGROUND", nil, 1)
    trackEdgeTop:SetHeight(1)
    trackEdgeTop:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
    trackEdgeTop:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, 0)
    trackEdgeTop:SetColorTexture(0.75, 0.45, 0.10, 0.22)

    local trackEdgeBottom = track:CreateTexture(nil, "BACKGROUND", nil, 1)
    trackEdgeBottom:SetHeight(1)
    trackEdgeBottom:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 0, 0)
    trackEdgeBottom:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 0, 0)
    trackEdgeBottom:SetColorTexture(0, 0, 0, 0.80)

    local fill = track:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
    fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 0, 0)
    fill:SetWidth(1)
    fill:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.78)

    local thumb = CreateFrame("Frame", nil, track)
    thumb:SetSize(THUMB_SIZE, THUMB_SIZE)
    thumb:EnableMouse(true)

    local thumbOuter = thumb:CreateTexture(nil, "OVERLAY", nil, 1)
    thumbOuter:SetSize(THUMB_SIZE, THUMB_SIZE)
    thumbOuter:SetPoint("CENTER")
    thumbOuter:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    thumbOuter:SetVertexColor(0.18, 0.11, 0.035, 1)

    local thumbInner = thumb:CreateTexture(nil, "OVERLAY", nil, 2)
    thumbInner:SetSize(THUMB_SIZE - 3, THUMB_SIZE - 3)
    thumbInner:SetPoint("CENTER")
    thumbInner:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
    thumbInner:SetVertexColor(1, 0.59, 0.09, 1)

    thumb:SetScript("OnEnter", function()
        thumbInner:SetVertexColor(1, 0.75, 0.3, 1)
    end)
    thumb:SetScript("OnLeave", function()
        thumbInner:SetVertexColor(1, 0.59, 0.09, 1)
    end)

    local function SetVisualValue(val)
        val = math.max(minVal, math.min(maxVal, val))
        local fraction = (val - minVal) / (maxVal - minVal)
        local xPos = fraction * (TRACK_WIDTH - THUMB_SIZE)
        thumb:ClearAllPoints()
        thumb:SetPoint("LEFT", track, "LEFT", xPos, 0)
        fill:SetWidth(math.max(1, fraction * TRACK_WIDTH))
        UpdateValueText(val)
    end

    local function SnapValue(val)
        return math.floor((val - minVal) / step + 0.5) * step + minVal
    end

    local function ValueFromMouse()
        -- Convert screen pixels to UI coordinates before finding the slider value.
        local cx = select(1, GetCursorPosition()) / UIParent:GetEffectiveScale()
        local left = track:GetLeft()
        local fraction = (cx - left) / TRACK_WIDTH
        fraction = math.max(0, math.min(1, fraction))
        local raw = minVal + fraction * (maxVal - minVal)
        return SnapValue(raw)
    end

    -- Dragging either the knob or the track updates the setting as it moves.
    local isDragging = false
    local controlEnabled = true
    function track:SetControlEnabled(enabled)
        enabled = enabled == true
        if controlEnabled == enabled then return end
        controlEnabled = enabled
        if not controlEnabled then isDragging = false end
        self:EnableMouse(controlEnabled)
        thumb:EnableMouse(controlEnabled)
        self:SetAlpha(controlEnabled and 1 or 0.35)
        sliderLabel:SetAlpha(controlEnabled and 1 or 0.45)
        valueText:SetAlpha(controlEnabled and 1 or 0.45)
        if description then description:SetAlpha(controlEnabled and 1 or 0.45) end
    end
    thumb:SetScript("OnMouseDown", function() if controlEnabled then isDragging = true end end)
    thumb:SetScript("OnMouseUp", function() isDragging = false end)
    track:SetScript("OnMouseDown", function()
        if not controlEnabled then return end
        local val = ValueFromMouse()
        setFunc(val)
        if iST.InvalidateBarState then iST:InvalidateBarState() end
        SetVisualValue(val)
        isDragging = true
    end)
    track:SetScript("OnMouseUp", function() isDragging = false end)
    track:SetScript("OnUpdate", function()
        if not controlEnabled or not isDragging then return end
        local val = ValueFromMouse()
        setFunc(val)
        if iST.InvalidateBarState then iST:InvalidateBarState() end
        SetVisualValue(val)
    end)
    SetVisualValue(getFunc())
    TrackSetupRefresh(function()
        isDragging = false
        SetVisualValue(getFunc())
    end)
    return track, nextY
end

local function StyleSettingsButton(btn)
    if not btn:GetFontString() then
        local text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        text:SetPoint("CENTER")
        btn:SetFontString(text)
    end
    btn:SetBackdrop(PANEL_BACKDROP)
    btn:SetBackdropColor(unpack(PANEL_COLORS.control))
    btn:SetBackdropBorderColor(unpack(PANEL_COLORS.controlBorder))
    btn:SetNormalFontObject(GameFontNormal)
    btn:SetHighlightFontObject(GameFontHighlight)
    local function RefreshButton(self)
        local enabled = self:IsEnabled()
        if enabled and self.settingsPressed then self:SetBackdropColor(0.11, 0.08, 0.04, 1)
        elseif enabled and self.settingsHovered then self:SetBackdropColor(unpack(PANEL_COLORS.selected))
        else self:SetBackdropColor(unpack(PANEL_COLORS.control)) end
        if enabled and self.settingsHovered then self:SetBackdropBorderColor(unpack(PANEL_COLORS.edge))
        else self:SetBackdropBorderColor(unpack(PANEL_COLORS.controlBorder)) end
        self:SetAlpha(enabled and 1 or 0.45)
    end
    btn:SetScript("OnEnter", function(self)
        self.settingsHovered = true
        RefreshButton(self)
    end)
    btn:SetScript("OnLeave", function(self)
        self.settingsHovered, self.settingsPressed = false, false
        RefreshButton(self)
    end)
    btn:SetScript("OnMouseDown", function(self) self.settingsPressed = true; RefreshButton(self) end)
    btn:SetScript("OnMouseUp", function(self) self.settingsPressed = false; RefreshButton(self) end)
    btn:SetScript("OnDisable", function(self) self.settingsPressed = false; RefreshButton(self) end)
    btn:SetScript("OnEnable", RefreshButton)
    btn:GetFontString():SetTextColor(unpack(PANEL_COLORS.text))
end

local function CreateSettingsButton(parent, text, width, yOffset, onClick)
    if parent.indexSetting then parent:indexSetting(text, yOffset) end
    local btn = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    btn:SetSize(width, 26)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, yOffset)
    StyleSettingsButton(btn)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn, yOffset - 34
end

local function CreateSettingsButtonAt(parent, text, width, xOffset, yOffset, onClick, smallText)
    if parent.indexSetting then parent:indexSetting(text, yOffset) end
    local button = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    button:SetSize(width, 26)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", xOffset, yOffset)
    StyleSettingsButton(button)
    if smallText then
        button:SetNormalFontObject(GameFontNormalSmall)
        button:SetHighlightFontObject(GameFontHighlightSmall)
    end
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateMacroResetChoices(parent, x, y, timeWidth, combatWidth, gap)
    local choices, buttons = {}, {}
    local function Refresh()
        local resetOnCombat = iSTSettings.twistMacroResetOnCombat ~= false
        for _, choice in ipairs(choices) do
            choice.highlight:SetShown(choice.resetOnCombat == resetOnCombat)
        end
    end
    local function AddChoice(label, width, offset, resetOnCombat)
        local button = CreateSettingsButtonAt(parent, label, width, offset, y, function()
            if CombatLocked() or (iSTSettings.twistMacroResetOnCombat ~= false) == resetOnCombat then return end
            iSTSettings.twistMacroResetOnCombat = resetOnCombat
            iST:RequestTwistMacroRefresh()
            Refresh()
        end, true)
        local highlight = button:CreateTexture(nil, "ARTWORK")
        highlight:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
        highlight:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
        highlight:SetColorTexture(0.75, 0.43, 0.08, 0.27)
        choices[#choices + 1] = { highlight = highlight, resetOnCombat = resetOnCombat }
        buttons[#buttons + 1] = button
    end
    AddChoice(L["TwistMacroResetTime"], timeWidth, x, false)
    AddChoice(L["TwistMacroResetCombat"], combatWidth, x + timeWidth + gap, true)
    Refresh()
    TrackSetupRefresh(Refresh)
    return Refresh, buttons
end

local function OpenMacroWindow()
    -- Opening and changing macros is blocked during combat.
    if InCombatLockdown and InCombatLockdown() then
        print(L["MacroWindowCombatBlocked"])
        return
    end

    if GetMacroIndexByName and GetMacroIndexByName("SealTwist") == 0 then
        iST:CreateTwistMacro()
    end

    if MacroFrame_LoadUI then
        pcall(MacroFrame_LoadUI)
    elseif C_AddOns and C_AddOns.LoadAddOn then
        pcall(C_AddOns.LoadAddOn, "Blizzard_MacroUI")
    end

    if iST.SettingsFrame then iST.SettingsFrame:Hide() end
    if ShowMacroFrame then
        ShowMacroFrame()
    elseif MacroFrame and ShowUIPanel then
        ShowUIPanel(MacroFrame)
    elseif ToggleMacroFrame then
        ToggleMacroFrame()
    end

    local function SelectSealTwistMacro()
        if not GetMacroIndexByName then return end
        local macroIndex = GetMacroIndexByName("SealTwist")
        if not macroIndex or macroIndex == 0 or not MacroFrame then return end

        -- The current macro window numbers selections within each tab.
        -- Convert the saved slot to its account or character tab first.
        if type(MacroFrame.ChangeTab) == "function" and type(MacroFrame.SelectMacro) == "function" then
            local macroConstants = Constants and Constants.MacroConsts
            local accountLimit = MAX_ACCOUNT_MACROS
                or (macroConstants and macroConstants.MAX_ACCOUNT_MACROS) or 120
            local tabID = macroIndex > accountLimit and 2 or 1
            local selectionIndex = tabID == 2 and (macroIndex - accountLimit) or macroIndex
            pcall(function()
                MacroFrame:ChangeTab(tabID)
                MacroFrame:SelectMacro(selectionIndex, true)
            end)
        elseif MacroFrame_SelectMacro then
            -- This selector uses the full macro slot number instead.
            pcall(MacroFrame_SelectMacro, macroIndex)
        end
    end

    -- Wait for the macro window to finish opening before selecting our macro.
    -- Otherwise its own refresh selects the first account macro again.
    if C_Timer and C_Timer.After then
        C_Timer.After(0, SelectSealTwistMacro)
    else
        SelectSealTwistMacro()
    end
end

local function CreateStyledDropdown(parent, width, getOptions, getValue, setValue, getOptionText, blockedOption, maxRows, previewSound)
    local dropdown = CreateFrame("Button", nil, parent, BACKDROP_TEMPLATE)
    dropdown:SetSize(width, 28)
    StyleSettingsButton(dropdown)
    function dropdown:SetControlEnabled(enabled)
        enabled = enabled == true
        if self:IsEnabled() == enabled then return end
        if enabled then self:Enable() else self:Disable() end
        if not enabled and self.menu then self.menu:Hide() end
    end

    dropdown.text = dropdown:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    dropdown.text:SetPoint("LEFT", dropdown, "LEFT", 11, 0)
    dropdown.text:SetPoint("RIGHT", dropdown, "RIGHT", -30, 0)
    dropdown.text:SetJustifyH("LEFT")
    dropdown.text:SetWordWrap(false)
    dropdown.arrow = dropdown:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dropdown.arrow:SetPoint("RIGHT", dropdown, "RIGHT", -10, 0)
    dropdown.arrow:SetText("v")
    dropdown.arrow:SetTextColor(1, 0.72, 0.12)

    -- Keep the menu outside the scrolling page so its rows are not clipped.
    dropdown.menu = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
    dropdown.menu:SetWidth(width)
    dropdown.menu:SetFrameStrata("FULLSCREEN_DIALOG")
    dropdown.menu:SetClampedToScreen(true)
    dropdown.menu:SetToplevel(true)
    dropdown.menu:EnableMouse(true)
    StyleSettingsSurface(dropdown.menu)
    local dismiss = CreateFrame("Button", nil, UIParent)
    dismiss:SetAllPoints(UIParent)
    dismiss:SetFrameStrata("FULLSCREEN_DIALOG")
    dropdown.menu:SetFrameLevel(dismiss:GetFrameLevel() + 1)
    dismiss:SetScript("OnClick", function() dropdown.menu:Hide() end)
    dismiss:Hide()
    dropdown.menu.dismiss = dismiss
    dropdown.menu:SetScript("OnShow", function() dismiss:Show() end)
    dropdown.menu:SetScript("OnHide", function()
        dismiss:Hide()
        if dropdown.menu.scrollTrack then dropdown.menu.scrollTrack:SetScript("OnUpdate", nil) end
        if openDropdown == dropdown then openDropdown = nil end
    end)
    dropdown.menu.buttons = {}
    if maxRows then
        local function ScrollMenu(menu, delta)
            local options = menu.options or {}
            local maximum = math.max(0, #options - maxRows)
            menu.scrollOffset = math.max(0, math.min(maximum, (menu.scrollOffset or 0) - delta))
            dropdown:RefreshMenu()
        end
        dropdown.menu.scrollMenu = ScrollMenu
        dropdown.menu:EnableMouseWheel(true)
        dropdown.menu:SetScript("OnMouseWheel", ScrollMenu)
        if maxRows then
            local track = CreateFrame("Button", nil, dropdown.menu, BACKDROP_TEMPLATE)
            track:SetWidth(8)
            track:SetPoint("TOPRIGHT", dropdown.menu, "TOPRIGHT", -4, -5)
            track:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })
            track:SetBackdropColor(0.12, 0.10, 0.07, 1)
            track:EnableMouseWheel(true)
            track:SetScript("OnMouseWheel", function(_, delta)
                ScrollMenu(dropdown.menu, delta)
            end)
            local thumb = track:CreateTexture(nil, "ARTWORK")
            thumb:SetWidth(8)
            thumb:SetColorTexture(0.78, 0.50, 0.16, 1)
            track.thumb = thumb
            local function SeekMenu(self)
                if not GetCursorPosition then return end
                local _, cursorY = GetCursorPosition()
                local scale = self:GetEffectiveScale()
                local top = self:GetTop()
                if not top or not scale or scale == 0 then return end
                local fraction = math.max(0, math.min(1, (top - cursorY / scale) / self:GetHeight()))
                local maximum = math.max(0, #(dropdown.menu.options or {}) - maxRows)
                dropdown.menu.scrollOffset = math.floor(maximum * fraction + 0.5)
                dropdown:RefreshMenu()
            end
            track:SetScript("OnMouseDown", SeekMenu)
            track:RegisterForDrag("LeftButton")
            track:SetScript("OnDragStart", function(self)
                SeekMenu(self)
                self:SetScript("OnUpdate", SeekMenu)
            end)
            track:SetScript("OnDragStop", function(self)
                self:SetScript("OnUpdate", nil)
            end)
            dropdown.menu.scrollTrack = track
        end
    end
    dropdown.menu:Hide()

    local function OptionValue(option)
        return type(option) == "table" and option.value or option
    end

    local function OptionText(option)
        if getOptionText then return getOptionText(option) end
        if type(option) == "table" then return option.text or tostring(option.value) end
        return tostring(option)
    end

    local function DisabledOptionText(option)
        -- Text color codes override SetTextColor; remove them for greyed-out rows.
        return OptionText(option):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    end

    function dropdown:Refresh()
        local current = getValue()
        local display = L["None"] or "None"
        for _, option in ipairs(getOptions() or {}) do
            if OptionValue(option) == current then
                display = OptionText(option)
                break
            end
        end
        self.text:SetText(display)
    end

    function dropdown:RefreshMenu()
        local options = self.menu.options or getOptions() or {}
        local current = getValue()
        local visibleRows = maxRows and math.min(#options, maxRows) or #options
        self.menu.scrollOffset = math.max(0, math.min(self.menu.scrollOffset or 0, #options - visibleRows))
        for index = 1, visibleRows do
            local option = options[index + self.menu.scrollOffset]
            local selectedOption = option
            local value = OptionValue(option)
            local reason = blockedOption and blockedOption(option)
            local button = self.menu.buttons[index]
            -- Reuse the menu rows when the options or current choice change.
            if not button then
                button = CreateFrame("Button", nil, self.menu, BACKDROP_TEMPLATE)
                button:SetHeight(25)
                button:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })
                button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                button.text:SetPoint("LEFT", button, "LEFT", previewSound and 34 or 10, 0)
                button.text:SetPoint("RIGHT", button, "RIGHT", -10, 0)
                button.text:SetJustifyH("LEFT")
                button.text:SetWordWrap(false)
                if previewSound then
                    local speaker = CreateFrame("Button", nil, button)
                    speaker:SetSize(25, 23)
                    speaker:SetPoint("LEFT", button, "LEFT", 6, 0)
                    speaker:SetNormalTexture("Interface\\Common\\VoiceChat-Speaker")
                    speaker:SetHighlightTexture("Interface\\Common\\VoiceChat-Speaker", "ADD")
                    speaker:EnableMouseWheel(true)
                    speaker:SetScript("OnMouseWheel", function(_, delta)
                        self.menu.scrollMenu(self.menu, delta)
                    end)
                    button.speaker = speaker
                end
                button.check = button:CreateTexture(nil, "ARTWORK")
                button.check:SetWidth(3)
                button.check:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -3)
                button.check:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 2, 3)
                button.check:SetColorTexture(1, 0.67, 0.16, 1)
                button:SetScript("OnEnter", function(menuButton)
                    if menuButton.disabledReason then
                        ShowDisabledTooltip(menuButton)
                    else
                        menuButton:SetBackdropColor(ORANGE[1], ORANGE[2], ORANGE[3], 0.16)
                    end
                end)
                button:SetScript("OnLeave", function(menuButton)
                    HideOwnedTooltip(menuButton)
                    menuButton:SetBackdropColor(0, 0, 0, menuButton.selected and 0.30 or 0)
                end)
                button:SetScript("OnHide", HideOwnedTooltip)
                if maxRows then
                    button:EnableMouseWheel(true)
                    button:SetScript("OnMouseWheel", function(_, delta)
                        self.menu.scrollMenu(self.menu, delta)
                    end)
                end
                self.menu.buttons[index] = button
            end
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", self.menu, "TOPLEFT", 5, -5 - ((index - 1) * 25))
            button:SetPoint("TOPRIGHT", self.menu, "TOPRIGHT",
                self.menu.scrollTrack and #options > visibleRows and -16 or -5, -5 - ((index - 1) * 25))
            button.selected = value == current
            SetDisabledReason(button, reason)
            button.text:SetText(reason and DisabledOptionText(selectedOption) or OptionText(selectedOption))
            if reason then
                button.text:SetTextColor(0.40, 0.36, 0.30)
            elseif button.selected then
                button.text:SetTextColor(1, 0.76, 0.30)
            else
                button.text:SetTextColor(0.92, 0.92, 0.92)
            end
            button.check:SetShown(button.selected)
            button:SetBackdropColor(0, 0, 0, button.selected and 0.30 or 0)
            button:SetScript("OnClick", function()
                if reason then return end
                setValue(value)
                self:Refresh()
                self.menu:Hide()
                if openDropdown == self then openDropdown = nil end
                if iST.SettingsFrame and iST.SettingsFrame.RefreshAvailability then
                    iST.SettingsFrame.RefreshAvailability()
                end
            end)
            if button.speaker then
                button.speaker:SetScript("OnClick", function() previewSound(value) end)
            end
            button:Show()
        end
        for index = visibleRows + 1, #self.menu.buttons do self.menu.buttons[index]:Hide() end
        self.menu:SetHeight(math.max(12, (visibleRows * 25) + 10))
        if self.menu.scrollTrack then
            local track = self.menu.scrollTrack
            local maximum = #options - visibleRows
            track:SetShown(maximum > 0)
            if maximum > 0 then
                track:SetHeight(visibleRows * 25)
                local thumbHeight = math.max(24, math.floor(track:GetHeight() * visibleRows / #options))
                track.thumb:SetHeight(thumbHeight)
                track.thumb:ClearAllPoints()
                track.thumb:SetPoint("TOP", track, "TOP", 0,
                    -math.floor((track:GetHeight() - thumbHeight) * self.menu.scrollOffset / maximum))
            end
        end
    end

    dropdown:SetScript("OnClick", function(self)
        if not self:IsEnabled() then return end
        if self.menu:IsShown() then
            self.menu:Hide()
            openDropdown = nil
            return
        end
        if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        openDropdown = self
        self.menu.options = getOptions() or {}
        self:RefreshMenu()
        self:Refresh()
        self.menu:ClearAllPoints()
        -- Open upward if there is not enough room below the dropdown.
        local bottom = self:GetBottom() or 0
        if bottom > (self.menu:GetHeight() or 0) + 12 then
            self.menu:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2)
        else
            self.menu:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", 0, 2)
        end
        self.menu:Show()
    end)
    dropdown:HookScript("OnHide", function(self)
        self.menu:Hide()
        if openDropdown == self then openDropdown = nil end
    end)
    dropdown:Refresh()
    TrackSetupRefresh(function() dropdown:Refresh() end)
    return dropdown
end

local function CreateSettingsDropdown(parent, label, yOffset, width, getOptions, getValue, setValue, maxRows, previewSound, descText, indent, rightInset)
    if parent.indexSetting then parent:indexSetting(label, yOffset, descText or SETTING_DESCRIPTIONS[label]) end
    local left = 20 + (indent or 0)
    local labelText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    labelText:SetPoint("TOPLEFT", parent, "TOPLEFT", left, yOffset)
    labelText:SetText(label)
    labelText:SetTextColor(0.96, 0.90, 0.78)

    local dropdown = CreateStyledDropdown(parent, width, getOptions, getValue, setValue, nil, nil, maxRows, previewSound)
    dropdown:SetPoint("TOPLEFT", parent, "TOPLEFT", left, yOffset - 18)
    local description, nextY = CreateSettingDescription(parent, descText or SETTING_DESCRIPTIONS[label],
        left, yOffset - 58, parent:GetWidth() - left - (rightInset or 20))
    dropdown.disabledHoverRow = { left, yOffset, nextY + 4, rightInset }
    function dropdown:SetControlEnabled(enabled)
        enabled = enabled == true
        if self:IsEnabled() == enabled then return end
        if enabled then self:Enable() else self:Disable() end
        if not enabled then self.menu:Hide() end
        labelText:SetAlpha(enabled and 1 or 0.4)
        if description then description:SetAlpha(enabled and 1 or 0.4) end
    end
    return dropdown, nextY, function() dropdown:Refresh() end
end

local function CreateInfoText(parent, text, yOffset, fontObj)
    local fs = parent:CreateFontString(nil, "OVERLAY", fontObj or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 25, yOffset)
    fs:SetWidth(parent:GetWidth() - 50)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    if fontObj == "GameFontDisableSmall" then
        SetDescriptionText(fs, text)
    else
        fs:SetText(text)
    end
    local height = fs:GetStringHeight()
    if height < 14 then height = 14 end
    return fs, yOffset - height - 4
end

local function CreateColorEditor(parent, label, yOffset, getFunc, onChange, captureOriginal)
    if parent.indexSetting then parent:indexSetting(label, yOffset) end
    local rowInset, swatchInset, swatchSize, labelGap = 20, 8, 22, 8
    local labelInset = rowInset + swatchInset + swatchSize + labelGap
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(parent:GetWidth() - 2 * rowInset, 28)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", rowInset, yOffset)
    local description, nextY = CreateSettingDescription(parent,
        SETTING_DESCRIPTIONS[label] or string.format(L["CustomColorDesc"], label),
        labelInset, yOffset - 36, parent:GetWidth() - labelInset - rowInset)
    button.disabledHoverRow = { rowInset, yOffset, nextY + 4 }

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.70, 0.27, 0.08)

    local divider = button:CreateTexture(nil, "BORDER")
    divider:SetHeight(1)
    divider:SetPoint("BOTTOMLEFT", button)
    divider:SetPoint("BOTTOMRIGHT", button)
    divider:SetColorTexture(0.28, 0.24, 0.17, 0.50)

    local circle = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
    local swatchBackground = button:CreateTexture(nil, "BACKGROUND")
    swatchBackground:SetSize(swatchSize, swatchSize)
    swatchBackground:SetPoint("LEFT", button, "LEFT", swatchInset, 0)
    swatchBackground:SetTexture(circle)
    swatchBackground:SetVertexColor(0.32, 0.29, 0.24, 1)
    local swatch = button:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(swatchSize - 2, swatchSize - 2)
    swatch:SetPoint("CENTER", swatchBackground)
    swatch:SetTexture(circle)

    local labelText = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    labelText:SetPoint("LEFT", swatchBackground, "RIGHT", labelGap, 0)
    labelText:SetText(label)
    labelText:SetTextColor(0.96, 0.90, 0.78)

    local function RefreshSwatch()
        local color = getFunc()
        swatch:SetVertexColor(color.r, color.g, color.b, color.a or 1)
    end

    local function ApplyColor(r, g, b, a)
        local color = getFunc()
        color.r = r
        color.g = g
        color.b = b
        color.a = a or color.a or 1
        RefreshSwatch()
        if onChange then onChange(color) end
        if iST.InvalidateBarState then iST:InvalidateBarState() end
    end

    button:SetScript("OnClick", function()
        if not ColorPickerFrame then return end
        local specGroup = iSTSettings.activeSpecGroup

        -- Some editors need to restore more than one color when Cancel is used.
        local restoreOriginal = captureOriginal and captureOriginal()
        local color = getFunc()
        local original = {
            r = color.r,
            g = color.g,
            b = color.b,
            a = color.a or 1,
        }
        local usesModernPicker = ColorPickerFrame.SetupColorPickerAndShow ~= nil

        local function PickerChanged()
            if specGroup ~= iSTSettings.activeSpecGroup then return end
            local r, g, b = ColorPickerFrame:GetColorRGB()
            local a = original.a
            if usesModernPicker and ColorPickerFrame.GetColorAlpha then
                a = ColorPickerFrame:GetColorAlpha()
            elseif OpacitySliderFrame then
                a = 1 - OpacitySliderFrame:GetValue()
            end
            ApplyColor(r, g, b, a)
        end

        local function PickerCancelled()
            if specGroup ~= iSTSettings.activeSpecGroup then return end
            if restoreOriginal then
                restoreOriginal()
                RefreshSwatch()
                if onChange then onChange() end
                if iST.InvalidateBarState then iST:InvalidateBarState() end
            else
                ApplyColor(original.r, original.g, original.b, original.a)
            end
        end

        if usesModernPicker then
            ColorPickerFrame:SetupColorPickerAndShow({
                r = original.r,
                g = original.g,
                b = original.b,
                opacity = original.a,
                hasOpacity = true,
                swatchFunc = PickerChanged,
                opacityFunc = PickerChanged,
                cancelFunc = PickerCancelled,
            })
        else
            ColorPickerFrame:Hide()
            ColorPickerFrame.func = PickerChanged
            ColorPickerFrame.opacityFunc = PickerChanged
            ColorPickerFrame.cancelFunc = PickerCancelled
            ColorPickerFrame.hasOpacity = true
            ColorPickerFrame.opacity = 1 - original.a
            ColorPickerFrame.previousValues = { original.r, original.g, original.b, original.a }
            ColorPickerFrame:SetColorRGB(original.r, original.g, original.b)
            ColorPickerFrame:Show()
        end
    end)

    function button:SetControlEnabled(enabled)
        enabled = enabled == true
        if self:IsEnabled() == enabled then return end
        if enabled then self:Enable() else self:Disable() end
        self:SetAlpha(enabled and 1 or 0.4)
        if description then description:SetAlpha(enabled and 1 or 0.4) end
    end

    RefreshSwatch()
    TrackSetupRefresh(RefreshSwatch)
    return nextY, RefreshSwatch, button
end

local function CloseOtherAddonMenus()
    local iWR = _G.iWR
    local windows = {
        _G.iRCSettingsFrame, _G.iRCMainFrame, _G.iRCConnectionFrame,
        _G.iNIFSettingsFrame, _G.iNIFRollTracker,
        iWR and iWR.SettingsFrame, _G.iWRDatabaseFrame,
    }
    for _, window in pairs(windows) do
        if window:IsShown() then window:Hide() end
    end
    if iWR and iWR.HideNoteEditorForAddonMenu then
        iWR:HideNoteEditorForAddonMenu()
    end
end

-- Build the window once; opening it later reuses the same controls.
function iST:CreateOptionsPanel()
    if self.SettingsFrame then return end
    setupRefreshers = {}

    local sidebarWidth = 160
    local contentWidth = 592

    local settingsFrame = CreateFrame("Frame", "iSTSettingsFrame", UIParent, BACKDROP_TEMPLATE)
    -- Let WoW close the settings panel through its normal Escape-key handling.
    table.insert(UISpecialFrames, settingsFrame:GetName())
    settingsFrame:SetSize(820, 580)
    settingsFrame:SetPoint("CENTER", UIParent, "CENTER")
    settingsFrame:SetMovable(true)
    settingsFrame:SetClampedToScreen(true)
    settingsFrame:EnableMouse(true)
    settingsFrame:SetFrameStrata("HIGH")

    StyleSettingsSurface(settingsFrame)

    local dependentControls = {}
    local function DependsOn(control, blockedReason)
        dependentControls[#dependentControls + 1] = { control = control, blockedReason = blockedReason }
    end
    local function RefreshAvailability()
        local inCombat = CombatLocked()
        for _, dependency in ipairs(dependentControls) do
            local control = dependency.control
            local reason = dependency.blockedReason(inCombat)
            local enabled = not reason
            if control.SetControlEnabled then
                control:SetControlEnabled(enabled)
            elseif control:IsEnabled() ~= enabled then
                if enabled then control:Enable() else control:Disable() end
            end
            if reason and not dependency.hover then dependency.hover = CreateDisabledHover(control) end
            if dependency.hover and dependency.hover.disabledReason ~= reason then
                SetDisabledReason(dependency.hover, reason)
                dependency.hover:SetShown(not enabled)
            end
        end
    end
    settingsFrame.RefreshAvailability = RefreshAvailability
    settingsFrame:HookScript("OnShow", RefreshAvailability)
    local availabilityElapsed = 0
    settingsFrame:HookScript("OnUpdate", function(_, elapsed)
        availabilityElapsed = availabilityElapsed + elapsed
        if availabilityElapsed < 0.15 then return end
        availabilityElapsed = 0
        RefreshAvailability()
    end)
    local function CombatReason(inCombat)
        if inCombat then return L["SettingsLeaveCombat"] end
    end
    local function RequireOption(key, label, outsideCombat)
        local reason = L["SettingsEnableOption"]:format(L[label])
        return function(inCombat)
            return outsideCombat and CombatReason(inCombat) or (not iSTSettings[key] and reason or nil)
        end
    end

    settingsFrame:RegisterForDrag("LeftButton", "RightButton")
    settingsFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    settingsFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    local titleBar, closeButton = CreateSettingsHeader(settingsFrame, 57, function() iST:SettingsClose() end)
    local logo = titleBar:CreateTexture(nil, "ARTWORK")
    logo:SetSize(30, 30)
    logo:SetPoint("LEFT", 17, 0)
    logo:SetTexture(iconPath)

    local titleText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleText:SetPoint("TOPLEFT", 57, -10)
    titleText:SetText("iSealTwist")
    local context = titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    context:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -5)
    context:SetWidth(280)
    context:SetJustifyH("LEFT")
    context:SetWordWrap(false)
    context:SetTextColor(unpack(PANEL_COLORS.muted))
    local function RefreshSettingsContext()
        local group = iSTSettings.activeSpecGroup
        local specialization = group and (" · " .. L["SpecShort"]:format(group)) or ""
        context:SetText(L["SettingsLabel"] .. " · v" .. iST.Version .. specialization)
    end
    RefreshSettingsContext()
    TrackSetupRefresh(RefreshSettingsContext)

    closeButton:ClearAllPoints()
    closeButton:SetPoint("RIGHT", titleBar, "RIGHT", -9, 0)

    -- Page navigation sits beside a shared content area.
    local sidebar = CreateFrame("Frame", nil, settingsFrame, BACKDROP_TEMPLATE)
    sidebar:SetWidth(sidebarWidth)
    sidebar:SetPoint("TOPLEFT", settingsFrame, "TOPLEFT", 10, -68)
    sidebar:SetPoint("BOTTOMLEFT", settingsFrame, "BOTTOMLEFT", 10, 14)
    StyleSettingsSurface(sidebar, false, "sidebar")
    settingsFrame.sidebar = sidebar

    local sidebarScroll = CreateFrame("ScrollFrame", nil, sidebar, "UIPanelScrollFrameTemplate")
    sidebarScroll:SetPoint("TOPLEFT", sidebar, "TOPLEFT", 3, -4)
    sidebarScroll:SetPoint("BOTTOMRIGHT", sidebar, "BOTTOMRIGHT", -17, 4)
    StyleSettingsScroll(sidebarScroll)
    local sidebarContent = CreateFrame("Frame", nil, sidebarScroll)
    sidebarContent:SetSize(sidebarWidth - 20, 1)
    sidebarScroll:SetScrollChild(sidebarContent)

    local function UpdateSidebarScroll(offset)
        local maximum = math.max(0, sidebarContent:GetHeight() - sidebarScroll:GetHeight())
        sidebarScroll:SetVerticalScroll(math.max(0, math.min(offset, maximum)))
        sidebarScroll:EnableMouseWheel(maximum > 0)
        if sidebarScroll.ScrollBar then sidebarScroll.ScrollBar:SetShown(maximum > 0) end
    end
    sidebarScroll:SetScript("OnMouseWheel", function(self, delta)
        UpdateSidebarScroll(self:GetVerticalScroll() - delta * 30)
    end)
    sidebarScroll:HookScript("OnSizeChanged", function(self)
        UpdateSidebarScroll(self:GetVerticalScroll())
    end)

    local contentArea = CreateFrame("Frame", nil, settingsFrame, BACKDROP_TEMPLATE)
    contentArea:SetPoint("TOPLEFT", sidebar, "TOPRIGHT", 10, 0)
    contentArea:SetPoint("BOTTOMRIGHT", settingsFrame, "BOTTOMRIGHT", -10, 14)
    StyleSettingsSurface(contentArea, false, "content")

    local pageHeader = CreateFrame("Frame", nil, contentArea)
    pageHeader:SetPoint("TOPLEFT", contentArea, "TOPLEFT", 1, -1)
    pageHeader:SetPoint("TOPRIGHT", contentArea, "TOPRIGHT", -1, -1)
    pageHeader:SetHeight(46)
    pageHeader.title = pageHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    pageHeader.title:SetPoint("TOPLEFT", pageHeader, "TOPLEFT", 15, -7)
    pageHeader.title:SetTextColor(unpack(PANEL_COLORS.text))
    pageHeader.subtitle = pageHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pageHeader.subtitle:SetPoint("TOPLEFT", pageHeader, "TOPLEFT", 15, -29)
    pageHeader.subtitle:SetPoint("TOPRIGHT", pageHeader, "TOPRIGHT", -15, -29)
    pageHeader.subtitle:SetJustifyH("LEFT")
    pageHeader.subtitle:SetWordWrap(true)
    AddPanelRule(pageHeader, 15, 1)
    settingsFrame.pageHeader = pageHeader
    local sidebarGroups = {
        { title = L["SidebarSetup"],
            { key = "general", title = L["TabGeneral"], summary = L["SettingsGeneralSummary"] },
            { key = "sealPair", title = L["TabSealPair"], summary = L["SettingsSealPairSummary"] },
        },
        { title = L["SidebarDisplay"],
            { key = "swingBar", title = L["TabSwingBar"], summary = L["SettingsSwingBarSummary"], preview = true },
            { key = "timers", title = L["TabTimers"], summary = L["SettingsTimersSummary"], preview = true },
            { key = "stacks", title = L["TabStacks"], summary = L["SettingsStacksSummary"], preview = true },
            { key = "abilities", title = L["TabAbilityDisplays"], summary = L["SettingsAbilityDisplaysSummary"] },
            { key = "swords", title = L["TabSwords"], summary = L["SettingsSwordsSummary"], preview = true },
            { key = "nameplate", title = L["TabNameplate"], summary = L["SettingsNameplateSummary"] },
            { key = "colors", title = L["TabSharedColors"], summary = L["SettingsSharedColorsSummary"], preview = true },
        },
        { title = L["SidebarAlerts"],
            { key = "messages", title = L["TabMessages"], summary = L["SettingsMessagesSummary"] },
            { key = "reminders", title = L["TabReminders"], summary = L["SettingsRemindersSummary"] },
            { key = "sounds", title = L["TabSounds"], summary = L["SettingsSoundsSummary"] },
        },
        { title = L["SidebarAddon"],
            { key = "profiles", title = L["TabProfiles"], summary = L["SettingsProfilesSummary"] },
            { key = "about", title = L["TabAbout"], summary = L["SettingsAboutSummary"] },
        },
        { title = L["SidebarOtherAddons"], collapsed = true,
            { key = "iWR", title = L["TabIWRPromo"] },
            { key = "iNIF", title = L["TabINIFPromo"] },
            { key = "iRC", title = L["TabIRCPromo"] },
        },
    }

    local pages, settingIndex = {}, {}
    for _, group in ipairs(sidebarGroups) do
        for _, page in ipairs(group) do
            page.sections = {}
            page.sidebarGroup = group
            pages[page.key] = page
        end
    end
    local function PlainText(value)
        return (value or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    end

    -- Each group of controls keeps its scroll position when switching pages.
    local function CreateTabContent(pageKey, sectionTitle)
        local page = pages[pageKey]
        if not page.container then
            page.container = CreateFrame("Frame", nil, contentArea)
            page.container:SetPoint("TOPLEFT", pageHeader, "BOTTOMLEFT", 4, -4)
            page.container:SetPoint("BOTTOMRIGHT", contentArea, "BOTTOMRIGHT", -5, 5)
            page.container:Hide()
        end
        if sectionTitle then sectionTitle = PlainText(sectionTitle) end
        local container = page.container

        local scrollFrame = CreateFrame("ScrollFrame", nil, container, "UIPanelScrollFrameTemplate")
        scrollFrame:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        scrollFrame:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -22, 0)

        StyleSettingsScroll(scrollFrame)

        local scrollChild = CreateFrame("Frame", nil, scrollFrame)
        scrollChild:SetWidth(contentWidth)
        scrollChild:SetHeight(1)
        scrollFrame:SetScrollChild(scrollChild)
        local section = { title = sectionTitle, content = scrollChild }
        page.sections[#page.sections + 1] = section
        scrollChild.settingsScroll = scrollFrame
        if page.summary then
            function scrollChild:indexSetting(label, yOffset, description)
                local heading = PlainText(self.settingsSection)
                local name = PlainText(label)
                local path = page.title .. (sectionTitle and " / " .. sectionTitle or "")
                if heading ~= "" and heading ~= name and heading ~= sectionTitle then path = path .. " / " .. heading end
                settingIndex[#settingIndex + 1] = { label = name, page = pageKey, section = section, y = -yOffset,
                    path = path,
                    keywords = PlainText(description):lower() }
            end
        end
        scrollFrame:HookScript("OnVerticalScroll", function()
            if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        end)

        scrollFrame:EnableMouseWheel(true)
        scrollFrame:SetScript("OnMouseWheel", function(_, delta)
            if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
            local current = scrollFrame:GetVerticalScroll()
            local maxScroll = scrollChild:GetHeight() - scrollFrame:GetHeight()
            if maxScroll < 0 then maxScroll = 0 end
            local newScroll = math.max(0, math.min(maxScroll, current - delta * 30))
            scrollFrame:SetVerticalScroll(newScroll)
        end)

        return scrollChild
    end

    local generalContent = CreateTabContent("general")
    local pairContent = CreateTabContent("sealPair")
    local swingVisibilityContent = CreateTabContent("swingBar", L["SectionBarVisibility"])
    local swingAppearanceContent = CreateTabContent("swingBar", L["SectionBarAppearance"])
    local swingTextContent = CreateTabContent("swingBar", L["SectionBarInformation"])
    local swingColorsContent = CreateTabContent("swingBar", L["SectionBarColors"])
    local timersContent = CreateTabContent("timers")
    local counterContent = CreateTabContent("stacks", L["SectionStackCounter"])
    local pipsContent = CreateTabContent("stacks", L["SettingsPipsTab"])
    local sideLinesContent = CreateTabContent("stacks", L["SectionEchoSideLines"])
    local barSwordContent = CreateTabContent("swords", L["SectionBarSword"])
    local echoSwordContent = CreateTabContent("swords", L["SectionVerticalSword"])
    local nameplateContent = CreateTabContent("nameplate")
    local colorsContent = CreateTabContent("colors")
    local messagesContent = CreateTabContent("messages")
    local profilesContent = CreateTabContent("profiles", L["SectionSavedProfiles"])
    local shareContent = CreateTabContent("profiles", L["SectionShareSetup"])
    local presetsContent = CreateTabContent("profiles", L["SectionStarterProfiles"])
    local aboutContent = CreateTabContent("about")
    local iWRContent = CreateTabContent("iWR")
    local iNIFContent = CreateTabContent("iNIF")
    local iRCContent = CreateTabContent("iRC")
    local reminderContents, soundContents = {}, {}
    local genericRemindersContent = CreateTabContent("reminders", L["TabGenericReminders"])
    local echoSoundsContent = CreateTabContent("sounds", L["EchoSounds"])
    local genericSoundsContent = CreateTabContent("sounds", L["TabGenericReminders"])
    for _, kind in ipairs(iST.BuffReminderKinds) do
        local title = iST:GetReminderTitle(kind)
        local generic = iST.GenericReminderKinds[kind]
        reminderContents[kind] = generic and genericRemindersContent or CreateTabContent("reminders", title)
        soundContents[kind] = generic and genericSoundsContent or CreateTabContent("sounds", title)
    end
    for _, kind in ipairs(iST.AbilityReminderKinds) do
        reminderContents[kind] = CreateTabContent("abilities", iST:GetReminderTitle(kind))
    end
    local genericReminderLabels = {
        WELL_FED = { "ReminderEnableWellFed", "ReminderWellFedDesc" },
        AWARENESS = { "ReminderEnableAwareness", "ReminderAwarenessDesc" },
        WELL_RESTED = { "ReminderEnableWellRested", "ReminderWellRestedDesc" },
    }

    local function LayoutPageContent(page, previewHeight)
        local topInset = (page.tabsHeight or 0) + previewHeight
        if page.topInset == topInset then return end
        page.topInset = topInset
        for _, section in ipairs(page.sections) do
            section.content.settingsScroll:SetPoint("TOPLEFT", page.container, "TOPLEFT", 0, -topInset)
        end
    end

    local sidebarButtons = {}
    local activePage = "general"
    local previewSeal = iSTSettings.twistFromSeal

    local function LayoutSidebar(revealSelection)
        local y = -6
        local selectedTop, selectedBottom
        local activeGroup = pages[activePage].sidebarGroup
        for index, group in ipairs(sidebarGroups) do
            if index > 1 then y = y - 3 end
            local header = group.header
            header:SetPoint("TOPLEFT", sidebarContent, "TOPLEFT", 3, y)
            UpdateSidebarHeader(header, group.collapsed, activeGroup == group)
            y = y - header:GetHeight()
            for _, page in ipairs(group) do
                local button = sidebarButtons[page.key]
                button:SetShown(not group.collapsed)
                if not group.collapsed then
                    button:SetPoint("TOPLEFT", sidebarContent, "TOPLEFT", 3, y)
                    if revealSelection and page.key == activePage then
                        selectedTop, selectedBottom = -y, -y + button:GetHeight()
                    end
                    y = y - button:GetHeight() - 1
                end
            end
        end
        sidebarContent:SetHeight(-y + 4)
        sidebarScroll:UpdateScrollChildRect()
        local offset = sidebarScroll:GetVerticalScroll()
        if selectedTop and selectedTop < offset then
            offset = selectedTop
        elseif selectedBottom and selectedBottom > offset + sidebarScroll:GetHeight() then
            offset = selectedBottom - sidebarScroll:GetHeight()
        end
        UpdateSidebarScroll(offset)
    end

    local function ShowTab(key, section)
        local page = pages[key]
        if key ~= activePage then page.sidebarGroup.collapsed = false end
        activePage = key
        LayoutSidebar(true)
        page.activeSection = section or page.activeSection or page.sections[1]
        RefreshAvailability()
        if settingsFrame.CustomCuePopup then settingsFrame.CustomCuePopup:Hide() end
        if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        openDropdown = nil
        if settingsFrame.CloseSearch then settingsFrame.CloseSearch() end
        pageHeader.title:SetText(sidebarButtons[key].text:GetText())
        SetDescriptionText(pageHeader.subtitle, page.summary or L["SettingsCompanionSummary"])
        pageHeader:SetHeight(math.max(46, 34 + pageHeader.subtitle:GetStringHeight()))
        for _, item in ipairs(page.sections) do
            local selected = item == page.activeSection
            item.content.settingsScroll:SetShown(selected)
            if item.tab then UpdatePanelNavigation(item.tab, item.tab.label, selected) end
        end
        for pageKey, item in pairs(pages) do
            item.container:SetShown(pageKey == key)
        end
        if settingsFrame.UpdatePreviewLayout then settingsFrame.UpdatePreviewLayout() end
        for pageKey, btn in pairs(sidebarButtons) do
            UpdatePanelNavigation(btn, btn.text, pageKey == key)
        end
    end

    for _, page in pairs(pages) do
        if #page.sections > 1 then
            local x, y = 10, 0
            for _, section in ipairs(page.sections) do
                local button = CreateFrame("Button", nil, page.container)
                button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                button.label:SetPoint("CENTER")
                button.label:SetText(section.title)
                local width = math.min(contentWidth - 20, math.max(60, math.ceil(button.label:GetStringWidth()) + 24))
                if x + width > contentWidth - 10 then x, y = 10, y - 30 end
                button.label:SetWidth(width - 12)
                button.label:SetWordWrap(false)
                button:SetSize(width, 26)
                button:SetPoint("TOPLEFT", page.container, "TOPLEFT", x, y)
                button:SetScript("OnClick", function() ShowTab(page.key, section) end)
                StylePanelNavigation(button, true)
                section.tab = button
                x = x + width + 4
            end
            local divider = page.container:CreateTexture(nil, "BORDER")
            divider:SetHeight(1)
            divider:SetPoint("TOPLEFT", page.container, "TOPLEFT", 10, y - 31)
            divider:SetPoint("TOPRIGHT", page.container, "TOPRIGHT", -10, y - 31)
            divider:SetColorTexture(unpack(PANEL_COLORS.rule))
            page.tabsHeight = 39 - y
        end
    end

    local helpButton = CreateFrame("Button", nil, settingsFrame, BACKDROP_TEMPLATE)
    helpButton:SetSize(58, 26)
    helpButton:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
    StyleSettingsButton(helpButton)
    helpButton:SetText(L["SettingsHelp"])
    helpButton:HookScript("OnEnter", function(owner)
        if not GameTooltip then return end
        if not CombatLocked() then iST:HasUnsealedWrath() end
        local learned = iST.State.UnsealedWrathKnown

        GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetText(L["SettingsHelpTitle"], 1, 0.82, 0)
        if learned == true then
            GameTooltip:AddLine(L["SettingsHelpWrathReady"], 0.35, 1, 0.42, true)
        elseif learned == false then
            GameTooltip:AddLine(L["SettingsHelpWrathMissing"], 1, 0.45, 0.35, true)
            GameTooltip:AddLine(L["SettingsHelpLearnWrath"], 1, 1, 1, true)
        else
            GameTooltip:AddLine(L["SettingsHelpWrathUnknown"], 1, 0.8, 0.25, true)
            GameTooltip:AddLine(L["SettingsHelpWaitForTalents"], 1, 1, 1, true)
        end
        if not iSTSettings.enabled then
            GameTooltip:AddLine(L["SettingsHelpAddonDisabled"], 1, 0.8, 0.25, true)
        elseif not iST:ShouldShowBar() then
            GameTooltip:AddLine(L["SettingsHelpPaladinOnly"], 1, 0.8, 0.25, true)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["SettingsHelpHowToStack"], 1, 1, 1, true)
        GameTooltip:AddLine(L["SettingsHelpWhereToConfigure"]:format(L["TabSealPair"], L["TabStacks"]),
            0.82, 0.82, 0.82, true)
        GameTooltip:Show()
    end)
    helpButton:HookScript("OnLeave", HideOwnedTooltip)
    helpButton:HookScript("OnHide", HideOwnedTooltip)
    settingsFrame:HookScript("OnHide", function() HideOwnedTooltip(helpButton) end)

    local editButton = CreateFrame("Button", nil, settingsFrame, BACKDROP_TEMPLATE)
    editButton:SetSize(112, 26)
    editButton:SetPoint("RIGHT", helpButton, "LEFT", -8, 0)
    StyleSettingsButton(editButton)
    editButton:SetScript("OnClick", function()
        iST:ToggleLayoutEdit()
    end)
    DependsOn(editButton, function(inCombat)
        local reason = CombatReason(inCombat)
        if reason then return reason end
        if not iSTSettings.enabled then return L["SettingsEnableOption"]:format(L["EnableAddon"]) end
        if not iST:CanEditLayout() then return L["SettingsPaladinOnly"]:format(L["OnlyAsPaladin"]) end
    end)

    local editControls = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
    editControls:SetSize(394, 68)
    editControls:SetPoint("TOP", UIParent, "TOP", 0, -72)
    editControls:SetFrameStrata("DIALOG")
    StyleSettingsSurface(editControls)
    local editHelp = editControls:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    editHelp:SetPoint("TOP", editControls, "TOP", 0, -10)
    editHelp:SetText(L["EditLayoutHelp"])
    CreateSettingsButtonAt(editControls, L["SettingsLabel"], 122, 70, -31, function() iST:SettingsOpen() end)
    CreateSettingsButtonAt(editControls, L["EditLayoutDone"], 122, 202, -31, function()
        iST:SetBarLocked(true, true)
    end)
    function iST:UpdateLayoutControls()
        local unlocked = self:IsLayoutUnlocked()
        editControls:SetShown(unlocked)
        editButton:SetText(unlocked and L["EditLayoutDone"] or L["EditLayout"])
        if settingsFrame.barLockCheckbox then settingsFrame.barLockCheckbox:SetChecked(not unlocked) end
    end
    iST:UpdateLayoutControls()

    local search = CreateFrame("EditBox", nil, settingsFrame, BACKDROP_TEMPLATE)
    search:SetSize(222, 26)
    search:SetPoint("RIGHT", editButton, "LEFT", -8, 0)
    StyleSettingsSurface(search)
    search:SetBackdropBorderColor(unpack(PANEL_COLORS.controlBorder))
    search:SetFontObject(ChatFontNormal)
    search:SetTextInsets(31, 28, 0, 0)
    search:SetAutoFocus(false)
    search:SetMaxLetters(80)
    local searchHint = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    searchHint:SetPoint("LEFT", search, "LEFT", 31, 0)
    searchHint:SetText(L["SettingsSearch"])
    local searchIcon = search:CreateTexture(nil, "ARTWORK")
    searchIcon:SetSize(15, 15)
    searchIcon:SetPoint("LEFT", 9, 0)
    searchIcon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_03")
    searchIcon:SetDesaturated(true)
    searchIcon:SetVertexColor(0.78, 0.66, 0.43)
    local clearSearch = CreateFrame("Button", nil, search)
    clearSearch:SetSize(22, 20)
    clearSearch:SetPoint("RIGHT", -2, 0)
    local clearSearchText = clearSearch:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    clearSearchText:SetPoint("CENTER")
    clearSearchText:SetText("×")
    clearSearch:Hide()

    local results = CreateFrame("Frame", nil, settingsFrame, BACKDROP_TEMPLATE)
    results:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -4)
    results:SetPoint("TOPRIGHT", closeButton, "BOTTOMRIGHT", 0, -4)
    results:SetFrameStrata("DIALOG")
    results:EnableMouse(true)
    results:EnableMouseWheel(true)
    StyleSettingsSurface(results, false, "raised")
    results:SetBackdropBorderColor(unpack(PANEL_COLORS.edge))
    results:Hide()
    local matches, rows, first = {}, {}, 1
    local maxRows, resultRowHeight = 8, 38
    local highlight
    local function JumpToSetting(entry)
        pages[entry.page].sidebarGroup.collapsed = false
        ShowTab(entry.page, entry.section)
        if highlight then highlight:Hide() end
        local child = entry.section.content
        local scroll = child.settingsScroll
        local maxScroll = math.max(0, child:GetHeight() - scroll:GetHeight())
        scroll:SetVerticalScroll(math.max(0, math.min(entry.y - 8, maxScroll)))
        if not child.searchHighlight then
            local marker = child:CreateTexture(nil, "BACKGROUND")
            marker:SetHeight(25)
            marker:SetColorTexture(1, 0.59, 0.09, 0.13)
            child.searchHighlight = marker
        end
        highlight = child.searchHighlight
        highlight:ClearAllPoints()
        highlight:SetPoint("TOPLEFT", child, "TOPLEFT", 10, 3 - entry.y)
        highlight:SetPoint("TOPRIGHT", child, "TOPRIGHT", -10, 3 - entry.y)
        highlight:Show()
        local marker = highlight
        local generation = (marker.searchGeneration or 0) + 1
        marker.searchGeneration = generation
        C_Timer.After(2, function()
            if marker.searchGeneration == generation then marker:Hide() end
        end)
    end
    local function UpdateResults()
        local visibleRows = math.min(maxRows, #matches)
        for index, row in ipairs(rows) do
            local entry = matches[first + index - 1]
            row.entry = entry
            row:SetShown(entry ~= nil)
            if entry then
                row.label:SetText(entry.label)
                row.path:SetText(entry.path)
                row.divider:SetShown(index < visibleRows)
            end
        end
        results.empty:SetShown(#matches == 0)
        local overflow = #matches > maxRows
        results.more:SetShown(overflow)
        results.footerRule:SetShown(overflow)
        results:SetHeight(12 + resultRowHeight * math.max(1, visibleRows) + (overflow and 23 or 0))
    end
    for index = 1, maxRows do
        local row = CreateFrame("Button", nil, results)
        local top = -6 - resultRowHeight * (index - 1)
        row:SetPoint("TOPLEFT", results, "TOPLEFT", 6, top)
        row:SetPoint("TOPRIGHT", results, "TOPRIGHT", -6, top)
        row:SetHeight(resultRowHeight)
        row:SetScript("OnClick", function(button)
            if button.entry then JumpToSetting(button.entry) end
        end)
        local hover = row:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints(row)
        hover:SetColorTexture(1, 0.66, 0.24, 0.11)
        row.divider = row:CreateTexture(nil, "BORDER")
        row.divider:SetHeight(1)
        row.divider:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 10, 0)
        row.divider:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 0)
        row.divider:SetColorTexture(0.34, 0.27, 0.17, 0.50)

        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -5)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)
        row.label:SetTextColor(0.98, 0.93, 0.84)
        if index == 1 then
            local enter = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            enter:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -6)
            enter:SetText(L["SettingsSearchEnter"])
            enter:SetTextColor(0.79, 0.64, 0.42)
            row.label:SetPoint("TOPRIGHT", enter, "TOPLEFT", -10, 1)
        else
            row.label:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -5)
        end
        row.path = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.path:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 10, 5)
        row.path:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 5)
        row.path:SetJustifyH("LEFT")
        row.path:SetWordWrap(false)
        row.path:SetTextColor(0.69, 0.62, 0.52)
        rows[index] = row
    end
    results.empty = results:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    results.empty:SetPoint("LEFT", results, "LEFT", 16, 0)
    results.empty:SetText(L["SettingsSearchEmpty"])
    results.empty:SetTextColor(0.79, 0.72, 0.61)
    results.footerRule = results:CreateTexture(nil, "BORDER")
    results.footerRule:SetHeight(1)
    results.footerRule:SetPoint("BOTTOMLEFT", results, "BOTTOMLEFT", 16, 24)
    results.footerRule:SetPoint("BOTTOMRIGHT", results, "BOTTOMRIGHT", -16, 24)
    results.footerRule:SetColorTexture(0.34, 0.27, 0.17, 0.60)
    results.more = results:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    results.more:SetPoint("BOTTOMLEFT", results, "BOTTOMLEFT", 16, 7)
    results.more:SetText(L["SettingsSearchMore"])
    results.more:SetTextColor(0.69, 0.62, 0.52)
    results:SetScript("OnMouseWheel", function(_, delta)
        first = math.max(1, math.min(first - delta, #matches - maxRows + 1))
        UpdateResults()
    end)
    function settingsFrame.CloseSearch()
        search:ClearFocus()
        search:SetText("")
        results:Hide()
    end
    settingsFrame:HookScript("OnHide", settingsFrame.CloseSearch)
    clearSearch:SetScript("OnClick", settingsFrame.CloseSearch)
    search:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(unpack(ORANGE)) end)
    search:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(unpack(PANEL_COLORS.controlBorder)) end)
    search:SetScript("OnEscapePressed", settingsFrame.CloseSearch)
    search:SetScript("OnEnterPressed", function()
        if matches[first] then JumpToSetting(matches[first]) end
    end)
    search:SetScript("OnTextChanged", function(box)
        local query = box:GetText():lower():match("^%s*(.-)%s*$")
        clearSearch:SetShown(box:GetText() ~= "")
        searchHint:SetShown(query == "")
        matches, first = {}, 1
        if query == "" then results:Hide(); return end
        for order, entry in ipairs(settingIndex) do
            local label = entry.label:lower()
            local searchable = label .. " " .. entry.path:lower() .. " " .. entry.keywords
            local matched = true
            for word in query:gmatch("%S+") do
                if not searchable:find(word, 1, true) then matched = false; break end
            end
            if matched then
                entry.rank = label == query and 1 or label:find(query, 1, true) and 2 or 3
                entry.order = order
                matches[#matches + 1] = entry
            end
        end
        table.sort(matches, function(a, b)
            if a.rank ~= b.rank then return a.rank < b.rank end
            return a.order < b.order
        end)
        UpdateResults()
        results:Show()
    end)

    for _, group in ipairs(sidebarGroups) do
        local header = CreateFrame("Button", nil, sidebarContent)
        header:SetSize(sidebarContent:GetWidth() - 6, 22)
        group.header = header

        header.label = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        header.label:SetPoint("LEFT", header, "LEFT", 8, 1)
        header.label:SetPoint("RIGHT", header, "RIGHT", -22, 1)
        header.label:SetJustifyH("LEFT")
        header.label:SetWordWrap(false)
        header.label:SetText(group.title)

        AddPanelRule(header, 7, 0)
        header.chevronStart = header:CreateLine(nil, "ARTWORK")
        header.chevronEnd = header:CreateLine(nil, "ARTWORK")
        header.chevronStart:SetThickness(1.5)
        header.chevronEnd:SetThickness(1.5)
        local hover = header:CreateTexture(nil, "HIGHLIGHT")
        hover:SetAllPoints(header)
        hover:SetColorTexture(0.66, 0.48, 0.27, 0.13)
        header:SetScript("OnClick", function()
            group.collapsed = not group.collapsed
            LayoutSidebar()
        end)

        for _, page in ipairs(group) do
            local btn = CreateFrame("Button", nil, sidebarContent)
            btn:SetSize(sidebarContent:GetWidth() - 6, 24)

            StylePanelNavigation(btn)

            local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            text:SetPoint("LEFT", btn, "LEFT", 11, 0)
            text:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
            text:SetJustifyH("LEFT")
            text:SetWordWrap(false)
            text:SetText(page.title)
            btn.text = text

            btn:SetScript("OnClick", function() ShowTab(page.key) end)

            sidebarButtons[page.key] = btn
        end
    end

    -- Shared preview for pages that change the swing bar or its attached displays.
    do
        local echoPreview = CreateFrame("Frame", nil, contentArea, BACKDROP_TEMPLATE)
        echoPreview:Hide()
        StyleSettingsSurface(echoPreview, false, "raised")
        local previewTitle = echoPreview:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        previewTitle:SetPoint("TOPLEFT", echoPreview, "TOPLEFT", 14, -10)
        previewTitle:SetText(L["EchoSetupPreview"])
        local previewBody = CreateFrame("Frame", nil, echoPreview)
        previewBody:SetAllPoints(echoPreview)
        local previewNote = previewBody:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        previewNote:SetPoint("BOTTOMLEFT", echoPreview, "BOTTOMLEFT", 14, 11)
        previewNote:SetPoint("BOTTOMRIGHT", echoPreview, "BOTTOMRIGHT", -14, 11)
        previewNote:SetJustifyH("LEFT")
        SetDescriptionText(previewNote, L["EchoSetupPreviewDesc"])
        local previewBar = CreateFrame("Frame", nil, previewBody, BACKDROP_TEMPLATE)
        previewBar:SetPoint("CENTER", echoPreview, "CENTER", 0, -31)
        previewBar:SetBackdrop({ edgeFile = "Interface\\BUTTONS\\WHITE8X8", edgeSize = 1 })
        previewBar.fill = previewBar:CreateTexture(nil, "ARTWORK")
        previewBar.gloss = previewBar:CreateTexture(nil, "ARTWORK", nil, 6)
        previewBar.gloss:SetTexture("Interface\\BUTTONS\\WHITE8X8")
        local speed = previewBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        speed:SetPoint("LEFT", previewBar, "LEFT", 7, 0)
        speed:SetText("3.30")
        speed:SetTextColor(0.8, 0.8, 0.8, 0.7)
        local remaining = previewBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        remaining:SetPoint("RIGHT", previewBar, "RIGHT", -7, 0)
        remaining:SetText("1.2s")
        remaining:SetTextColor(1, 1, 1, 1)
        local latency = previewBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        latency:SetPoint("TOPRIGHT", previewBar, "BOTTOMRIGHT", 0, -3)
        latency:SetText("22ms")
        latency:SetTextColor(0.5, 0.5, 0.5, 0.8)
        local sealName = previewBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sealName:SetPoint("TOP", previewBar, "BOTTOM", 0, -4)
        sealName:SetTextColor(1, 0.59, 0.09, 0.9)
        local sealRing = previewBody:CreateTexture(nil, "BORDER")
        sealRing:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        sealRing:SetPoint("RIGHT", previewBar, "LEFT", -7, 0)
        sealRing:SetVertexColor(1, 0.59, 0.09, 0.95)
        local sealIcon = previewBody:CreateTexture(nil, "ARTWORK")
        sealIcon:SetPoint("CENTER", sealRing, "CENTER")
        sealIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local sealTime = previewBody:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        sealTime:SetPoint("CENTER", sealRing, "CENTER")
        sealTime:SetText("26")
        sealTime:SetTextColor(1, 1, 1, 1)
        local sealLabel = previewBody:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        sealLabel:SetPoint("BOTTOM", sealRing, "TOP", 0, 1)
        sealLabel:SetText(L["SealTimerLabel"])
        sealLabel:SetTextColor(0.35, 0.82, 1, 1)
        if sealIcon.AddMaskTexture and previewBody.CreateMaskTexture then
            local mask = previewBody:CreateMaskTexture()
            mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
            mask:SetAllPoints(sealIcon)
            sealIcon:AddMaskTexture(mask)
        end
        local counter = previewBody:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        counter:SetPoint("BOTTOM", previewBar, "TOP", 0, 7)
        counter:SetJustifyH("CENTER")
        local counterIcon = previewBody:CreateTexture(nil, "ARTWORK")
        counterIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if counterIcon.AddMaskTexture and previewBody.CreateMaskTexture then
            local mask = previewBody:CreateMaskTexture()
            mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
            mask:SetAllPoints(counterIcon)
            counterIcon:AddMaskTexture(mask)
        end
        local previewCircles = iST:CreateStackBubbles(previewBody, nil, 18, 9)
        previewCircles:SetPoint("BOTTOM", previewBar, "TOP", 0, 6)
        local previewIcons = iST:CreateStackSealIcons(previewBody, 18, 5)
        previewIcons:SetPoint("BOTTOM", previewBar, "TOP", 0, 6)
        iST:CreateSwordImageCue(previewBar)
        local echoRing = previewBody:CreateTexture(nil, "BORDER")
        echoRing:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
        echoRing:SetPoint("LEFT", previewBar, "RIGHT", 7, 0)
        echoRing:SetVertexColor(0.20, 0.72, 1, 0.95)
        local echoIcon = previewBody:CreateTexture(nil, "ARTWORK")
        echoIcon:SetPoint("CENTER", echoRing, "CENTER")
        echoIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        if echoIcon.AddMaskTexture and previewBody.CreateMaskTexture then
            local mask = previewBody:CreateMaskTexture()
            mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
            mask:SetAllPoints(echoIcon)
            echoIcon:AddMaskTexture(mask)
        end
        local echoTime = previewBody:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        echoTime:SetPoint("CENTER", echoRing, "CENTER")
        echoTime:SetText("12")
        local echoLabel = previewBody:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        echoLabel:SetPoint("BOTTOM", echoRing, "TOP", 0, 1)
        echoLabel:SetText(L["EchoLabel"])
        echoLabel:SetTextColor(0.35, 0.82, 1, 1)
        local function RefreshEchoPreview()
            local width = math.max(100, math.min(360, iSTSettings.barWidth or 250))
            local height = iSTSettings.barHeight or 25
            local iconSize = math.max(16, math.min(64, iSTSettings.sealIconSize or 25))
            local swordImages = iST:UsesSwordImages()
            local previewX = 0
            if swordImages then
                local left, right = iST:GetSwordImageOverhangRatios()
                local sealSpace = iSTSettings.showSealIcon and iconSize + 15 or 0
                local echoSpace = iSTSettings.showEchoTimer and iconSize + 15 or 0
                local available = previewBody:GetWidth() - sealSpace - echoSpace - 28
                width = math.max(100, math.min(width, available / (1 + left + right)))
                previewX = ((left - right) * width + sealSpace - echoSpace) / 2
            end
            previewBar:SetPoint("CENTER", echoPreview, "CENTER", previewX, -31)
            local source = (activePage == "colors" and previewSeal) or iSTSettings.twistFromSeal
            local texture = iST.BarFrame and iST.BarFrame.stackSealIcons[source]
            local stageColor = iST:GetWrathCueColor(2)
            local fillColor = iSTSettings.barColorBySeal and iSTSettings.sealBarColors[source]
                or (iSTSettings.showStackBarColor and stageColor or iSTSettings.barColor)
            previewBar:SetSize(width, height)
            iST:ApplyBarStyle(previewBar)
            local showBar = iSTSettings.showSwingBar
            previewBar:SetShown(showBar)
            previewBar.fill:SetWidth(math.max(1, (width - (previewBar.contentInset or 0) * 2) * 0.65))
            previewBar.fill:SetVertexColor(fillColor.r, fillColor.g, fillColor.b, fillColor.a or 1)
            local border = iSTSettings.borderNormalColor
            previewBar:SetBackdropBorderColor(border.r, border.g, border.b, border.a or 1)
            local fontPath = iST:GetBarFontPath()
            local swingSize = math.max(8, math.min(iSTSettings.swingTextSize or 11,
                math.floor(height - 4), math.floor((iSTSettings.barWidth - 16) / 5)))
            speed:SetFont(fontPath, swingSize, "OUTLINE")
            remaining:SetFont(fontPath, swingSize, "OUTLINE")
            latency:SetFont(fontPath, iSTSettings.latencyTextSize or 9, "OUTLINE")
            speed:SetShown(iSTSettings.showWeaponSpeed)
            remaining:SetShown(iSTSettings.showSwingRemaining)
            latency:SetShown(showBar and iSTSettings.showLatency)
            sealName:SetText(iST:GetSealDisplayName(source))
            sealName:SetFont(iST:GetSealLabelFontPath(fontPath), iSTSettings.sealTextSize or 10, "OUTLINE")
            sealName:SetShown(showBar and iSTSettings.showSealName)
            sealRing:SetSize(iconSize + 8, iconSize + 8)
            sealIcon:SetSize(iconSize, iconSize)
            sealIcon:SetTexture(texture)
            local timerSize = math.max(8, math.floor(iconSize * 0.46 + 0.5))
            local opticalOffset = timerSize * 0.1
            sealTime:ClearAllPoints()
            sealTime:SetSize(iconSize, iconSize)
            sealTime:SetPoint("CENTER", sealIcon, "CENTER", opticalOffset - 1, -opticalOffset)
            sealTime:SetFont(fontPath, timerSize, "THICKOUTLINE")
            sealRing:SetVertexColor(1, 0.59, 0.09, 0.95)
            sealTime:SetTextColor(1, 1, 1, 1)
            sealLabel:SetFont(fontPath, math.max(8, math.floor(iconSize * 0.23 + 0.5)), "OUTLINE")
            sealLabel:Hide()
            sealRing:SetShown(iSTSettings.showSealIcon)
            sealIcon:SetShown(iSTSettings.showSealIcon)
            sealTime:SetShown(iSTSettings.showSealIcon and iSTSettings.showSealTimer)
            echoRing:SetSize(iconSize + 8, iconSize + 8)
            echoIcon:SetSize(iconSize, iconSize)
            echoIcon:SetTexture(texture)
            echoTime:ClearAllPoints()
            echoTime:SetSize(iconSize, iconSize)
            echoTime:SetPoint("CENTER", echoIcon, "CENTER", opticalOffset - 1, -opticalOffset)
            echoTime:SetFont(fontPath, timerSize, "THICKOUTLINE")
            local echoTextColor = iSTSettings.echoTimerTextColor
            echoTime:SetTextColor(echoTextColor.r, echoTextColor.g, echoTextColor.b,
                echoTextColor.a or 1)
            echoLabel:SetFont(fontPath, math.max(8, math.floor(iconSize * 0.23 + 0.5)), "OUTLINE")
            echoRing:SetShown(iSTSettings.showEchoTimer)
            echoIcon:SetShown(iSTSettings.showEchoTimer)
            echoTime:SetShown(iSTSettings.showEchoTimer)
            echoLabel:SetShown(iSTSettings.showEchoTimer)
            local showCounter = iSTSettings.showStackCounter
            counter:SetShown(showCounter)
            counter:SetFont(fontPath, iSTSettings.stackCounterTextSize or 16, "THICKOUTLINE")
            counter:SetText("2 / " .. iST:GetTwistStackTargetLabel(source))
            counter:SetTextColor(stageColor.r, stageColor.g, stageColor.b, stageColor.a or 1)
            local counterLayout = iST.BarFrame and iST.BarFrame.stackCountLayout
            local showCounterIcon = showCounter and iSTSettings.showStackCounterIcon
                and texture ~= nil and counterLayout ~= nil
            counterIcon:SetShown(showCounterIcon)
            if showCounterIcon then
                counterIcon:SetTexture(texture)
                counterIcon:SetSize(counterLayout.iconSize, counterLayout.iconSize)
                counterIcon:SetPoint("RIGHT", counter, "CENTER", counterLayout.iconOffset, 0)
            end
            local pipSize = math.max(10, math.min(50, iSTSettings.wrathCircleSize or 18))
            iST:ResizeStackBubbles(previewCircles, pipSize)
            iST:ResizeStackSealIcons(previewIcons, pipSize)
            local target = iST:GetTwistStackTarget(source)
            iST:RenderStackBubbles(previewCircles, 2, stageColor, target)
            iST:RenderStackSealIcons(previewIcons, 2, texture, target)
            local circleShift = (3 - previewCircles.visiblePips) * (pipSize + previewCircles.pipGap) / 2
            previewCircles:ClearAllPoints()
            previewCircles:SetPoint("BOTTOM", previewBar, "TOP", circleShift, iST:GetStackPipYOffset())
            local iconShift = (3 - previewIcons.visiblePips) * (pipSize + previewIcons.pipGap) / 2
            previewIcons:ClearAllPoints()
            previewIcons:SetPoint("BOTTOM", previewBar, "TOP", iconShift, iST:GetStackPipYOffset())
            previewCircles:SetShown(iSTSettings.showStackCircles
                and iSTSettings.stackBubbleStyle == "CIRCLES")
            previewIcons:SetShown(iSTSettings.showStackCircles
                and iSTSettings.stackBubbleStyle == "SEAL_ICONS" and texture ~= nil)
            iST:UpdateSwordImageCue(previewBar, 2, swordImages, stageColor, target)
            sealRing:ClearAllPoints()
            sealRing:SetPoint("RIGHT", previewBar, "LEFT",
                swordImages and -(previewBar.wrathSwordImages.leftOverhang + 7) or -7, 0)
            echoRing:ClearAllPoints()
            echoRing:SetPoint("LEFT", previewBar, "RIGHT",
                swordImages and (previewBar.wrathSwordImages.rightOverhang + 7) or 7, 0)
            local textOffset = iST:GetSwordImageTextOffset(previewBar, swordImages)
            sealName:ClearAllPoints()
            sealName:SetPoint("TOP", previewBar, "BOTTOM", 0, -textOffset)
            latency:ClearAllPoints()
            latency:SetPoint("TOPRIGHT", previewBar, "BOTTOMRIGHT", -2, -textOffset)
            counter:ClearAllPoints()
            counter:SetPoint("BOTTOM", previewBar, "TOP", 0, iST:GetAttachedStackCounterOffset())
        end
        settingsFrame.RefreshEchoPreview = RefreshEchoPreview
        local previewToggle = CreateFrame("Button", nil, pageHeader, BACKDROP_TEMPLATE)
        previewToggle:SetSize(110, 24)
        previewToggle:SetPoint("TOPRIGHT", pageHeader, "TOPRIGHT", -20, -7)
        StyleSettingsButton(previewToggle)
        local previewExpanded = false
        local function UpdatePreviewLayout()
            local page = pages[activePage]
            local visible = page.preview and previewExpanded
            previewToggle:SetShown(page.preview == true)
            previewToggle:SetText(previewExpanded and L["HidePreview"] or L["ShowPreview"])
            local height = 0
            if visible then
                local swordLift = iST:GetSwordImagePipLift()
                height = math.max(206, 135 + 2 * swordLift
                    + (iSTSettings.showStackCounter and (iSTSettings.stackCounterTextSize or 16) or 0)
                    + (iSTSettings.showStackCircles and (iSTSettings.wrathCircleSize or 18) or 0),
                    130 + (iSTSettings.barHeight or 25)
                    + 2 * iST:GetSwordImageTextOffset(previewBar, iST:UsesSwordImages()))
                local offset = -(page.tabsHeight or 0) - 4
                echoPreview:SetPoint("TOPLEFT", pageHeader, "BOTTOMLEFT", 19, offset)
                echoPreview:SetPoint("TOPRIGHT", pageHeader, "BOTTOMRIGHT", -19, offset)
                echoPreview:SetHeight(height)
                RefreshEchoPreview()
            end
            echoPreview:SetShown(visible == true)
            LayoutPageContent(page, visible and height + 10 or 0)
            if settingsFrame.RefreshPlayerPipPreview then settingsFrame.RefreshPlayerPipPreview() end
        end
        settingsFrame.UpdatePreviewLayout = UpdatePreviewLayout
        previewToggle:SetScript("OnClick", function()
            previewExpanded = not previewExpanded
            UpdatePreviewLayout()
        end)
        UpdatePreviewLayout()
        RefreshEchoPreview()
    end

    local colorRefreshers = {}
    local function AddColorEditor(content, label, y, getColor, onChange, captureOriginal, blockedReason)
        local nextY, refresh, button = CreateColorEditor(content, label, y, getColor, onChange, captureOriginal)
        colorRefreshers[#colorRefreshers + 1] = refresh
        if blockedReason then DependsOn(button, blockedReason) end
        return nextY
    end

    local function AddIndicator(content, key, label, description, y, requiresBar)
        local checkbox, nextY = CreateSettingsCheckbox(content, label, description, y,
            function() return iSTSettings[key] end,
            function(value)
                if CombatLocked() then return end
                iSTSettings[key] = value
                if key == "showStackCounter" then iST:CreateStackManagedDisplay() end
                iST:UpdateWrathDisplay()
                iST:UpdateMoveSurfaceMouse()
                iST:UpdateMoveOutlines()
                settingsFrame.UpdatePreviewLayout()
            end)
        DependsOn(checkbox, requiresBar and RequireOption("showSwingBar", "ShowSwingBar", true) or CombatReason)
        return nextY
    end

    -- Activation, shared typography, and layout tools.
    do
        local y = -10
        _, y = CreateSectionHeader(generalContent, L["SectionActivation"], y)

        _, y = CreateSettingsCheckbox(generalContent, L["EnableAddon"], L["EnableAddonDesc"], y,
            function() return iSTSettings.enabled end,
            function(value)
                iSTSettings.enabled = value
                if not value then iST:StopTestMode() end
                iST:UpdateBarVisibility()
                iST:UpdateMoveSurfaceMouse()
                iST:SyncEchoSounds()
            end)

        _, y = CreateSettingsCheckbox(generalContent, L["OnlyAsPaladin"], L["OnlyAsPaladinDesc"], y,
            function() return iSTSettings.onlyAsPaladin end,
            function(v)
                iSTSettings.onlyAsPaladin = v
                iST:UpdateBarVisibility()
                iST:SyncEchoSounds()
            end
        )

        _, y = CreateSettingsCheckbox(generalContent, L["HideWhileMounted"], L["HideWhileMountedDesc"], y,
            function() return iSTSettings.hideWhileMounted end,
            function(value)
                iSTSettings.hideWhileMounted = value
                iST:UpdateBarVisibility()
                iST:UpdateSealDisplay()
                iST:SyncEchoSounds()
            end)

        _, y = CreateSectionHeader(generalContent, L["SectionTextAppearance"], y)
        local function GetFontOptions()
            local options = {}
            for _, font in ipairs(iST:GetAvailableFontChoices()) do
                table.insert(options, { value = font.value, text = font.label })
            end
            return options
        end

        _, y = CreateSettingsDropdown(generalContent, L["BarFont"], y, 250,
            GetFontOptions,
            function() return iSTSettings.barFont end,
            function(value)
                iSTSettings.barFont = value
                iST:ApplyBarTypography()
                iST:UpdateWrathDisplay()
                iST:UpdateReminders()
                settingsFrame.UpdatePreviewLayout()
            end,
            10)
        _, y = CreateInfoText(generalContent, L["DisplayFontDesc"], y, "GameFontDisableSmall")

        _, y = CreateSectionHeader(generalContent, L["SectionPosition"], y)
        settingsFrame.barLockCheckbox, y = CreateSettingsCheckbox(generalContent, L["LockBar"], L["LockBarDesc"], y,
            function() return not iST:IsLayoutUnlocked() end,
            function(v) iST:SetBarLocked(v) end
        )
        _, y = CreateInfoText(generalContent, L["IndependentDragDesc"], y, "GameFontDisableSmall")

        _, y = CreateSectionHeader(generalContent, L["SectionPreview"], y)

        local previewCard = CreateFrame("Frame", nil, generalContent, BACKDROP_TEMPLATE)
        previewCard:SetPoint("TOPLEFT", generalContent, "TOPLEFT", 20, y)
        previewCard:SetPoint("TOPRIGHT", generalContent, "TOPRIGHT", -20, y)
        previewCard:SetHeight(74)
        StyleSettingsSurface(previewCard)

        local previewDescription = previewCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        previewDescription:SetPoint("TOPLEFT", previewCard, "TOPLEFT", 12, -10)
        previewDescription:SetPoint("TOPRIGHT", previewCard, "TOPRIGHT", -12, -10)
        previewDescription:SetJustifyH("LEFT")
        previewDescription:SetText(L["PreviewSequenceDesc"])

        -- Previews use test state; they do not change the tracked combat stacks.
        generalContent:indexSetting(L["PreviewNormal"], y - 34)
        generalContent:indexSetting(L["PreviewStacks"], y - 34)
        generalContent:indexSetting(L["PreviewParryHaste"], y - 34)
        CreateSettingsButtonAt(previewCard, L["PreviewNormal"], 140, 12, -34, function()
            iST:StartTestMode()
        end, true)
        CreateSettingsButtonAt(previewCard, L["PreviewStacks"], 140, 159, -34, function()
            iST:StartStackTestMode()
        end, true)
        CreateSettingsButtonAt(previewCard, L["PreviewParryHaste"], 140, 306, -34, function()
            iST:StartParryHasteTestMode()
        end, true)
        y = y - previewCard:GetHeight() - 8

        generalContent:SetHeight(math.abs(y) + 10)
    end

    -- The two seals, stack targets, and the optional macro.
    do
        local y = -10
        _, y = CreateSectionHeader(pairContent, L["SectionSealPair"], y)

        local fromDropdown, intoDropdown, legend

        local pairCard = CreateFrame("Frame", nil, pairContent, BACKDROP_TEMPLATE)
        pairCard:SetPoint("TOPLEFT", pairContent, "TOPLEFT", 20, y)
        pairCard:SetPoint("TOPRIGHT", pairContent, "TOPRIGHT", -20, y)
        StyleSettingsSurface(pairCard)
        pairContent:indexSetting(L["TwistFromSeal"], y - 12, L["TwistFromSealDesc"])
        pairContent:indexSetting(L["TwistIntoSeal"], y - 12, L["TwistIntoSealDesc"])
        pairContent:indexSetting(L["SwitchAtStacks"], y - 106, L["SealPairDesc"])
        pairContent:indexSetting(L["TwistMacroReset"], y - 224, L["TwistMacroResetDesc"])
        pairContent:indexSetting(L["OpenMacros"], y - 242)

        local fromLabel = pairCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fromLabel:SetPoint("TOP", pairCard, "TOPLEFT", 111, -12)
        fromLabel:SetText(L["TwistFromSeal"])

        local intoLabel = pairCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        intoLabel:SetPoint("TOP", pairCard, "TOPRIGHT", -111, -12)
        intoLabel:SetText(L["TwistIntoSeal"])

        local direction = pairCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        direction:SetPoint("CENTER", pairCard, "TOP", 0, -47)

        local function UpdateSealDirection()
            direction:SetText(Colors.Green .. "< -- >" .. Colors.Reset)
            if legend then legend:SetText(L["SealPairLegend"]) end
        end

        -- Disable the other dropdown's seal so both choices stay different.
        fromDropdown = CreateStyledDropdown(pairCard, 190, GetSealPairOptions,
            function() return iSTSettings.twistFromSeal end,
            function(value)
                if not iST:SetTwistSeal("From", value) then return end
                if intoDropdown then intoDropdown:Refresh() end
                UpdateSealDirection()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end,
            nil,
            OtherSealSelected("twistIntoSeal", "TwistIntoSeal"))
        fromDropdown:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -32)

        intoDropdown = CreateStyledDropdown(pairCard, 190, GetSealPairOptions,
            function() return iSTSettings.twistIntoSeal end,
            function(value)
                if not iST:SetTwistSeal("Into", value) then return end
                fromDropdown:Refresh()
                UpdateSealDirection()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end,
            nil,
            OtherSealSelected("twistFromSeal", "TwistFromSeal"))
        intoDropdown:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -32)
        DependsOn(fromDropdown, CombatReason)
        DependsOn(intoDropdown, CombatReason)
        local firstHelp = pairCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        firstHelp:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -65)
        firstHelp:SetWidth(190)
        firstHelp:SetJustifyH("LEFT")
        firstHelp:SetWordWrap(true)
        firstHelp:SetText(L["TwistFromSealDesc"])
        local secondHelp = pairCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        secondHelp:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -65)
        secondHelp:SetWidth(190)
        secondHelp:SetJustifyH("LEFT")
        secondHelp:SetWordWrap(true)
        secondHelp:SetText(L["TwistIntoSealDesc"])
        legend = pairCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        local fromTargetLabel = pairCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fromTargetLabel:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -106)
        fromTargetLabel:SetText(L["SwitchAtStacks"])
        local intoTargetLabel = pairCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        intoTargetLabel:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -106)
        intoTargetLabel:SetText(L["SwitchAtStacks"])
        local stackOptions = {
            { value = 0, text = L["AnyEchoStack"] },
            { value = 1, text = L["OneStack"] },
            { value = 2, text = L["TwoStacks"] },
            { value = 3, text = L["ThreeStacks"] },
        }
        local fromTarget = CreateStyledDropdown(pairCard, 190,
            function() return stackOptions end,
            function() return iSTSettings.twistFromStacks end,
            function(value)
                iST:SetTwistStackTarget("From", value)
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end)
        fromTarget:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -124)
        local intoTarget = CreateStyledDropdown(pairCard, 190,
            function() return stackOptions end,
            function() return iSTSettings.twistIntoStacks end,
            function(value)
                iST:SetTwistStackTarget("Into", value)
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end)
        intoTarget:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -124)
        local targetHelp = pairCard:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        targetHelp:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -158)
        targetHelp:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -158)
        targetHelp:SetJustifyH("LEFT")
        targetHelp:SetText(L["SwitchAtStacksDesc"])
        local function TargetAvailability(dropdown, label)
            local baseSetControlEnabled = dropdown.SetControlEnabled
            function dropdown:SetControlEnabled(enabled)
                baseSetControlEnabled(self, enabled)
                label:SetAlpha(enabled and 1 or 0.4)
                targetHelp:SetAlpha(enabled and 1 or 0.4)
            end
            DependsOn(dropdown, CombatReason)
        end
        TargetAvailability(fromTarget, fromTargetLabel)
        TargetAvailability(intoTarget, intoTargetLabel)
        legend:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -185)
        legend:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -185)
        legend:SetJustifyH("LEFT")
        legend:SetHeight(34)
        UpdateSealDirection()

        local resetLabel = pairCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        resetLabel:SetPoint("TOPLEFT", pairCard, "TOPLEFT", 16, -224)
        resetLabel:SetText(L["TwistMacroReset"])

        local RefreshMacroReset, resetButtons = CreateMacroResetChoices(pairCard, 16, -242, 116, 158, 2)
        for _, button in ipairs(resetButtons) do DependsOn(button, CombatReason) end

        local macrosButton = CreateSettingsButtonAt(pairCard, L["OpenMacros"], 130, 0, -242, OpenMacroWindow)
        macrosButton:ClearAllPoints()
        macrosButton:SetPoint("TOPRIGHT", pairCard, "TOPRIGHT", -16, -242)
        DependsOn(macrosButton, CombatReason)
        local _, cardBottom = CreateSettingDescription(pairCard, L["TwistMacroResetDesc"], 16, -275, contentWidth - 72)
        pairCard:SetHeight(-cardBottom + 5)

        y = y - pairCard:GetHeight() - 8

        local intoDesc = pairContent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        intoDesc:SetPoint("TOPLEFT", pairContent, "TOPLEFT", 20, y)
        intoDesc:SetWidth(450)
        intoDesc:SetJustifyH("LEFT")
        intoDesc:SetText(L["SealPairDesc"])
        y = y - intoDesc:GetStringHeight() - 10

        pairContent:SetHeight(math.abs(y) + 10)
        local function RefreshSealPair()
            fromDropdown:Refresh()
            intoDropdown:Refresh()
            fromTarget:Refresh()
            intoTarget:Refresh()
            RefreshMacroReset()
        end
        settingsFrame:HookScript("OnShow", RefreshSealPair)
        pages.sealPair.container:HookScript("OnShow", RefreshSealPair)
        TrackSetupRefresh(RefreshSealPair)
    end

    -- Swing bar appearance, information, and color modes.
    do
        local y = -10
        local swingBarCheckbox
        swingBarCheckbox, y = CreateSettingsCheckbox(swingVisibilityContent, L["ShowSwingBar"], L["ShowSwingBarDesc"], y,
            function() return iSTSettings.showSwingBar end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.showSwingBar = value
                iST:ApplyBarStyle()
                iST:UpdateWrathDisplay()
                if settingsFrame.UpdatePreviewLayout then settingsFrame.UpdatePreviewLayout() end
            end)
        DependsOn(swingBarCheckbox, CombatReason)

        _, y = CreateSettingsDropdown(swingVisibilityContent, L["BarVisibility"], y, 250,
            DisplayVisibilityOptions,
            function() return iSTSettings.barVisibility end,
            function(value) iSTSettings.barVisibility = value; iST:UpdateBarVisibility() end)

        _, y = CreateSectionHeader(swingVisibilityContent, L["SectionPosition"], y)
        CreateSettingsButtonAt(swingVisibilityContent, L["CenterHorizontally"], 170, 20, y, function()
            iST:CenterBarHorizontally()
        end)
        CreateSettingsButtonAt(swingVisibilityContent, L["ResetPosition"], 140, 198, y, function()
            iST:ResetBarPosition()
        end)
        y = y - 36

        swingVisibilityContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        _, y = CreateSettingsDropdown(swingAppearanceContent, L["BarStyle"], y, 220,
            function()
                return {
                    { value = "CLASSIC", text = L["BarStyleClassic"] },
                    { value = "BLOCK", text = L["BarStyleBlock"] },
                    { value = "GLOSSY", text = L["BarStyleGlossy"] },
                    { value = "FRAMELESS", text = L["BarStyleFrameless"] },
                }
            end,
            function() return iSTSettings.barStyle end,
            function(value)
                iSTSettings.barStyle = value
                iST:ApplyBarStyle()
                settingsFrame.UpdatePreviewLayout()
            end)

        _, y = CreateSettingsDropdown(swingAppearanceContent, L["BarTexture"], y, 220,
            function()
                return {
                    { value = "BLIZZARD", text = L["BarTextureBlizzard"] },
                    { value = "RAID", text = L["BarTextureRaid"] },
                    { value = "SKILLS", text = L["BarTextureSkills"] },
                    { value = "SOLID", text = L["BarTextureSolid"] },
                    { value = "SOFT", text = L["BarTextureSoft"] },
                    { value = "GLASS", text = L["BarTextureGlass"] },
                    { value = "RIDGES", text = L["BarTextureRidges"] },
                    { value = "DIAGONAL", text = L["BarTextureDiagonal"] },
                }
            end,
            function() return iSTSettings.barTexture end,
            function(value)
                iSTSettings.barTexture = value
                iST:ApplyBarStyle()
                settingsFrame.UpdatePreviewLayout()
            end)

        _, y = CreateCustomSlider(swingAppearanceContent, L["BarWidth"], y, 150, 500, 10,
            function() return iSTSettings.barWidth end,
            function(v)
                iSTSettings.barWidth = v
                if iST.BarFrame then
                    iST.BarFrame:SetWidth(v)
                    iST:ApplyBarTypography()
                end
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "px" end
        )

        _, y = CreateCustomSlider(swingAppearanceContent, L["BarHeight"], y, 15, 50, 1,
            function() return iSTSettings.barHeight end,
            function(v)
                iSTSettings.barHeight = v
                if iST.BarFrame then
                    iST.BarFrame:SetHeight(v)
                    if iST.BarFrame.UpdateModernDimensions then
                        iST.BarFrame:UpdateModernDimensions(v)
                    elseif iST.BarFrame.sealIcon then
                        iST.BarFrame.sealIcon:SetSize(v, v)
                    end
                end
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "px" end
        )

        swingAppearanceContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        _, y = CreateSettingsCheckbox(swingTextContent, L["ShowWeaponSpeed"], L["ShowWeaponSpeedDesc"], y,
            function() return iSTSettings.showWeaponSpeed end,
            function(v)
                iSTSettings.showWeaponSpeed = v
                iST:InvalidateBarState()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end
        )

        _, y = CreateSettingsCheckbox(swingTextContent, L["ShowSwingRemaining"], L["ShowSwingRemainingDesc"], y,
            function() return iSTSettings.showSwingRemaining end,
            function(v)
                iSTSettings.showSwingRemaining = v
                iST:InvalidateBarState()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end)

        local swingTextSizeSlider
        swingTextSizeSlider, y = CreateCustomSlider(swingTextContent, L["SwingTextSize"], y, 8, 28, 1,
            function() return iSTSettings.swingTextSize end,
            function(v)
                iSTSettings.swingTextSize = v
                iST:ApplyBarTypography()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "pt" end
        )
        DependsOn(swingTextSizeSlider, function()
            if not iSTSettings.showWeaponSpeed and not iSTSettings.showSwingRemaining then
                return L["SettingsEnableEither"]:format(L["ShowWeaponSpeed"], L["ShowSwingRemaining"])
            end
        end)

        _, y = CreateSettingsCheckbox(swingTextContent, L["ShowLatency"], L["ShowLatencyDesc"], y,
            function() return iSTSettings.showLatency end,
            function(v)
                iSTSettings.showLatency = v
                iST:UpdateLatencyLabel()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end
        )

        local latencyTextSizeSlider
        latencyTextSizeSlider, y = CreateCustomSlider(swingTextContent, L["LatencyTextSize"], y, 8, 20, 1,
            function() return iSTSettings.latencyTextSize end,
            function(v)
                iSTSettings.latencyTextSize = v
                iST:ApplyBarTypography()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "pt" end
        )
        DependsOn(latencyTextSizeSlider, RequireOption("showLatency", "ShowLatency"))

        swingTextContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        y = AddColorEditor(swingColorsContent, L["ColorBar"], y,
            function() return iSTSettings.barColor end, function()
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end)

        local wrongSealCheckbox
        wrongSealCheckbox, y = CreateSettingsCheckbox(swingColorsContent, L["HighlightWrongSeal"],
            L["HighlightWrongSealDesc"], y,
            function() return iSTSettings.highlightWrongSeal end,
            function(value)
                iSTSettings.highlightWrongSeal = value
                iST:UpdateWrathDisplay()
            end)
        DependsOn(wrongSealCheckbox, CombatReason)
        y = AddColorEditor(swingColorsContent, L["ColorWrongSeal"], y,
            function() return iSTSettings.wrongSealColor end,
            function() iST:UpdateWrathDisplay() end, nil,
            RequireOption("highlightWrongSeal", "HighlightWrongSeal", true))

        y = AddColorEditor(swingColorsContent, L["ColorBorderNormal"], y,
            function() return iSTSettings.borderNormalColor end, function()
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end)

        y = AddIndicator(swingColorsContent, "showStackBarColor", L["WrathCueBarColor"], nil, y, true)
        _, y = CreateSettingsCheckbox(swingColorsContent, L["ColorBarBySeal"],
            L["ColorBarBySealDesc"], y,
            function() return iSTSettings.barColorBySeal end,
            function(value)
                iSTSettings.barColorBySeal = value
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end)
        _, y = CreateSettingsButton(swingColorsContent, L["OpenSharedColors"], 160, y, function()
            ShowTab("colors")
        end)

        swingColorsContent:SetHeight(math.abs(y) + 10)
    end

    -- The current Seal and the remaining time on its Echo.
    do
        local y = -10
        _, y = CreateSectionHeader(timersContent, L["SectionSealTimer"], y)
        _, y = CreateSettingsCheckbox(timersContent, L["ShowSealIcon"], L["ShowSealIconDesc"], y,
            function() return iSTSettings.showSealIcon end,
            function(v)
                iSTSettings.showSealIcon = v
                iST:UpdateSealDisplay()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end
        )

        local sealTimerCheckbox
        sealTimerCheckbox, y = CreateSettingsCheckbox(timersContent, L["ShowSealTimer"], L["ShowSealTimerDesc"], y,
            function() return iSTSettings.showSealTimer end,
            function(v)
                iSTSettings.showSealTimer = v
                iST:UpdateSealDisplay()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end, 20
        )
        DependsOn(sealTimerCheckbox, RequireOption("showSealIcon", "ShowSealIcon"))

        _, y = CreateSettingsCheckbox(timersContent, L["ShowSealName"], L["ShowSealNameDesc"], y,
            function() return iSTSettings.showSealName end,
            function(v)
                iSTSettings.showSealName = v
                iST:UpdateSealDisplay()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end)

        local sealTextSizeSlider
        sealTextSizeSlider, y = CreateCustomSlider(timersContent, L["CurrentSealTextSize"], y, 8, 24, 1,
            function() return iSTSettings.sealTextSize end,
            function(v)
                iSTSettings.sealTextSize = v
                iST:ApplyBarTypography()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "pt" end
        )
        DependsOn(sealTextSizeSlider, RequireOption("showSealName", "ShowSealName"))

        local resetSeal
        resetSeal, y = CreateSettingsButton(timersContent, L["ResetSealPosition"], 170, y,
            function() iST:ResetSealIconPosition() end)
        DependsOn(resetSeal, RequireOption("showSealIcon", "ShowSealIcon"))

        _, y = CreateSectionHeader(timersContent, L["SectionEchoTimer"], y)
        local echoTimerCheckbox
        echoTimerCheckbox, y = CreateSettingsCheckbox(timersContent, L["ShowEchoTimer"], L["ShowEchoTimerDesc"], y,
            function() return iSTSettings.showEchoTimer end,
            function(v)
                iSTSettings.showEchoTimer = v
                iST:UpdateEchoTimerDisplay()
                iST:UpdateMoveSurfaceMouse()
                if settingsFrame.RefreshEchoPreview then settingsFrame.RefreshEchoPreview() end
            end)
        DependsOn(echoTimerCheckbox, CombatReason)
        local echoTimerBlocked = RequireOption("showEchoTimer", "ShowEchoTimer", true)

        y = AddColorEditor(timersContent, L["ColorEchoTimerText"], y,
            function() return iSTSettings.echoTimerTextColor end,
            function() iST:UpdateEchoTimerDisplay() end, nil,
            echoTimerBlocked)

        local resetEcho
        resetEcho, y = CreateSettingsButton(timersContent, L["ResetEchoTimerPosition"], 170, y,
            function() iST:ResetEchoTimerPosition() end)
        DependsOn(resetEcho, echoTimerBlocked)

        _, y = CreateSectionHeader(timersContent, L["SectionTimerAppearance"], y)
        local sealIconSizeSlider
        sealIconSizeSlider, y = CreateCustomSlider(timersContent, L["IconSize"], y, 16, 64, 1,
            function() return iSTSettings.sealIconSize end,
            function(v)
                iSTSettings.sealIconSize = v
                if iST.BarFrame and iST.BarFrame.UpdateModernDimensions then
                    iST.BarFrame:UpdateModernDimensions(iSTSettings.barHeight)
                end
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(v) return v .. "px" end
        )
        DependsOn(sealIconSizeSlider, function(inCombat)
            if iSTSettings.showSealIcon then return end
            return CombatReason(inCombat) or (not iSTSettings.showEchoTimer
                and L["SettingsEnableEither"]:format(L["ShowSealIcon"], L["ShowEchoTimer"]) or nil)
        end)

        timersContent:SetHeight(math.abs(y) + 10)
    end

    -- Stack count and pips at the swing bar and the player frame.
    do
        local y = -10
        y = AddIndicator(counterContent, "showStackCounter", L["WrathCueCounter"], nil, y)
        local counterBlocked = RequireOption("showStackCounter", "WrathCueCounter", true)
        local counterIconCheckbox
        counterIconCheckbox, y = CreateSettingsCheckbox(counterContent, L["ShowStackCounterIcon"],
            L["ShowStackCounterIconDesc"], y,
            function() return iSTSettings.showStackCounterIcon end,
            function(value)
                if CombatLocked() or not iSTSettings.showStackCounter then return end
                iSTSettings.showStackCounterIcon = value
                iST:ApplyBarTypography()
                settingsFrame.UpdatePreviewLayout()
            end, 14)
        DependsOn(counterIconCheckbox, counterBlocked)

        local counterSizeSlider
        counterSizeSlider, y = CreateCustomSlider(counterContent, L["StackCounterTextSize"], y, 10, 50, 1,
            function() return iSTSettings.stackCounterTextSize end,
            function(value)
                iSTSettings.stackCounterTextSize = value
                iST:ApplyBarTypography()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(value) return value .. "px" end)
        DependsOn(counterSizeSlider, counterBlocked)

        local resetCounter
        resetCounter, y = CreateSettingsButton(counterContent, L["ResetCounterPosition"], 170, y,
            function() iST:ResetStackCountPosition() end)
        DependsOn(resetCounter, counterBlocked)

        counterContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        _, y = CreateSectionHeader(pipsContent, L["SectionBarPips"], y)
        y = AddIndicator(pipsContent, "showStackCircles", L["WrathCueCircles"], L["WrathCueCirclesDesc"], y)
        local pipSizeSlider
        pipSizeSlider, y = CreateCustomSlider(pipsContent, L["WrathCircleSize"], y, 10, 50, 1,
            function() return iSTSettings.wrathCircleSize end,
            function(value)
                iSTSettings.wrathCircleSize = value
                iST:ApplyWrathCircleSize()
                settingsFrame.UpdatePreviewLayout()
            end,
            function(value) return value .. "px" end)
        DependsOn(pipSizeSlider, RequireOption("showStackCircles", "WrathCueCircles", true))

        _, y = CreateSectionHeader(pipsContent, L["SectionPlayerPips"], y)
        y = AddIndicator(pipsContent, "showPlayerWrathBubbles", L["ShowPlayerWrathBubbles"], L["ShowPlayerWrathBubblesDesc"], y)
        local framePreview = CreateFrame("Frame", nil, pipsContent, BACKDROP_TEMPLATE)
        framePreview:SetSize(230, 118)
        framePreview:EnableMouse(false)
        StyleSettingsSurface(framePreview)
        local previewTitle = framePreview:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        previewTitle:SetPoint("TOP", framePreview, "TOP", 0, -9)
        previewTitle:SetText(L["PlayerPipFramePreview"])

        local previewStage = CreateFrame("Frame", nil, framePreview)
        previewStage:SetPoint("TOP", framePreview, "TOP", 0, -29)
        previewStage:EnableMouse(false)
        local manaBar = CreateFrame("Frame", nil, previewStage, BACKDROP_TEMPLATE)
        manaBar:SetHeight(10)
        manaBar:SetPoint("TOP", previewStage, "TOP")
        manaBar:EnableMouse(false)
        StyleSettingsSurface(manaBar)
        manaBar:SetBackdropColor(0.07, 0.18, 0.40, 1)
        manaBar:SetBackdropBorderColor(0.60, 0.42, 0.23, 1)
        local manaFill = manaBar:CreateTexture(nil, "ARTWORK")
        manaFill:SetPoint("TOPLEFT", manaBar, "TOPLEFT", 1, -1)
        manaFill:SetHeight(8)
        manaFill:SetAtlas("UI-HUD-UnitFrame-Player-PortraitOn-Bar-Mana")

        local sample = CreateFrame("Frame", nil, previewStage)
        sample:SetPoint("TOP", manaBar, "BOTTOM", -1, 1)
        sample:EnableMouse(false)

        -- The socket shoulders sit behind the player frame's lower trim.
        -- Show just that part of the atlas at its original offset from mana.
        local trimClip = CreateFrame("Frame", nil, previewStage)
        trimClip:EnableMouse(false)
        trimClip:SetClipsChildren(true)
        trimClip:SetPoint("TOPLEFT", manaBar, "TOPLEFT", -6, 3)
        trimClip:SetPoint("BOTTOMRIGHT", manaBar, "BOTTOMRIGHT", 6, -8)
        trimClip:SetFrameLevel(sample:GetFrameLevel() + 4)
        trimClip:Hide()
        local trimFrame = CreateFrame("Frame", nil, trimClip)
        trimFrame:EnableMouse(false)
        local trimArt = trimFrame:CreateTexture(nil, "ARTWORK")
        trimArt:SetAllPoints()
        manaBar:SetFrameLevel(sample:GetFrameLevel() + 6)
        local display = iST:CreatePlayerPipDisplay(sample, sample)
        local function RefreshPlayerPipPreview()
            local liveMana = iST:GetPlayerManaAnchor()
            local manaWidth = iST:GetPlayerPipManaWidth(liveMana) or 106
            local width = iST:GetPlayerPipFrameWidth(manaWidth)
            local height = math.max(28, iST:GetPlayerPipSize() + 12)
            previewStage:SetSize(width, height + manaBar:GetHeight())
            previewStage:SetScale(math.min(1, (framePreview:GetWidth() - 24) / width))
            manaBar:SetWidth(manaWidth)
            manaFill:SetWidth(math.max(1, (manaWidth - 2) * 0.8))
            if not CombatLocked() then
                local ok, atlas, x, y, artWidth, artHeight = pcall(ReadPlayerManaTrim, liveMana)
                local showTrim = ok and atlas ~= nil
                if showTrim then
                    trimArt:SetAtlas(atlas)
                    trimFrame:SetSize(artWidth, artHeight)
                    trimFrame:ClearAllPoints()
                    trimFrame:SetPoint("BOTTOMLEFT", manaBar, "BOTTOMLEFT", x, y)
                end
                trimClip:SetShown(showTrim)
                manaBar:SetBackdropBorderColor(0.60, 0.42, 0.23, showTrim and 0 or 1)
            end
            sample.pipManaWidth = manaWidth
            sample:SetSize(width, height)
            sample:SetShown(iSTSettings.showPlayerWrathBubbles == true)
            if not sample:IsShown() then return end
            local source = iSTSettings.twistFromSeal
            local texture = iSTSettings.stackBubbleStyle == "SEAL_ICONS"
                and iST.BarFrame and iST.BarFrame.stackSealIcons[source] or nil
            local target = iST:GetTwistStackTarget(source)
            iST:RenderPlayerPips(display, sample, math.min(2, target), texture, target)
        end
        settingsFrame.RefreshPlayerPipPreview = RefreshPlayerPipPreview
        framePreview:SetScript("OnShow", RefreshPlayerPipPreview)
        RefreshPlayerPipPreview()

        local playerPipSizeSlider
        playerPipSizeSlider, y = CreateCustomSlider(pipsContent, L["PlayerPipSize"], y, 10, 50, 1,
            function() return iSTSettings.playerPipSize end,
            function(value)
                iSTSettings.playerPipSize = value
                iST:ApplyWrathCircleSize()
                iST:UpdatePlayerWrathBubbles(GetTime())
                RefreshPlayerPipPreview()
            end,
            function(value) return value .. "px" end)
        local playerPipsBlocked = RequireOption("showPlayerWrathBubbles", "ShowPlayerWrathBubbles", true)
        DependsOn(playerPipSizeSlider, playerPipsBlocked)

        local playerFrameCheckbox
        playerFrameCheckbox, y = CreateSettingsCheckbox(pipsContent,
            L["ShowPlayerPipFrame"], L["ShowPlayerPipFrameDesc"], y,
            function() return iSTSettings.showPlayerPipFrame end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.showPlayerPipFrame = value
                iST:UpdateWrathDisplay()
                RefreshPlayerPipPreview()
            end, 20)
        DependsOn(playerFrameCheckbox, playerPipsBlocked)
        framePreview:SetPoint("TOPRIGHT", pipsContent, "TOPRIGHT", -20, y)
        local previewBottom = y - framePreview:GetHeight()
        local playerFrameStyle
        playerFrameStyle, y = CreateSettingsDropdown(pipsContent, L["PlayerPipFrameStyle"], y, 250,
            function() return {
                { value = "GOLD", text = L["PlayerPipFrameGold"] },
                { value = "PORTRAIT", text = L["PlayerPipFramePortrait"] },
            } end,
            function() return iSTSettings.playerPipFrameStyle end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.playerPipFrameStyle = value
                iST:UpdateWrathDisplay()
                RefreshPlayerPipPreview()
            end, nil, nil, nil, 20, framePreview:GetWidth() + 32)
        local pipFrameBlocked = RequireOption("showPlayerPipFrame", "ShowPlayerPipFrame")
        DependsOn(playerFrameStyle, function(inCombat)
            return playerPipsBlocked(inCombat) or pipFrameBlocked()
        end)

        _, y = CreateSectionHeader(pipsContent, L["SectionSharedPipStyle"], math.min(y, previewBottom - 8))
        local stackStyleDropdown
        stackStyleDropdown, y = CreateSettingsDropdown(pipsContent, L["StackBubbleStyle"], y, 250,
            function() return {
                { value = "SEAL_ICONS", text = L["StackBubbleSealIcons"] },
                { value = "CIRCLES", text = L["StackBubbleCircles"] },
            } end,
            function() return iSTSettings.stackBubbleStyle end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.stackBubbleStyle = value
                iST:UpdateSealTimer()
                iST:UpdateWrathDisplay()
                iST:UpdatePlayerWrathBubbles(GetTime())
                settingsFrame.UpdatePreviewLayout()
            end)
        DependsOn(stackStyleDropdown, function(inCombat)
            return CombatReason(inCombat) or (not (iSTSettings.showStackCircles or iSTSettings.showPlayerWrathBubbles)
                and L["SettingsEnableEither"]:format(L["WrathCueCircles"], L["ShowPlayerWrathBubbles"]) or nil)
        end)

        pipsContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        y = AddIndicator(sideLinesContent, "showEchoSideLines", L["ShowEchoSideLines"], L["ShowEchoSideLinesDesc"], y)
        local sideLinesBlocked = RequireOption("showEchoSideLines", "ShowEchoSideLines", true)
        local sideLinePreview = CreateFrame("Frame", nil, sideLinesContent, BACKDROP_TEMPLATE)
        sideLinePreview:SetSize(124, 132)
        sideLinePreview:SetPoint("TOPRIGHT", sideLinesContent, "TOPRIGHT", -20, y)
        StyleSettingsSurface(sideLinePreview)
        sideLinePreview:EnableMouse(false)
        local sampleTitle = sideLinePreview:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        sampleTitle:SetPoint("TOP", sideLinePreview, "TOP", 0, -9)
        sampleTitle:SetText(L["EchoSideLineSample"])
        local refreshSideLinePreview = iST:CreateEchoSideLineSample(sideLinePreview)
        pages.stacks.container:HookScript("OnShow", refreshSideLinePreview)
        TrackSetupRefresh(refreshSideLinePreview)
        refreshSideLinePreview()
        local sideLinePreviewBottom = y - sideLinePreview:GetHeight()

        local sideLineStyle
        sideLineStyle, y = CreateSettingsDropdown(sideLinesContent, L["EchoSideLineStyle"], y, 250,
            function()
                return {
                    { value = "CRESCENT", text = L["EchoSideLineCrescent"] },
                    { value = "RUNIC", text = L["EchoSideLineRunic"] },
                    { value = "BLADE", text = L["EchoSideLineBlade"] },
                    { value = "STRAIGHT", text = L["EchoSideLineStraight"] },
                }
            end,
            function() return iSTSettings.echoSideLineStyle end,
            function(value)
                if sideLinesBlocked(CombatLocked()) then return end
                iSTSettings.echoSideLineStyle = value
                iST:UpdateWrathDisplay()
                refreshSideLinePreview()
            end, nil, nil, L["EchoSideLineStyleDesc"], nil, 156)
        DependsOn(sideLineStyle, sideLinesBlocked)

        y = math.min(y, sideLinePreviewBottom - 8)
        local sideLineHeight
        sideLineHeight, y = CreateCustomSlider(sideLinesContent, L["EchoSideLineHeight"], y, 60, 240, 1,
            function() return iSTSettings.echoSideLineHeight end,
            function(value)
                iSTSettings.echoSideLineHeight = value
                iST:UpdateWrathDisplay()
            end,
            function(value) return value .. "px" end)
        DependsOn(sideLineHeight, sideLinesBlocked)
        local spacingRange = iST.CONSTANTS.ECHO_SIDE_LINE_SPACING_RANGE
        local sideLineSpacing
        sideLineSpacing, y = CreateCustomSlider(sideLinesContent, L["EchoSideLineSpacing"], y,
            spacingRange[1], spacingRange[2], 2,
            function() return iSTSettings.echoSideLineSpacing end,
            function(value)
                if iST:SetEchoSideLineSpacing(value) then refreshSideLinePreview() end
            end,
            function(value) return value .. "px" end)
        DependsOn(sideLineSpacing, sideLinesBlocked)
        y = AddColorEditor(sideLinesContent, L["EchoSideLineColor"], y,
            function() return iSTSettings.echoSideLineColor end,
            function()
                iST:UpdateWrathDisplay()
                refreshSideLinePreview()
            end, nil, sideLinesBlocked)

        sideLinesContent:SetHeight(math.abs(y) + 10)
    end

    -- Swords around the swing bar and beside the player.
    do
        local y = -10
        y = AddIndicator(barSwordContent, "showStackSwordImages", L["WrathCueSwordImages"], L["WrathCueSwordImagesDesc"], y, true)
        local swordFrameDropdown
        swordFrameDropdown, y = CreateSettingsDropdown(barSwordContent, L["SwordFrameStyle"], y, 250,
            function() return iST:GetSwordStyleChoices(false) end,
            function() return iSTSettings.swordFrameStyle end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.swordFrameStyle = value
                iST:UpdateWrathDisplay()
                settingsFrame.UpdatePreviewLayout()
            end, nil, nil, L["SwordFrameStyleDesc"])
        local swordFrameBlocked = RequireOption("showStackSwordImages", "WrathCueSwordImages")
        local swingBarBlocked = RequireOption("showSwingBar", "ShowSwingBar", true)
        DependsOn(swordFrameDropdown, function(inCombat)
            return swingBarBlocked(inCombat) or swordFrameBlocked()
        end)

        barSwordContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -10
        y = AddIndicator(echoSwordContent, "showVerticalSword", L["ShowVerticalSword"], L["ShowVerticalSwordDesc"], y)
        local verticalSwordDropdown, verticalSwordSize
        local verticalSwordBlocked = RequireOption("showVerticalSword", "ShowVerticalSword", true)
        local swordVisibility
        swordVisibility, y = CreateSettingsDropdown(echoSwordContent, L["VerticalSwordVisibility"], y, 310,
            DisplayVisibilityOptions,
            function() return iSTSettings.verticalSwordVisibility end,
            function(value)
                if verticalSwordBlocked(CombatLocked()) then return end
                iSTSettings.verticalSwordVisibility = value
                iST:UpdateVerticalSword(iST.State.PreviewStacks)
            end, nil, nil, L["VerticalSwordVisibilityDesc"])
        DependsOn(swordVisibility, verticalSwordBlocked)
        local RefreshSwordPreview
        local swordOrientation
        swordOrientation, y = CreateSettingsDropdown(echoSwordContent, L["EchoSwordOrientation"], y, 310,
            function()
                return {
                    { value = "VERTICAL", text = L["EchoSwordVertical"] },
                    { value = "HORIZONTAL", text = L["EchoSwordHorizontal"] },
                }
            end,
            function() return iSTSettings.verticalSwordOrientation end,
            function(value)
                if verticalSwordBlocked(CombatLocked()) then return end
                iSTSettings.verticalSwordOrientation = value
                iST:UpdateWrathDisplay()
                RefreshSwordPreview()
            end, nil, nil, L["EchoSwordOrientationDesc"])
        DependsOn(swordOrientation, verticalSwordBlocked)
        do
            local modeDropdown
            modeDropdown, y = CreateSettingsDropdown(echoSwordContent, L["VerticalSwordMode"], y, 310,
                function()
                    return {
                        { value = "SHARED", text = L["VerticalSwordShared"] },
                        { value = "PER_SEAL", text = L["VerticalSwordPerSeal"] },
                    }
                end,
                function() return iSTSettings.verticalSwordMode end,
                function(value)
                    if verticalSwordBlocked(CombatLocked()) then return end
                    iSTSettings.verticalSwordMode = value
                    iST:UpdateWrathDisplay()
                    RefreshSwordPreview()
                end, nil, nil, L["VerticalSwordModeDesc"])
            DependsOn(modeDropdown, verticalSwordBlocked)
        end

        local preview = CreateFrame("Frame", nil, echoSwordContent, BACKDROP_TEMPLATE)
        local previewWidth = 192
        preview:SetSize(previewWidth, 154)
        preview:SetPoint("TOPRIGHT", echoSwordContent, "TOPRIGHT", -20, y)
        StyleSettingsSurface(preview)
        local previewTitle = preview:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        previewTitle:SetPoint("TOP", preview, "TOP", 0, -9)
        previewTitle:SetText(L["VerticalSwordPreview"])

        local firstSword = iST:CreateVerticalSwordArtwork(preview, preview)
        local secondSword = iST:CreateVerticalSwordArtwork(preview, preview)
        local firstSkull = iST:CreateVerticalSwordWarning(preview, firstSword)
        local secondSkull = iST:CreateVerticalSwordWarning(preview, secondSword)
        local firstHilt = iST:CreateVerticalSwordHiltGlow(preview, firstSword)
        local secondHilt = iST:CreateVerticalSwordHiltGlow(preview, secondSword)
        local pairPreviewStatus
        local firstSealLabel = preview:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        firstSealLabel:SetText(L["VerticalSwordPreviewSeal1"])
        local secondSealLabel = preview:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        secondSealLabel:SetText(L["VerticalSwordPreviewSeal2"])

        RefreshSwordPreview = function()
            local perSeal = iSTSettings.verticalSwordMode == "PER_SEAL"
            local firstSeal, secondSeal = iSTSettings.twistFromSeal, iSTSettings.twistIntoSeal
            local firstLayout = iST:GetVerticalSwordWarningLayout(firstSeal)
            local secondLayout = iST:GetVerticalSwordWarningLayout(secondSeal)
            local showBoth = perSeal or iSTSettings.showVerticalSwordSealGlow or firstLayout ~= nil
            local firstStatus = perSeal and pairPreviewStatus or "ACTIVE"
            local secondStatus = perSeal and pairPreviewStatus or "SWITCH"
            local horizontal = iSTSettings.verticalSwordOrientation == "HORIZONTAL"
            local length = horizontal and 100 or 108
            firstSword:ClearAllPoints()
            secondSword:ClearAllPoints()
            firstSealLabel:ClearAllPoints()
            secondSealLabel:ClearAllPoints()
            if horizontal and showBoth then
                firstSword:SetPoint("CENTER", preview, "CENTER", 31, 26)
                secondSword:SetPoint("CENTER", preview, "CENTER", 31, -32)
                firstSealLabel:SetPoint("LEFT", preview, "LEFT", 9, 26)
                secondSealLabel:SetPoint("LEFT", preview, "LEFT", 9, -32)
            else
                firstSword:SetPoint("CENTER", preview, "CENTER", showBoth and -46 or 0, -2)
                secondSword:SetPoint("CENTER", preview, "CENTER", 46, -2)
                firstSealLabel:SetPoint("BOTTOM", preview, "BOTTOM", -46, 7)
                secondSealLabel:SetPoint("BOTTOM", preview, "BOTTOM", 46, 7)
            end
            iST:RenderVerticalSword(firstSword, 3, firstSeal, length)
            if showBoth or secondSword:IsShown() then
                iST:RenderVerticalSword(secondSword, showBoth and 3 or 0, secondSeal, length)
            end
            iST:RenderVerticalSwordWarning(firstSkull, firstLayout, length, firstStatus, nil, firstSeal)
            iST:RenderVerticalSwordWarning(secondSkull, secondLayout, length, showBoth and secondStatus or nil, nil, secondSeal)
            iST:RenderVerticalSwordHiltGlow(firstHilt, iST:GetVerticalSwordHiltLayout(firstSeal), length, firstStatus, nil, firstSeal)
            iST:RenderVerticalSwordHiltGlow(secondHilt, iST:GetVerticalSwordHiltLayout(secondSeal),
                length, showBoth and secondStatus or nil, nil, secondSeal)
            secondSword:SetShown(showBoth)
            firstSealLabel:SetText(L[perSeal and "VerticalSwordPreviewSeal1"
                or firstLayout and "VerticalSwordAttackPhase" or "VerticalSwordBuildPhase"])
            secondSealLabel:SetText(L[perSeal and "VerticalSwordPreviewSeal2" or "VerticalSwordSwitchPhase"])
            firstSealLabel:SetShown(showBoth)
            secondSealLabel:SetShown(showBoth)
        end
        pages.swords.container:HookScript("OnShow", RefreshSwordPreview)
        RefreshSwordPreview()

        local rightInset = previewWidth + 32
        verticalSwordDropdown, y = CreateSettingsDropdown(echoSwordContent, L["VerticalSwordStyle"], y, 250,
            function() return iST:GetSwordStyleChoices(true) end,
            function() return iSTSettings.verticalSwordStyle end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.verticalSwordStyle = value
                iST:UpdateWrathDisplay()
                RefreshSwordPreview()
            end, nil, nil, L["VerticalSwordStyleDesc"], nil, rightInset)
        DependsOn(verticalSwordDropdown, verticalSwordBlocked)
        local function SecondStyleBlocked(inCombat)
            return verticalSwordBlocked(inCombat) or (iSTSettings.verticalSwordMode ~= "PER_SEAL"
                and L["SettingsChooseMode"]:format(L["VerticalSwordPerSeal"], L["VerticalSwordMode"]) or nil)
        end
        do
            local secondStyleDropdown
            secondStyleDropdown, y = CreateSettingsDropdown(echoSwordContent, L["VerticalSwordSecondStyle"], y, 250,
                function() return iST:GetSwordStyleChoices(true) end,
                function() return iSTSettings.verticalSwordSecondStyle end,
                function(value)
                    if SecondStyleBlocked(CombatLocked()) then return end
                    iSTSettings.verticalSwordSecondStyle = value
                    iST:UpdateWrathDisplay()
                    RefreshSwordPreview()
                end, nil, nil, L["VerticalSwordSecondStyleDesc"], 12, rightInset)
            DependsOn(secondStyleDropdown, SecondStyleBlocked)
        end
        local inactiveSwordBlocked = RequireOption("separateSwordPositions", "SeparateSwordPositions", true)
        local function AddSwordCheckbox(key, label, description, blocked)
            local checkbox
            checkbox, y = CreateSettingsCheckbox(echoSwordContent, L[label], L[description], y,
                function() return iSTSettings[key] end,
                function(value)
                    if blocked(CombatLocked()) then return end
                    iSTSettings[key] = value
                    iST:UpdateWrathDisplay()
                    iST:UpdateMoveOutlines()
                    RefreshSwordPreview()
                end)
            DependsOn(checkbox, blocked)
        end
        AddSwordCheckbox("separateSwordPositions", "SeparateSwordPositions", "SeparateSwordPositionsDesc", SecondStyleBlocked)
        AddSwordCheckbox("showInactiveSword", "ShowInactiveSword", "ShowInactiveSwordDesc", function(inCombat)
            return SecondStyleBlocked(inCombat) or inactiveSwordBlocked(inCombat)
        end)
        AddSwordCheckbox("verticalSwordFlip", "VerticalSwordFlip", "VerticalSwordFlipDesc", verticalSwordBlocked)
        AddSwordCheckbox("verticalSwordSecondFlip", "VerticalSwordSecondFlip", "VerticalSwordFlipDesc", SecondStyleBlocked)
        verticalSwordSize, y = CreateCustomSlider(echoSwordContent, L["VerticalSwordHeight"], y, 80, 280, 1,
            function() return iSTSettings.verticalSwordHeight end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.verticalSwordHeight = value
                iST:UpdateWrathDisplay()
            end,
            function(value) return value .. "px" end)
        DependsOn(verticalSwordSize, verticalSwordBlocked)
        local verticalSwordOpacitySlider
        verticalSwordOpacitySlider, y = CreateCustomSlider(echoSwordContent, L["VerticalSwordOpacity"], y, 0, 100, 1,
            function() return iSTSettings.verticalSwordOpacity end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.verticalSwordOpacity = value
                iST:UpdateVerticalSword(iST.State.PreviewStacks)
                RefreshSwordPreview()
            end,
            function(value) return value .. "%" end)
        DependsOn(verticalSwordOpacitySlider, verticalSwordBlocked)
        local function PhaseMarkerBlocked(inCombat)
            local reason = verticalSwordBlocked(inCombat)
            if reason then return reason end
            if not iST:GetVerticalSwordWarningLayout(iSTSettings.twistFromSeal, true)
                and not iST:GetVerticalSwordWarningLayout(iSTSettings.twistIntoSeal, true) then
                return L["VerticalSwordPhaseMarkerUnavailable"]
            end
        end
        local phaseMarker
        phaseMarker, y = CreateSettingsCheckbox(echoSwordContent, L["VerticalSwordPhaseMarker"],
            L["VerticalSwordPhaseMarkerDesc"], y,
            function() return iSTSettings.showVerticalSwordPhaseMarker end,
            function(value)
                if PhaseMarkerBlocked(CombatLocked()) then return end
                iSTSettings.showVerticalSwordPhaseMarker = value
                iST:UpdateVerticalSword(iST.State.PreviewStacks)
                RefreshSwordPreview()
            end)
        DependsOn(phaseMarker, PhaseMarkerBlocked)
        local hiltGlow
        hiltGlow, y = CreateSettingsCheckbox(echoSwordContent, L["VerticalSwordSealGlow"], L["VerticalSwordSealGlowDesc"], y,
            function() return iSTSettings.showVerticalSwordSealGlow end,
            function(value)
                if verticalSwordBlocked(CombatLocked()) then return end
                iSTSettings.showVerticalSwordSealGlow = value
                iST:UpdateVerticalSword(iST.State.PreviewStacks)
                RefreshSwordPreview()
            end)
        DependsOn(hiltGlow, verticalSwordBlocked)
        local function FadeGlowBlocked(inCombat)
            local reason = verticalSwordBlocked(inCombat)
            if reason then return reason end
            if not iSTSettings.showVerticalSwordSealGlow
                and not iST:GetVerticalSwordWarningLayout(iSTSettings.twistFromSeal)
                and not iST:GetVerticalSwordWarningLayout(iSTSettings.twistIntoSeal) then
                return L["VerticalSwordFadeGlowUnavailable"]
            end
        end
        local fadeGlow
        fadeGlow, y = CreateSettingsCheckbox(echoSwordContent, L["VerticalSwordFadeGlow"],
            L["VerticalSwordFadeGlowDesc"], y,
            function() return iSTSettings.fadeVerticalSwordGlow end,
            function(value)
                if FadeGlowBlocked(CombatLocked()) then return end
                iSTSettings.fadeVerticalSwordGlow = value
                iST:UpdateVerticalSword(iST.State.PreviewStacks)
                RefreshSwordPreview()
            end, 20)
        DependsOn(fadeGlow, FadeGlowBlocked)
        local glowRequired = RequireOption("showVerticalSwordSealGlow", "VerticalSwordSealGlow")
        local function HiltGlowBlocked(inCombat)
            return verticalSwordBlocked(inCombat) or glowRequired(inCombat)
        end
        local glowRange = iST.CONSTANTS.VERTICAL_SWORD_GLOW_SCALE_RANGE
        for _, option in ipairs({
            { key = "verticalSwordCorrectGlowScale", label = "VerticalSwordCorrectGlowSize", status = "ACTIVE" },
            { key = "verticalSwordWrongGlowScale", label = "VerticalSwordWrongGlowSize", status = "SWITCH" },
        }) do
            local key, status = option.key, option.status
            local slider
            slider, y = CreateCustomSlider(echoSwordContent, L[option.label], y, glowRange[1], glowRange[2], 5,
                function() return iSTSettings[key] end,
                function(value)
                    if HiltGlowBlocked(CombatLocked()) then return end
                    iSTSettings[key] = value
                    pairPreviewStatus = status
                    iST:UpdateVerticalSword(iST.State.PreviewStacks)
                    RefreshSwordPreview()
                end,
                function(value) return value .. "%" end)
            DependsOn(slider, HiltGlowBlocked)
        end

        echoSwordContent:SetHeight(math.abs(y) + 10)
    end

    -- The target nameplate's Echo pips.
    do
        local y = -10
        _, y = CreateSectionHeader(nameplateContent, L["SectionNameplateEcho"], y)
        local nameplateCheckbox
        nameplateCheckbox, y = CreateSettingsCheckbox(nameplateContent, L["ShowNameplateEcho"], L["ShowNameplateEchoDesc"], y,
            function() return iSTSettings.showNameplateEcho end,
            function(v) iSTSettings.showNameplateEcho = v; iST:UpdateNameplateEchoDisplay() end)
        DependsOn(nameplateCheckbox, CombatReason)
        local nameplateBlocked = RequireOption("showNameplateEcho", "ShowNameplateEcho", true)
        local nameplateTimer
        nameplateTimer, y = CreateSettingsCheckbox(nameplateContent, L["ShowNameplateEchoTimer"], L["ShowNameplateEchoTimerDesc"], y,
            function() return iSTSettings.showNameplateEchoTimer end,
            function(value)
                if nameplateBlocked(CombatLocked()) then return end
                iSTSettings.showNameplateEchoTimer = value
                iST:UpdateNameplateEchoDisplay()
            end)
        DependsOn(nameplateTimer, nameplateBlocked)

        local nameplateStyleDropdown
        nameplateStyleDropdown, y = CreateSettingsDropdown(nameplateContent, L["NameplateEchoStyle"], y, 250,
            function() return {
                { value = "DOTS", text = L["NameplateEchoDots"] },
                { value = "SEAL_ICONS", text = L["NameplateEchoSealIcons"] },
            } end,
            function() return iSTSettings.nameplateEchoStyle end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.nameplateEchoStyle = value
                iST:UpdateNameplateEchoDisplay()
            end)
        DependsOn(nameplateStyleDropdown, nameplateBlocked)
        local nameplateScaleSlider
        nameplateScaleSlider, y = CreateCustomSlider(nameplateContent, L["NameplateEchoScale"], y, 0.5, 2, 0.05,
            function() return iSTSettings.nameplateEchoScale end,
            function(v) iSTSettings.nameplateEchoScale = v; iST:UpdateNameplateEchoDisplay() end,
            function(v) return string.format("%.2fx", v) end)
        DependsOn(nameplateScaleSlider, nameplateBlocked)
        local nameplatePipSlider
        nameplatePipSlider, y = CreateCustomSlider(nameplateContent, L["NameplateEchoPipSize"], y, 10, 40, 1,
            function() return iSTSettings.nameplateEchoPipSize or 18 end,
            function(v) iSTSettings.nameplateEchoPipSize = v; iST:UpdateNameplateEchoDisplay() end,
            function(v) return v .. "px" end)
        DependsOn(nameplatePipSlider, nameplateBlocked)
        local nameplateOffsetSlider
        local offsetRange = iST.CONSTANTS.NAMEPLATE_ECHO_OFFSET_RANGE
        nameplateOffsetSlider, y = CreateCustomSlider(nameplateContent, L["NameplateEchoOffset"], y,
            offsetRange[1], offsetRange[2], 1,
            function() return iSTSettings.nameplateEchoOffsetY end,
            function(v) iSTSettings.nameplateEchoOffsetY = v; iST:UpdateNameplateEchoDisplay() end,
            function(v) return v .. "px" end)
        DependsOn(nameplateOffsetSlider, nameplateBlocked)
        local nameplateGlowCheckbox
        nameplateGlowCheckbox, y = CreateSettingsCheckbox(nameplateContent, L["NameplateEchoGlow"], nil, y,
            function() return iSTSettings.nameplateEchoGlow end,
            function(v) iSTSettings.nameplateEchoGlow = v; iST:UpdateNameplateEchoDisplay() end)
        DependsOn(nameplateGlowCheckbox, nameplateBlocked)

        y = AddColorEditor(nameplateContent, L["ColorNameplateEcho"], y,
            function() return iSTSettings.nameplateEchoColor end,
            function() iST:UpdateNameplateEchoDisplay() end, nil,
            nameplateBlocked)
        nameplateContent:SetHeight(math.abs(y) + 10)
    end

    -- The two center-screen messages and their appearance.
    do
        local y = -10
        _, y = CreateSectionHeader(messagesContent, L["SectionCenterCue"], y)
        local centerCheckbox
        centerCheckbox, y = CreateSettingsCheckbox(messagesContent,
            L["CenterSwitchText"], L["CenterSwitchTextDesc"], y,
            function() return iSTSettings.showCenterSwitchText end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.showCenterSwitchText = value
                if iST.State.EditMode then iST:SetCenterSwitchMoveMode(value) end
                iST:UpdateCenterSwitchText()
            end)
        DependsOn(centerCheckbox, CombatReason)
        local messagesBlocked = RequireOption("showCenterSwitchText", "CenterSwitchText", true)
        local function SwitchBlocked(inCombat)
            return messagesBlocked(inCombat)
                or (iSTSettings.centerSwitchMode == "ATTACK" and L["SettingsSwitchModeBlocked"] or nil)
        end
        local function AttackBlocked(inCombat)
            return messagesBlocked(inCombat)
                or (iSTSettings.centerSwitchMode == "SWITCH" and L["SettingsAttackModeBlocked"] or nil)
        end

        local centerModeDropdown
        centerModeDropdown, y = CreateSettingsDropdown(messagesContent, L["CenterSwitchMode"], y, 250,
            function() return {
                { value = "BOTH", text = L["CenterModeBoth"] },
                { value = "SWITCH", text = L["CenterModeSwitch"] },
                { value = "ATTACK", text = L["CenterModeAttack"] },
            } end,
            function() return iSTSettings.centerSwitchMode end,
            function(value)
                if CombatLocked() then return end
                iSTSettings.centerSwitchMode = value
                iST:UpdateCenterSwitchText()
            end)
        DependsOn(centerModeDropdown, messagesBlocked)

        local customPopup = CreateFrame("Frame", nil, settingsFrame, BACKDROP_TEMPLATE)
        TrackSetupRefresh(function() customPopup:Hide() end)
        customPopup:SetSize(350, 140)
        customPopup:SetPoint("CENTER", settingsFrame, "CENTER")
        customPopup:SetFrameStrata("DIALOG")
        customPopup:EnableMouse(true)
        StyleSettingsSurface(customPopup)
        customPopup:Hide()
        settingsFrame.CustomCuePopup = customPopup
        local customHeader = CreateSettingsHeader(customPopup, 36)
        local customTitle = customHeader:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        customTitle:SetPoint("LEFT", 15, 0)
        local customBox = CreateFrame("EditBox", nil, customPopup, BACKDROP_TEMPLATE)
        customBox:SetSize(318, 28)
        customBox:SetPoint("TOPLEFT", customPopup, "TOPLEFT", 16, -42)
        StyleSettingsSurface(customBox)
        customBox:SetFontObject(ChatFontNormal)
        customBox:SetTextInsets(8, 8, 0, 0)
        customBox:SetMaxLetters(60)
        customBox:SetAutoFocus(false)
        customPopup:HookScript("OnHide", function() customBox:ClearFocus() end)
        local function SaveCustomCue()
            if CombatLocked() then customPopup:Hide() return end
            local value = customBox:GetText():match("^%s*(.-)%s*$")
            if value == "" then value = customPopup.fallback end
            iSTSettings[customPopup.key] = value
            iSTSettings[customPopup.customKey] = value
            customPopup:Hide()
            customBox:ClearFocus()
            customPopup.dropdown:Refresh()
            iST:UpdateCenterSwitchText()
        end
        customBox:SetScript("OnEnterPressed", SaveCustomCue)
        customBox:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            customPopup:Hide()
        end)
        CreateSettingsButtonAt(customPopup, L["SaveCustomMessage"], 130, 16, -91, SaveCustomCue)
        CreateSettingsButtonAt(customPopup, L["CancelCustomMessage"], 130, 164, -91,
            function() customBox:ClearFocus(); customPopup:Hide() end)
        settingsFrame:HookScript("OnHide", function() customPopup:Hide() end)

        local function AddCueTextPicker(label, key, customKey, fallback, presets, description)
            local dropdown
            local function IsPreset(value)
                for _, preset in ipairs(presets) do
                    if value == preset then return true end
                end
                return false
            end
            dropdown, y = CreateSettingsDropdown(messagesContent, label, y, 250,
                function()
                    local options = {}
                    for _, preset in ipairs(presets) do
                        options[#options + 1] = { value = preset, text = iST:GetCenterCueText(preset) }
                    end
                    options[#options + 1] = { value = "CUSTOM", text = L["CustomMessage"] }
                    return options
                end,
                function()
                    local value = iSTSettings[key] or fallback
                    return IsPreset(value) and value or "CUSTOM"
                end,
                function(value)
                    if CombatLocked() then return end
                    if value == "CUSTOM" then
                        customPopup.key, customPopup.customKey = key, customKey
                        customPopup.fallback, customPopup.dropdown = fallback, dropdown
                        customTitle:SetText(label)
                        local text = iSTSettings[customKey] or iSTSettings[key] or fallback
                        customBox:SetText(iST:GetCenterCueText(text))
                        customPopup:Show()
                        customBox:SetFocus()
                    else
                        iSTSettings[key] = value
                        iST:UpdateCenterSwitchText()
                    end
                end, nil, nil, description)
            return dropdown
        end
        _, y = CreateSectionHeader(messagesContent, L["SectionSwitchMessage"], y)
        local switchTextDropdown = AddCueTextPicker(L["CenterSwitchPhrase"], "centerSwitchText", "centerSwitchCustomText",
            "Switch now", { "Switch now", "Unleash!", "Echoes ready" }, L["CenterSwitchPhraseDesc"])
        DependsOn(switchTextDropdown, SwitchBlocked)
        y = AddColorEditor(messagesContent, L["ColorSwitchMessage"], y,
            function() return iSTSettings.centerSwitchColor end,
            function() iST:UpdateCenterSwitchText() end, nil,
            SwitchBlocked)
        _, y = CreateSectionHeader(messagesContent, L["SectionAttackMessage"], y)
        local attackTextDropdown = AddCueTextPicker(L["CenterAttackPhrase"], "centerAttackText", "centerAttackCustomText",
            "Attack now", { "Attack now", "Unleash now", "Strike now" }, L["CenterAttackPhraseDesc"])
        DependsOn(attackTextDropdown, AttackBlocked)

        y = AddColorEditor(messagesContent, L["ColorAttackMessage"], y,
            function() return iSTSettings.centerAttackColor end,
            function() iST:UpdateCenterSwitchText() end, nil,
            AttackBlocked)
        local moveButton
        moveButton, y = CreateSettingsButton(messagesContent,
            L["MoveCenterSwitchText"], 170, y, function()
                if CombatLocked() then return end
                local moving = not (iST.CenterSwitchFrame and iST.CenterSwitchFrame.moving)
                if moving then
                    iST:SetCenterSwitchMoveMode(true)
                else
                    iST:SetCenterSwitchMoveMode(false)
                    iST:SetBarLocked(true)
                end
                local active = iST.CenterSwitchFrame and iST.CenterSwitchFrame.moving
                moveButton:SetText(active and L["DoneMovingCenterSwitchText"] or L["MoveCenterSwitchText"])
            end)
        settingsFrame.centerMoveButton = moveButton
        DependsOn(moveButton, messagesBlocked)
        settingsFrame:HookScript("OnHide", function()
            if not iST.State.EditMode and iST.CenterSwitchFrame and iST.CenterSwitchFrame.moving then
                iST:SetCenterSwitchMoveMode(false)
                moveButton:SetText(L["MoveCenterSwitchText"])
            end
        end)

        messagesContent:SetHeight(math.abs(y) + 10)
    end

    -- Reminders have their own position and do not depend on the swing bar being visible.
    do
        local visibilityOptions = {
            { "hideOnFishingPole", "ReminderHideOnFishingPole" },
            { "hideOnTaxi", "ReminderHideOnTaxi" },
            { "hideWhileDead", "ReminderHideWhileDead" },
            { "hideInCapitals", "ReminderHideInCapitals" },
        }
        local warningOff = L["SettingsReminderNeedsWarningTime"]:format(L["ReminderThreshold"])
        local genericY = -10
        local genericKinds = {}
        for reminderIndex, kind in ipairs(iST.ReminderKinds) do
            local labels = genericReminderLabels[kind]
            if labels then
                genericKinds[#genericKinds + 1] = kind
                local settings = iSTSettings.reminders[kind]
                _, genericY = CreateSettingsCheckbox(genericRemindersContent, L[labels[1]], L[labels[2]], genericY,
                    function() return settings.enabled end,
                    function(value) settings.enabled = value; iST:ApplyReminderSettings() end)
            end
        end
        genericY = genericY - 12
        _, genericY = CreateSectionHeader(genericRemindersContent, L["SectionGenericReminderDisplay"], genericY)
        local function GenericReminderBlocked()
            if not iST:HasEnabledGenericReminder() then return L["SettingsEnableGenericReminder"] end
        end
        local function SharedTimeBlocked()
            local food, awareness = iSTSettings.reminders.WELL_FED, iSTSettings.reminders.AWARENESS
            if iSTSettings.reminders.WELL_RESTED.enabled and iST:CanUseWellRestedReminder() then return end
            if not food.enabled and not awareness.enabled then return L["SettingsEnableGenericReminder"] end
            if not ((food.enabled and food.warningSeconds > 0) or (awareness.enabled and awareness.warningSeconds > 0)) then
                return warningOff
            end
        end
        local function AddSharedCheckbox(key, labelKey, kinds, desc, blocked)
            local label = L[labelKey]
            local initial = iSTSettings.reminders[kinds[1]][key]
            local mixed = false
            for _, kind in ipairs(kinds) do
                if iSTSettings.reminders[kind][key] ~= initial then mixed = true; break end
            end
            local checkbox
            checkbox, genericY = CreateSettingsCheckbox(genericRemindersContent, label, desc or L[labelKey .. "Desc"],
                genericY, function() return not mixed and initial end,
                function(value)
                    for _, kind in ipairs(kinds) do iSTSettings.reminders[kind][key] = value end
                    checkbox.Text:SetText(label)
                    iST:ApplyReminderSettings()
                end)
            if mixed then checkbox.Text:SetText(L["ReminderMixedSetting"]:format(label)) end
            DependsOn(checkbox, blocked or GenericReminderBlocked)
        end
        AddSharedCheckbox("showIcon", "ReminderShowIcon", genericKinds)
        AddSharedCheckbox("showTime", "ReminderShowTime", genericKinds, L["GenericReminderShowTimeDesc"], SharedTimeBlocked)
        AddSharedCheckbox("hideInCombat", "ReminderHideInCombat", genericKinds)
        AddSharedCheckbox("hideInBattlegrounds", "ReminderHideInBattlegrounds", genericKinds)
        for _, option in ipairs(visibilityOptions) do AddSharedCheckbox(option[1], option[2], genericKinds) end
        genericY = genericY - 12

        for reminderIndex, kind in ipairs(iST.ReminderKinds) do
            local generic = genericReminderLabels[kind]
            local remindersContent, y = reminderContents[kind], generic and genericY or -10
            local reminderKind = kind
            local function CurrentSettings() return iSTSettings.reminders[reminderKind] end
            local ability = iST.AbilityReminders[kind]
            local timed = kind ~= "AURA" and kind ~= "WELL_RESTED" and not ability
            local enableLabel = ability and L["AbilityDisplayEnable"]:format(iST:GetReminderTitle(kind))
                or L[generic and generic[1] or "ReminderEnable"]
            local reminderOff = L["SettingsEnableOption"]:format(enableLabel)
            local function ReminderBlocked()
                if not CurrentSettings().enabled then return reminderOff end
            end
            local function AbilityVisibilityBlocked()
                if ability and CurrentSettings().glowActionButton then return end
                return ReminderBlocked()
            end
            local function set(key, value)
                CurrentSettings()[key] = value
                iST:ApplyReminderSettings()
            end
            local function AddScaleAndPosition()
                y = y - 6
                local scaleLabel = L[ability and "AbilityDisplayScale" or "ReminderScale"]
                local scaleSlider
                scaleSlider, y = CreateCustomSlider(remindersContent, scaleLabel, y, 0.5, 3, 0.05,
                    function() return CurrentSettings().scale end, function(value) set("scale", value) end,
                    function(value) return string.format("%.2fx", value) end)
                DependsOn(scaleSlider, ReminderBlocked)
                local previewLabel = L[ability and "AbilityDisplayPreview" or "ReminderPreviewMove"]
                DependsOn(CreateSettingsButtonAt(remindersContent, previewLabel, 180, 20, y,
                    function() iST:PreviewReminder(reminderKind) end), function()
                        return ReminderBlocked()
                            or ((kind == "HOLY_SHIELD" or kind == "OATH" or (ability and ability.passiveAura))
                                and not iST:IsReminderEnabled(reminderKind)
                                and L[kind == "OATH" and "AbilityDisplayRequiresOath"
                                    or ability and ability.passiveAura and "AbilityDisplayRequiresReckoning" or "AbilityDisplayRequiresHolyShield"] or nil)
                    end)
                DependsOn(CreateSettingsButtonAt(remindersContent, L["ResetPosition"], 160, 210, y,
                    function() iST:ResetReminderPosition(reminderKind) end), ReminderBlocked)
            end
            if not ability then
                _, y = CreateSectionHeader(remindersContent, iST:GetReminderTitle(kind), y)
                y = y - 6
            end
            if not generic then
                local description = kind == "OATH" and L["ReminderOathDesc"] or ability and iST:GetAbilityReminderDescription(kind)
                _, y = CreateSettingsCheckbox(remindersContent, enableLabel, description, y,
                    function() return CurrentSettings().enabled end,
                    function(value)
                        if ability then
                            CurrentSettings().enabled = value
                            iST:UpdateReminders()
                            iST:UpdateMoveOutlines()
                        else
                            set("enabled", value)
                        end
                    end)
            end
            if ability then
                local style
                style, y = CreateSettingsDropdown(remindersContent, L["AbilityDisplayStyle"], y, 250,
                    function() return {
                        { value = "BOTH", text = L["AbilityDisplayIconAndText"] },
                        { value = "ICON", text = L["AbilityDisplayIconOnly"] },
                        { value = "TEXT", text = L["AbilityDisplayTextOnly"] },
                    } end,
                    function()
                        local settings = CurrentSettings()
                        if settings.showIcon and settings.showText then return "BOTH" end
                        return settings.showIcon and "ICON" or "TEXT"
                    end,
                    function(value)
                        if CombatLocked() then return end
                        local settings = CurrentSettings()
                        settings.showIcon, settings.showText = value ~= "TEXT", value ~= "ICON"
                        iST:ApplyReminderSettings()
                    end,
                    nil, nil, L[ability.passiveAura and "AbilityDisplayReckoningStyleDesc" or "AbilityDisplayStyleDesc"])
                DependsOn(style, function(inCombat) return CombatReason(inCombat) or ReminderBlocked() end)
                if ability.selfHeal then
                    local threshold
                    threshold, y = CreateCustomSlider(remindersContent, L["SelfHealThreshold"], y, 10, 95, 5,
                        function() return CurrentSettings().healthThreshold end,
                        function(value) set("healthThreshold", value) end,
                        function(value) return value .. "%" end)
                    DependsOn(threshold, AbilityVisibilityBlocked)
                end
                local iconGlow, buttonGlow
                iconGlow, y = CreateSettingsCheckbox(remindersContent, L["AbilityDisplayGlowIcon"],
                    L["AbilityDisplayGlowIconDesc"], y,
                    function() return CurrentSettings().glowReminder end,
                    function(value)
                        if not CombatLocked() then set("glowReminder", value) end
                    end)
                DependsOn(iconGlow, function(inCombat)
                    return CombatReason(inCombat) or ReminderBlocked()
                        or (not CurrentSettings().showIcon and L["AbilityDisplayGlowNeedsIcon"] or nil)
                end)
                if not ability.passiveAura then
                    buttonGlow, y = CreateSettingsCheckbox(remindersContent, L["AbilityDisplayGlowButton"],
                        L["AbilityDisplayGlowButtonDesc"], y,
                        function() return CurrentSettings().glowActionButton end,
                        function(value)
                            if not CombatLocked() then set("glowActionButton", value) end
                        end)
                    DependsOn(buttonGlow, CombatReason)
                    local cooldown
                    cooldown, y = CreateSettingsDropdown(remindersContent, L["AbilityDisplayCooldown"], y, 250,
                        function() return {
                            { value = "HIDE", text = L["AbilityDisplayCooldownHide"] },
                            { value = "TIMER", text = L["AbilityDisplayCooldownTimer"] },
                            { value = "GRAY_TIMER", text = L["AbilityDisplayCooldownGrayTimer"] },
                            { value = "GRAY", text = L["AbilityDisplayCooldownGray"] },
                        } end,
                        function() return CurrentSettings().cooldownMode end,
                        function(value)
                            if not CombatLocked() then set("cooldownMode", value) end
                        end,
                        nil, nil, L["AbilityDisplayCooldownDesc"])
                    DependsOn(cooldown, function(inCombat) return CombatReason(inCombat) or ReminderBlocked() end)
                end
                if ability.maxCharges and not ability.passiveAura then
                    local arcs
                    local function ArcSideBlocked(inCombat)
                        return CombatReason(inCombat) or ReminderBlocked()
                    end
                    local function ArcsBlocked(inCombat)
                        return ArcSideBlocked(inCombat)
                            or (not CurrentSettings().showChargeLines and L["AbilityDisplayChargeArcsDisabled"] or nil)
                    end
                    arcs, y = CreateSettingsDropdown(remindersContent, L["AbilityDisplayChargeArcs"], y, 250,
                        function() return {
                            { value = "OFF", text = L["AbilityDisplayChargeArcsOff"] },
                            { value = "LEFT", text = L["AbilityDisplayChargeArcsLeft"] },
                            { value = "RIGHT", text = L["AbilityDisplayChargeArcsRight"] },
                            { value = "BOTH", text = L["AbilityDisplayChargeArcsBoth"] },
                        } end,
                        function()
                            local current = CurrentSettings()
                            return current.showChargeLines and current.chargeArcSide or "OFF"
                        end,
                        function(value)
                            if ArcSideBlocked(CombatLocked()) then return end
                            local current = CurrentSettings()
                            current.showChargeLines = value ~= "OFF"
                            if current.showChargeLines then current.chargeArcSide = value end
                            iST:ApplyReminderSettings()
                            iST:UpdateMoveOutlines()
                        end,
                        nil, nil, L["AbilityDisplayChargeArcsDesc"])
                    DependsOn(arcs, ArcSideBlocked)
                    local sizeSlider
                    sizeSlider, y = CreateCustomSlider(remindersContent, L["AbilityDisplayChargeArcSize"], y, 0.5, 1.5, 0.05,
                        function() return CurrentSettings().chargeArcScale end,
                        function(value)
                            if ArcsBlocked(CombatLocked()) then return end
                            CurrentSettings().chargeArcScale = value
                            iST:UpdateReminders()
                        end,
                        function(value) return ("%d%%"):format(math.floor(value * 100 + 0.5)) end)
                    DependsOn(sizeSlider, ArcsBlocked)
                    y = AddColorEditor(remindersContent, L["AbilityDisplayChargeArcColor"], y,
                        function() return CurrentSettings().chargeArcColor end,
                        function() iST:UpdateReminders() end, nil, ArcsBlocked)
                    DependsOn(CreateSettingsButtonAt(remindersContent, L["AbilityDisplayMoveChargeArcs"], 180, 20, y,
                        function()
                            if ArcsBlocked(CombatLocked()) or not iST:IsReminderEnabled(reminderKind) then return end
                            iST:SetBarLocked(false)
                            if iST:IsLayoutUnlocked() then settingsFrame:Hide() end
                        end), function(inCombat)
                            return ArcsBlocked(inCombat)
                                or (not iST:IsReminderEnabled(reminderKind) and L["AbilityDisplayRequiresHolyShield"] or nil)
                        end)
                    DependsOn(CreateSettingsButtonAt(remindersContent, L["AbilityDisplayResetChargeArcs"], 180, 210, y,
                        function()
                            if not ArcsBlocked(CombatLocked()) then iST:ResetHolyShieldChargeArcPositions() end
                        end), ArcsBlocked)
                    y = y - 42
                end
                AddScaleAndPosition()
                y = y - 42
            end
            if CurrentSettings().spell then
                local spellDropdown
                local label = kind == "BLESSING" and L["ReminderChooseBlessing"] or L["ReminderChooseAura"]
                spellDropdown, y = CreateSettingsDropdown(remindersContent, label, y, 300,
                    function() return iST:GetReminderSpellOptions(reminderKind) end,
                    function() return CurrentSettings().spell end, function(value) set("spell", value) end)
                DependsOn(spellDropdown, ReminderBlocked)
            end
            if timed then
                y = y - 6
                local thresholdSlider
                thresholdSlider, y = CreateCustomSlider(remindersContent, L["ReminderThreshold"], y,
                    0, kind == "SEAL" and 30 or 600, kind == "SEAL" and 1 or 5,
                    function() return CurrentSettings().warningSeconds end, function(value) set("warningSeconds", value) end,
                    function(value) return value == 0 and L["ReminderMissingOnly"] or string.format(L["ReminderSeconds"], value) end)
                DependsOn(thresholdSlider, ReminderBlocked)
            end
            if not generic then
                _, y = CreateSectionHeader(remindersContent, L["SectionReminderVisibility"], y)
            end
            local mountedCheckbox
            mountedCheckbox, y = CreateSettingsCheckbox(remindersContent, L["HideWhileMounted"],
                L["ReminderHideWhileMountedDesc"], y,
                function() return CurrentSettings().hideWhileMounted end,
                function(value) set("hideWhileMounted", value) end)
            DependsOn(mountedCheckbox, AbilityVisibilityBlocked)
            if not generic then
                local battlegroundCheckbox
                battlegroundCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderHideInBattlegrounds"],
                    L["ReminderHideInBattlegroundsDesc"], y,
                    function() return CurrentSettings().hideInBattlegrounds end,
                    function(value) set("hideInBattlegrounds", value) end)
                DependsOn(battlegroundCheckbox, AbilityVisibilityBlocked)
                if kind == "FURY" then
                    local protCheckbox
                    protCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderProtOnly"], L["ReminderProtOnlyDesc"], y,
                        function() return CurrentSettings().protOnly end, function(value) set("protOnly", value) end)
                    DependsOn(protCheckbox, ReminderBlocked)
                    local dungeonCheckbox
                    dungeonCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderDungeonsOnly"], L["ReminderDungeonsOnlyDesc"], y,
                        function() return CurrentSettings().dungeonsOnly end, function(value) set("dungeonsOnly", value) end)
                    DependsOn(dungeonCheckbox, ReminderBlocked)
                    local partyCheckbox
                    partyCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderPartyOnly"], L["ReminderPartyOnlyDesc"], y,
                        function() return CurrentSettings().partyOnly end, function(value) set("partyOnly", value) end)
                    DependsOn(partyCheckbox, ReminderBlocked)
                else
                    local combatCheckbox
                    local description = ability and L["AbilityDisplayOnlyInCombatDesc"]
                    combatCheckbox, y = CreateSettingsCheckbox(remindersContent, L["OnlyInCombat"], description, y,
                        function() return CurrentSettings().onlyInCombat end, function(value) set("onlyInCombat", value) end)
                    DependsOn(combatCheckbox, AbilityVisibilityBlocked)
                end
                if kind == "HAMMER" then
                    local blizzardCheckbox
                    blizzardCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderHideBlizzardHammerAlert"],
                        L["ReminderHideBlizzardHammerAlertDesc"], y,
                        function() return CurrentSettings().hideBlizzardAlert end,
                        function(value) set("hideBlizzardAlert", value) end)
                    DependsOn(blizzardCheckbox, ReminderBlocked)
                    local retCheckbox
                    retCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderRetOnly"], L["ReminderRetOnlyDesc"], y,
                        function() return CurrentSettings().retOnly end, function(value) set("retOnly", value) end)
                    DependsOn(retCheckbox, AbilityVisibilityBlocked)
                end
                if kind == "SEAL" then
                    local idleCheckbox
                    idleCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderHideAfterIdle"], L["ReminderHideAfterIdleDesc"], y,
                        function() return CurrentSettings().hideAfterIdle end, function(value) set("hideAfterIdle", value) end)
                    DependsOn(idleCheckbox, ReminderBlocked)
                end
                if not ability then
                    for _, option in ipairs(visibilityOptions) do
                        local key, label = option[1], option[2]
                        local checkbox
                        checkbox, y = CreateSettingsCheckbox(remindersContent, L[label], L[label .. "Desc"], y,
                            function() return CurrentSettings()[key] end, function(value) set(key, value) end)
                        DependsOn(checkbox, ReminderBlocked)
                    end
                    _, y = CreateSectionHeader(remindersContent, L["SectionReminderAppearance"], y)
                    local iconCheckbox
                    iconCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderShowIcon"], nil, y,
                        function() return CurrentSettings().showIcon end, function(value) set("showIcon", value) end)
                    DependsOn(iconCheckbox, ReminderBlocked)
                end
                if timed then
                    local timeCheckbox
                    timeCheckbox, y = CreateSettingsCheckbox(remindersContent, L["ReminderShowTime"], nil, y,
                        function() return CurrentSettings().showTime end, function(value) set("showTime", value) end)
                    DependsOn(timeCheckbox, function()
                        return ReminderBlocked() or (CurrentSettings().warningSeconds <= 0 and warningOff or nil)
                    end)
                end
            end
            if not ability then AddScaleAndPosition() end
            remindersContent:SetHeight(math.abs(y) + (ability and 10 or 60))
            if generic then genericY = y - 56 end
        end
    end

    -- Keep every sound trigger and selection together.
    do
        local y = -10
        _, y = CreateSectionHeader(echoSoundsContent, L["EchoSounds"], y)
        for _, option in ipairs(iST.EchoSoundOptions) do
            local cue = option
            local function EchoSoundBlocked(inCombat)
                return CombatReason(inCombat) or (not iST:IsEchoSoundSupported(cue.event) and L["EchoSoundUnavailable"] or nil)
            end
            local checkbox
            checkbox, y = CreateSettingsCheckbox(echoSoundsContent, L[cue.label], L[cue.label .. "Desc"], y,
                function() return iSTSettings[cue.enabled] end,
                function(value)
                    iSTSettings[cue.enabled] = value
                    iST:SyncEchoSounds()
                end)
            DependsOn(checkbox, EchoSoundBlocked)
            local dropdown
            dropdown, y = CreateSettingsDropdown(echoSoundsContent, L["SoundChoice"], y, 370,
                function() return iST:GetEchoSoundOptions(iSTSettings[cue.choice]) end,
                function() return iSTSettings[cue.choice] end,
                function(value)
                    iSTSettings[cue.choice] = value
                    iST:SyncEchoSounds()
                end, 8, function(value) iST:TestCueSound(value) end)
            DependsOn(dropdown, function(inCombat)
                return EchoSoundBlocked(inCombat) or (not iSTSettings[cue.enabled] and L["SettingsEnableOption"]:format(L[cue.label]) or nil)
            end)
        end
        echoSoundsContent:SetHeight(math.abs(y) + 10)

        local genericY = -10
        for soundIndex, kind in ipairs(iST.BuffReminderKinds) do
            local generic = iST.GenericReminderKinds[kind]
            local soundsContent, y = soundContents[kind], generic and genericY or -10
            local settings = iSTSettings.reminders[kind]
            local title = iST:GetReminderTitle(kind)
            local timed = kind ~= "AURA" and kind ~= "WELL_RESTED"
            local reminderOff = L["SettingsEnableReminder"]:format(title)
            local warningOff = L["SettingsReminderNeedsWarningTime"]:format(L["ReminderThreshold"])
            local function ReminderSoundBlocked()
                if not settings.enabled then return reminderOff end
            end
            _, y = CreateSectionHeader(soundsContent, title, y)
            if timed then
                local expiringCheckbox
                expiringCheckbox, y = CreateSettingsCheckbox(soundsContent, L["ReminderSoundExpiring"], nil, y,
                    function() return settings.soundExpiring end,
                    function(value) settings.soundExpiring = value; iST:ApplyReminderSettings() end)
                DependsOn(expiringCheckbox, function()
                    return ReminderSoundBlocked() or (settings.warningSeconds <= 0 and warningOff or nil)
                end)
            end
            local missingCheckbox
            missingCheckbox, y = CreateSettingsCheckbox(soundsContent, L["ReminderSoundMissing"], nil, y,
                function() return settings.soundMissing end,
                function(value) settings.soundMissing = value; iST:ApplyReminderSettings() end)
            DependsOn(missingCheckbox, ReminderSoundBlocked)
            local reminderSoundDropdown
            reminderSoundDropdown, y = CreateSettingsDropdown(soundsContent, L["SoundChoice"], y, 370,
                function() return iST:GetSoundOptions(settings.soundChoice) end,
                function() return settings.soundChoice end,
                function(value) settings.soundChoice = value; iST:ApplyReminderSettings() end, 8,
                function(value) iST:TestCueSound(value) end)
            DependsOn(reminderSoundDropdown, function()
                if not settings.enabled then return reminderOff end
                if settings.soundMissing then return end
                if timed then
                    if settings.soundExpiring then
                        return settings.warningSeconds <= 0 and warningOff or nil
                    elseif settings.warningSeconds > 0 then
                        return L["SettingsEnableEither"]:format(L["ReminderSoundMissing"], L["ReminderSoundExpiring"])
                    end
                end
                return L["SettingsEnableOption"]:format(L["ReminderSoundMissing"])
            end)
            soundsContent:SetHeight(math.abs(y) + 10)
            if generic then genericY = y - 12 end
        end
    end

    -- Palettes that several displays use.
    do
        local y = -10
        _, y = CreateSectionHeader(colorsContent, L["SectionSealBarColors"], y)
        local previewSealDropdown
        previewSealDropdown, y = CreateSettingsDropdown(colorsContent, L["PreviewSealColor"], y, 250,
            function()
                local options = {}
                for _, seal in ipairs(iST.SealBarColorOrder) do
                    options[#options + 1] = { value = seal, text = iST:GetSealDisplayName(seal) }
                end
                return options
            end,
            function() return previewSeal end,
            function(value)
                previewSeal = value
                settingsFrame.UpdatePreviewLayout()
            end)
        local sealColorBlocked = RequireOption("barColorBySeal", "ColorBarBySeal")
        DependsOn(previewSealDropdown, sealColorBlocked)
        for _, seal in ipairs(iST.SealBarColorOrder) do
            local selectedSeal = seal
            y = AddColorEditor(colorsContent, iST:GetSealDisplayName(selectedSeal), y,
                function() return iSTSettings.sealBarColors[selectedSeal] end,
                function()
                    iST:UpdateWrathDisplay()
                    settingsFrame.UpdatePreviewLayout()
                end, nil, sealColorBlocked)
        end

        _, y = CreateSectionHeader(colorsContent, L["SectionStackColors"], y)
        local schemeDropdown
        local stageRefreshers = {}
        local function RefreshStageColors()
            if schemeDropdown then schemeDropdown:Refresh() end
            for _, refresh in ipairs(stageRefreshers) do refresh() end
        end
        schemeDropdown, y = CreateSettingsDropdown(colorsContent, L["WrathColorScheme"], y, 250,
            function()
                return {
                    { value = "GOLD", text = L["WrathSchemeGold"] },
                    { value = "TRAFFIC", text = L["WrathSchemeTraffic"] },
                    { value = "BLUE", text = L["WrathSchemeBlue"] },
                    { value = "CUSTOM", text = L["WrathSchemeCustom"] },
                }
            end,
            function() return iSTSettings.wrathColorScheme end,
            function(value)
                iST:SetWrathColorScheme(value)
                RefreshStageColors()
                settingsFrame.RefreshEchoPreview()
            end)
        DependsOn(schemeDropdown, CombatReason)
        _, y = CreateInfoText(colorsContent, L["WrathStageColorsDesc"], y, "GameFontDisableSmall")
        y = y - 8
        for stage = 0, 3 do
            local selectedStage = stage
            local refresh, stageButton
            y, refresh, stageButton = CreateColorEditor(colorsContent,
                string.format(L["WrathStageColor"], selectedStage), y,
                function()
                    local color = iST:GetWrathCueColor(selectedStage)
                    return { r = color.r, g = color.g, b = color.b, a = color.a }
                end,
                function(color)
                    if color then iST:SetWrathStageColor(selectedStage, color) end
                    RefreshStageColors()
                    settingsFrame.RefreshEchoPreview()
                end,
                function()
                    local previousScheme = iSTSettings.wrathColorScheme
                    local previousColors = {}
                    for index = 0, 3 do
                        local color = iSTSettings["wrathColor" .. index]
                        previousColors[index] = { r = color.r, g = color.g, b = color.b, a = color.a }
                    end
                    return function()
                        for index = 0, 3 do iSTSettings["wrathColor" .. index] = previousColors[index] end
                        iST:SetWrathColorScheme(previousScheme)
                        RefreshStageColors()
                        settingsFrame.RefreshEchoPreview()
                    end
                end)
            stageRefreshers[#stageRefreshers + 1] = refresh
            DependsOn(stageButton, CombatReason)
        end

        _, y = CreateSettingsButton(colorsContent, L["DefaultColors"], 140, y - 4, function()
            local colorKeys = {
                "barColor",
                "wrongSealColor",
                "borderNormalColor",
                "centerSwitchColor",
                "centerAttackColor",
                "nameplateEchoColor",
                "echoTimerTextColor",
            }

            for _, key in ipairs(colorKeys) do
                local default = iST.SettingsDefault[key]
                local color = iSTSettings[key]
                color.r = default.r
                color.g = default.g
                color.b = default.b
                color.a = default.a
            end
            for _, seal in ipairs(iST.SealBarColorOrder) do
                local color = iSTSettings.sealBarColors[seal]
                local default = iST.SealBarColorDefaults[seal]
                for _, channel in ipairs({ "r", "g", "b", "a" }) do
                    color[channel] = default[channel]
                end
            end
            iST:ResetWrathColors()
            RefreshStageColors()

            for _, refresh in ipairs(colorRefreshers) do
                refresh()
            end
            if iST.InvalidateBarState then iST:InvalidateBarState() end
            iST:ApplyStackCounterColor()
            iST:UpdateWrathDisplay()
            iST:UpdateCenterSwitchText()
            iST:UpdateNameplateEchoDisplay()
            iST:UpdateEchoTimerDisplay()
            settingsFrame.UpdatePreviewLayout()
        end)

        colorsContent:SetHeight(math.abs(y) + 10)
    end

    -- Account-wide snapshots and shareable setup codes.
    do
        local y = -15
        _, y = CreateInfoText(profilesContent, L["ProfilesDesc"], y, "GameFontDisableSmall")
        y = y - 12

        local activeProfile = profilesContent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        activeProfile:SetPoint("TOPLEFT", profilesContent, "TOPLEFT", 20, y)
        activeProfile:SetTextColor(1, 0.78, 0.24)
        local function ProfileDisplayName(name)
            if name == "Main" then return L["ProfileMainName"] end
            if name == "Previous setup" then return L["ProfilePreviousName"] end
            return name
        end
        local function RefreshActiveProfile()
            activeProfile:SetText(L["ProfileActive"]:format(ProfileDisplayName(iST:GetActiveProfileName())))
        end
        RefreshActiveProfile()
        TrackSetupRefresh(RefreshActiveProfile)
        y = y - 26
        local specLabel
        specLabel, y = CreateInfoText(profilesContent, L["SpecUnavailable"], y)
        local function RefreshSpecLabel()
            local group = iSTSettings.activeSpecGroup
            specLabel:SetText(group and L["SpecActive"]:format(group) or L["SpecUnavailable"])
        end
        RefreshSpecLabel()
        TrackSetupRefresh(RefreshSpecLabel)
        local copyButton
        copyButton, y = CreateSettingsButton(profilesContent, L["SpecCopy"], 250, y - 6, function()
            local ok, message = iST:CopySetupToOtherSpec()
            print(L["PrintPrefix"] .. message)
        end)
        DependsOn(copyButton, function(inCombat)
            return CombatReason(inCombat) or (not iSTSettings.activeSpecGroup and L["SpecUnavailable"] or nil)
        end)
        _, y = CreateInfoText(profilesContent, L["SpecCopyDesc"], y, "GameFontDisableSmall")
        y = y - 8

        local nameLabel = profilesContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        nameLabel:SetPoint("TOPLEFT", profilesContent, "TOPLEFT", 20, y)
        nameLabel:SetText(L["ProfileName"])
        y = y - 19
        local nameBox = CreateFrame("EditBox", nil, profilesContent, BACKDROP_TEMPLATE)
        nameBox:SetSize(260, 28)
        nameBox:SetPoint("TOPLEFT", profilesContent, "TOPLEFT", 20, y)
        StyleSettingsSurface(nameBox)
        nameBox:SetFontObject(ChatFontNormal)
        nameBox:SetTextInsets(8, 8, 0, 0)
        nameBox:SetMaxLetters(32)
        nameBox:SetAutoFocus(false)
        nameBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        nameBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

        local status = profilesContent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        status:SetWidth(contentWidth - 40)
        status:SetJustifyH("LEFT")
        status:SetText("")
        local function SetStatus(message, errorState)
            status:SetText(message or "")
            status:SetTextColor(errorState and 1 or 0.45, errorState and 0.30 or 0.92,
                errorState and 0.22 or 0.48)
        end

        local selectedProfile, deleteArmed = iST:GetActiveProfileName(), nil
        local profileDropdown
        DependsOn(CreateSettingsButtonAt(profilesContent, L["ProfileSave"], 145, 295, y, function()
            local ok, result = iST:SaveProfile(nameBox:GetText())
            SetStatus(ok and string.format(L["ProfileSaved"], result) or result, not ok)
            if ok then
                selectedProfile, deleteArmed = result, nil
                nameBox:SetText("")
                profileDropdown:Refresh()
                RefreshActiveProfile()
            end
        end), CombatReason)
        _, y = CreateSettingDescription(profilesContent, L["ProfileNameDesc"],
            20, y - 35, contentWidth - 40)
        y = y - 4
        profileDropdown, y = CreateSettingsDropdown(profilesContent, L["ProfileChoose"], y, 325,
            function()
                local options = {}
                for _, name in ipairs(iST:GetSavedProfileNames(true)) do
                    options[#options + 1] = { value = name, text = ProfileDisplayName(name) }
                end
                if #options == 0 then options[1] = { value = "", text = L["ProfileChoose"] } end
                return options
            end,
            function() return selectedProfile or iST:GetActiveProfileName() end,
            function(value)
                selectedProfile, deleteArmed = value ~= "" and value or nil, nil
                SetStatus("")
            end)
        TrackSetupRefresh(function()
            selectedProfile, deleteArmed = iST:GetActiveProfileName(), nil
            profileDropdown:Refresh()
            nameBox:SetText("")
            SetStatus("")
        end)

        DependsOn(CreateSettingsButtonAt(profilesContent, L["ProfileLoad"], 145, 20, y, function()
            local ok, err = iST:LoadProfile(selectedProfile)
            if ok then ReloadUI() else SetStatus(err, true) end
        end), function(inCombat)
            return CombatReason(inCombat) or (not selectedProfile and L["SettingsSelectProfile"] or nil)
        end)
        DependsOn(CreateSettingsButtonAt(profilesContent, L["ProfileRename"], 145, 180, y, function()
            local ok, result = iST:RenameProfile(selectedProfile, nameBox:GetText())
            SetStatus(ok and string.format(L["ProfileRenamed"], result) or result, not ok)
            if ok then
                selectedProfile, deleteArmed = result, nil
                nameBox:SetText("")
                profileDropdown:Refresh()
                RefreshActiveProfile()
            end
        end), function(inCombat)
            local reason = CombatReason(inCombat)
            if reason then return reason end
            if not selectedProfile then return L["SettingsSelectProfile"] end
            if selectedProfile == "Main" then return L["SettingsMainProfileRename"] end
            if selectedProfile == "Previous setup" then return L["SettingsPreviousProfileRename"] end
        end)
        DependsOn(CreateSettingsButtonAt(profilesContent, L["ProfileDelete"], 145, 340, y, function()
            if not selectedProfile then SetStatus(L["SettingsSelectProfile"], true); return end
            if selectedProfile == "Main" or selectedProfile == "Previous setup" or selectedProfile == iST:GetActiveProfileName() then
                local _, err = iST:DeleteProfile(selectedProfile)
                SetStatus(err, true)
                return
            end
            if deleteArmed ~= selectedProfile then
                deleteArmed = selectedProfile
                SetStatus(L["ProfileDeleteConfirm"], true)
                return
            end
            local removed = selectedProfile
            local ok, err = iST:DeleteProfile(removed)
            if not ok then SetStatus(err, true); return end
            selectedProfile, deleteArmed = iST:GetActiveProfileName(), nil
            profileDropdown:Refresh()
            SetStatus(string.format(L["ProfileDeleted"], removed))
        end), function(inCombat)
            local reason = CombatReason(inCombat)
            if reason then return reason end
            if not selectedProfile then return L["SettingsSelectProfile"] end
            if selectedProfile == "Main" then return L["SettingsMainProfileDelete"] end
            if selectedProfile == "Previous setup" then return L["SettingsPreviousProfileDelete"] end
            if selectedProfile == iST:GetActiveProfileName() then return L["SettingsActiveProfileDelete"] end
        end)
        y = y - 38
        status:SetPoint("TOPLEFT", profilesContent, "TOPLEFT", 20, y)
        y = y - 28
        profilesContent:SetHeight(math.abs(y) + 10)
        pages.profiles.container:HookScript("OnShow", function()
            selectedProfile = iST:GetActiveProfileName()
            RefreshActiveProfile()
            profileDropdown:Refresh()
        end)
    end

    do
        local y = -15
        _, y = CreateInfoText(shareContent, L["ProfilesShareDesc"], y, "GameFontDisableSmall")
        y = y - 12
        DependsOn(CreateSettingsButtonAt(shareContent, L["ProfileExport"], 145, 20, y, function()
            iST:OpenProfileTransfer("EXPORT")
        end), CombatReason)
        DependsOn(CreateSettingsButtonAt(shareContent, L["ProfileImport"], 145, 180, y, function()
            iST:OpenProfileTransfer("IMPORT")
        end), CombatReason)
        y = y - 42
        shareContent:SetHeight(math.abs(y) + 10)
    end

    do
        local y = -15
        _, y = CreateInfoText(presetsContent, L["StarterProfilesDesc"], y, "GameFontDisableSmall")
        local selectedPreset = iST.StarterProfiles[1].key
        local presetDropdown
        presetDropdown, y = CreateSettingsDropdown(presetsContent, L["ProfileStarterChoose"], y, 260,
            function()
                local options = {}
                for _, preset in ipairs(iST.StarterProfiles) do
                    options[#options + 1] = { value = preset.key, text = L[preset.label] }
                end
                return options
            end,
            function() return selectedPreset end,
            function(value) selectedPreset = value end)
        DependsOn(presetDropdown, CombatReason)
        local presetStatus
        DependsOn(CreateSettingsButtonAt(presetsContent, L["ProfileStarterApply"], 160, 20, y, function()
            local ok, err = iST:ApplyStarterProfile(selectedPreset)
            if ok then ReloadUI() else presetStatus:SetText(err) end
        end), CombatReason)
        presetStatus, y = CreateInfoText(presetsContent, " ", y - 33, "GameFontHighlightSmall")
        presetStatus:SetTextColor(1, 0.38, 0.30)
        presetsContent:SetHeight(math.abs(y) + 10)
    end

    -- Addon information and testing settings.
    do
        local y = -15

        local aboutIcon = aboutContent:CreateTexture(nil, "ARTWORK")
        aboutIcon:SetSize(64, 64)
        aboutIcon:SetPoint("TOP", aboutContent, "TOP", 0, y)
        aboutIcon:SetTexture(iconPath)
        y = y - 70

        local aboutTitle = aboutContent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        aboutTitle:SetPoint("TOP", aboutContent, "TOP", 0, y)
        aboutTitle:SetText(Colors.iST .. "iSealTwist" .. Colors.Reset .. " " .. Colors.Green .. "v" .. iST.Version .. Colors.Reset)
        y = y - 20

        local aboutAuthor = aboutContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        aboutAuthor:SetPoint("TOP", aboutContent, "TOP", 0, y)
        aboutAuthor:SetText(L["CreatedBy"] .. Colors.Cyan .. iST.Author .. Colors.Reset)
        y = y - 25

        local aboutDesc = aboutContent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        aboutDesc:SetPoint("TOPLEFT", aboutContent, "TOPLEFT", 25, y)
        aboutDesc:SetWidth(contentWidth - 50)
        aboutDesc:SetJustifyH("LEFT")
        aboutDesc:SetWordWrap(true)
        aboutDesc:SetText(L["AboutText"])
        y = y - aboutDesc:GetStringHeight() - 15

        _, y = CreateSettingsButton(aboutContent, L["WhatsNewOpen"], 170, y, function()
            iST:OpenWhatsNew()
        end)
        y = y - 10

        _, y = CreateSectionHeader(aboutContent, L["SectionTranslations"], y)
        local frenchFlag = "|T" .. iST.AddonPath .. "Images\\Locale\\frFR.tga:16|t"
        local translatorCredit
        translatorCredit, y = CreateInfoText(aboutContent, frenchFlag .. " Mr_Ghoosty", y)
        translatorCredit:SetTextColor(unpack(PANEL_COLORS.text))

        _, y = CreateSectionHeader(aboutContent, L["SectionCommands"], y)
        for _, key in ipairs({ "SlashHelpMenu", "SlashHelp2", "SlashHelpSealPair", "SlashHelpEdit", "SlashHelp3",
            "SlashHelp4", "SlashHelp5", "SlashHelpWhatsNew" }) do
            local commandText
            commandText, y = CreateInfoText(aboutContent, PlainText(L[key]), y, "GameFontHighlightSmall")
            commandText:SetTextColor(unpack(PANEL_COLORS.text))
        end

        _, y = CreateSectionHeader(aboutContent, L["SectionTesting"], y)

        _, y = CreateSettingsCheckbox(aboutContent, L["DebugMode"], nil, y,
            function() return iSTSettings.debugMode end,
            function(value)
                iSTSettings.debugMode = value
                iST:DebugMsg(L["DebugModeActive"], 3)
            end)

        _, y = CreateInfoText(aboutContent, L["TestingDesc"], y, "GameFontDisableSmall")
        y = y - 12

        _, y = CreateSectionHeader(aboutContent, L["SectionLinks"], y)

        local linkText
        linkText, y = CreateInfoText(aboutContent,
            L["ISTCurseForgeLink"],
            y, "GameFontDisableSmall")

        aboutContent:SetHeight(math.abs(y) + 10)
    end

    -- Other addon pages show a settings shortcut when installed, or a link otherwise.
    local promoData = {
        { content = iWRContent, name = "iWillRemember", addonName = "iWillRemember", page = "iWR",
          desc = L["IWRPromoDesc"], link = L["IWRPromoLink"],
          installedDesc = L["IWRInstalledDesc"], buttonText = L["OpenIWRSettings"],
          tabLabel = L["TabIWR"], tabLabelPromo = L["TabIWRPromo"],
          getFrame = function() return _G.iWR and _G.iWR.SettingsFrame end },
        { content = iNIFContent, name = "iNeedIfYouNeed", addonName = "iNeedIfYouNeed", page = "iNIF",
          desc = L["INIFPromoDesc"], link = L["INIFPromoLink"],
          installedDesc = L["INIFInstalledDesc"], buttonText = L["OpenINIFSettings"],
          tabLabel = L["TabINIF"], tabLabelPromo = L["TabINIFPromo"],
          getFrame = function() return _G["iNIFSettingsFrame"] end },
        { content = iRCContent, name = "iRC: Guild Connect", addonName = "iRC", page = "iRC",
          desc = L["IRCPromoDesc"], link = L["IRCPromoLink"],
          installedDesc = L["IRCInstalledDesc"], buttonText = L["OpenIRCPanel"],
          tabLabel = L["TabIRC"], tabLabelPromo = L["TabIRCPromo"],
          getFrame = function()
              local aceAddon = LibStub("AceAddon-3.0", true)
              local addon = aceAddon and aceAddon:GetAddon("iRCGuildConnect", true)
              if addon and addon.MainUI and addon.MainUI:Open() ~= false then
                  return addon.MainUI.frame
              end
          end },
    }

    local installedFrames = {}
    local promoFrames = {}

    for _, promo in ipairs(promoData) do
        local installedFrame = CreateFrame("Frame", nil, promo.content)
        installedFrame:SetAllPoints(promo.content)
        installedFrame:Hide()
        do
            local _, y = nil, -10
            _, y = CreateSectionHeader(installedFrame, Colors.iST .. promo.name, y)
            local desc
            desc, y = CreateInfoText(installedFrame, promo.installedDesc, y, "GameFontHighlight")
            y = y - 10
            local openBtn = CreateFrame("Button", nil, installedFrame, BACKDROP_TEMPLATE)
            openBtn:SetSize(180, 28)
            openBtn:SetPoint("TOPLEFT", installedFrame, "TOPLEFT", 25, y)
            StyleSettingsButton(openBtn)
            openBtn:SetText(promo.buttonText)
            openBtn:SetScript("OnClick", function()
                local frame = promo.getFrame()
                -- Open the other addon at this window's position.
                if frame then
                    local point, _, relPoint, xOfs, yOfs = settingsFrame:GetPoint()
                    frame:ClearAllPoints()
                    frame:SetPoint(point, UIParent, relPoint, xOfs, yOfs)
                    frame:Show()
                    settingsFrame:Hide()
                end
            end)
        end
        installedFrames[promo.page] = installedFrame

        local promoFrame = CreateFrame("Frame", nil, promo.content)
        promoFrame:SetAllPoints(promo.content)
        promoFrame:Hide()
        do
            local _, y = nil, -10
            _, y = CreateSectionHeader(promoFrame, Colors.iST .. promo.name, y)
            local desc
            desc, y = CreateInfoText(promoFrame, promo.desc, y, "GameFontHighlight")
            y = y - 4
            local link
            link, y = CreateInfoText(promoFrame, promo.link, y, "GameFontDisableSmall")
        end
        promoFrames[promo.page] = promoFrame

        promo.content:SetHeight(400)
    end

    -- Recheck when opening because another addon may have loaded since creation.
    settingsFrame:HookScript("OnShow", function()
        settingsFrame.barLockCheckbox:SetChecked(not iST:IsLayoutUnlocked())
        for _, promo in ipairs(promoData) do
            local loaded = C_AddOns.IsAddOnLoaded(promo.addonName)
            if installedFrames[promo.page] then
                installedFrames[promo.page]:SetShown(loaded)
            end
            if promoFrames[promo.page] then
                promoFrames[promo.page]:SetShown(not loaded)
            end
            if sidebarButtons[promo.page] then
                sidebarButtons[promo.page].text:SetText(loaded and promo.tabLabel or promo.tabLabelPromo)
            end
        end
        if sidebarButtons[activePage] then
            pageHeader.title:SetText(sidebarButtons[activePage].text:GetText())
        end
    end)
    -- Menus are parented to UIParent, so closing the window must hide them too.
    settingsFrame:HookScript("OnHide", function()
        if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        openDropdown = nil
    end)

    ShowTab("general")
    RefreshAvailability()

    local refreshers = setupRefreshers
    setupRefreshers = nil
    settingsFrame.RefreshActiveSetup = function()
        if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        openDropdown = nil
        for _, refresh in ipairs(refreshers) do refresh() end
        RefreshAvailability()
        if settingsFrame.UpdatePreviewLayout then settingsFrame.UpdatePreviewLayout() end
    end

    settingsFrame:Hide()
    self.SettingsFrame = settingsFrame
    settingsFrame:HookScript("OnShow", function()
        if self.QuickMacroFrame then self.QuickMacroFrame:Hide() end
        CloseOtherAddonMenus()
    end)
end

-- Update this version and its highlights together for the next release
-- that needs an automatic announcement. Hotfixes keep these notes and their dismissal state.
local WHATS_NEW_VERSION = "0.12.1"

function iST:OpenProfileTransfer(mode)
    if CombatLocked() or (mode ~= "EXPORT" and mode ~= "IMPORT") then return end
    local frame = self.ProfileTransferFrame
    if not frame then
        frame = CreateFrame("Frame", "iSTProfileTransferFrame", UIParent, BACKDROP_TEMPLATE)
        frame:SetSize(620, 360)
        frame:SetPoint("CENTER", UIParent, "CENTER")
        frame:SetFrameStrata("DIALOG")
        frame:SetMovable(true)
        frame:SetClampedToScreen(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
        frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        StyleSettingsSurface(frame)
        table.insert(UISpecialFrames, frame:GetName())

        local header = CreateSettingsHeader(frame, 38)
        local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        title:SetPoint("LEFT", 17, 0)
        title:SetTextColor(unpack(PANEL_COLORS.text))
        frame.title = title
        local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        hint:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -45)
        frame.hint = hint

        local nameLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        nameLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -72)
        nameLabel:SetText(L["ProfileImportName"])
        local importName = CreateFrame("EditBox", nil, frame, BACKDROP_TEMPLATE)
        importName:SetSize(260, 26)
        importName:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -91)
        StyleSettingsSurface(importName)
        importName:SetFontObject(ChatFontNormal)
        importName:SetTextInsets(8, 8, 0, 0)
        importName:SetMaxLetters(32)
        importName:SetAutoFocus(false)
        importName:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        frame.importName, frame.nameLabel = importName, nameLabel

        local box = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
        box:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, -77)
        box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 82)
        StyleSettingsSurface(box)
        frame.box = box
        local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -23, 8)
        StyleSettingsScroll(scroll)
        local edit = CreateFrame("EditBox", nil, scroll)
        edit:SetMultiLine(true)
        edit:SetAutoFocus(false)
        edit:SetFontObject(ChatFontNormal)
        edit:SetWidth(520)
        edit:SetHeight(1)
        edit:SetMaxLetters(0)
        edit:SetScript("OnEscapePressed", function() frame:Hide() end)
        scroll:SetScrollChild(edit)
        frame.edit, frame.scroll = edit, scroll

        local status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        status:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 55)
        status:SetWidth(570)
        status:SetJustifyH("LEFT")
        frame.status = status

        local apply = CreateSettingsButtonAt(frame, L["ProfileApply"], 160, 18, -317, function()
            local ok, err = iST:ImportSettings(edit:GetText(), importName:GetText())
            if ok then ReloadUI()
            else
                status:SetText(err)
                status:SetTextColor(1, 0.30, 0.22)
            end
        end)
        frame.apply = apply
        CreateSettingsButtonAt(frame, L["ProfileClose"], 110, 492, -317, function()
            frame:Hide()
        end)
        frame:Hide()
        self.ProfileTransferFrame = frame
    end

    frame.title:SetText(mode == "EXPORT" and L["ProfileExportTitle"] or L["ProfileImportTitle"])
    frame.hint:SetText(mode == "EXPORT" and L["ProfileCopyHint"] or L["ProfilePasteHint"])
    frame.apply:SetShown(mode == "IMPORT")
    frame.nameLabel:SetShown(mode == "IMPORT")
    frame.importName:SetShown(mode == "IMPORT")
    frame.box:ClearAllPoints()
    frame.box:SetPoint("TOPLEFT", frame, "TOPLEFT", 18, mode == "IMPORT" and -125 or -77)
    frame.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -34, 82)
    if mode == "EXPORT" then
        local code, err = self:ExportSettings()
        frame.edit:SetText(code or "")
        frame.status:SetText(err or "")
    else
        frame.importName:SetText("")
        frame.edit:SetText("")
        frame.status:SetText("")
    end
    frame:Show()
    frame.edit:SetCursorPosition(0)
    frame.scroll:SetVerticalScroll(0)
    frame.edit:SetFocus()
    if mode == "EXPORT" then frame.edit:HighlightText() end
end

function iST:CreateWhatsNewPanel()
    if self.WhatsNewFrame then return end

    local frame = CreateFrame("Frame", "iSTWhatsNewFrame", UIParent, BACKDROP_TEMPLATE)
    frame:Hide()
    frame:SetWidth(500)
    frame:SetPoint("CENTER", UIParent, "CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    StyleSettingsSurface(frame)
    table.insert(UISpecialFrames, frame:GetName())

    local header = CreateSettingsHeader(frame, 60)
    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetSize(34, 34)
    icon:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -13)
    icon:SetTexture(iconPath)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 60, -16)
    title:SetText(string.format(L["WhatsNewTitle"], WHATS_NEW_VERSION))

    local intro = header:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    intro:SetPoint("TOPLEFT", frame, "TOPLEFT", 61, -39)
    intro:SetText(L["WhatsNewIntro"])

    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -65)
    divider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -16, -65)
    divider:SetColorTexture(1, 0.59, 0.09, 0.5)

    local y = -78
    for _, key in ipairs({ "WhatsNewSpecs", "WhatsNewPaladin", "WhatsNewPresets" }) do
        local heading = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        heading:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, y)
        heading:SetText(L[key .. "Title"])

        local detail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        detail:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, y - 18)
        detail:SetWidth(frame:GetWidth() - 40)
        detail:SetJustifyH("LEFT")
        detail:SetJustifyV("TOP")
        detail:SetWordWrap(true)
        detail:SetText(L[key])
        y = y - 18 - math.max(14, detail:GetStringHeight()) - 12
    end

    frame:SetHeight(-y + 42)
    CreateSettingsButtonAt(frame, L["WhatsNewSettings"], 150, 16, y, function()
        frame:Hide()
        iST:SettingsOpen()
    end)
    CreateSettingsButtonAt(frame, L["WhatsNewDismiss"], 110, 374, y, function()
        frame:Hide()
    end)

    frame:SetScript("OnHide", function()
        if not iST.State.PendingWhatsNew then
            iSTAccountSettings.whatsNewSeenVersion = WHATS_NEW_VERSION
        end
    end)
    self.WhatsNewFrame = frame
end

function iST:OpenWhatsNew()
    if CombatLocked() then return end
    self:CreateWhatsNewPanel()
    self.State.PendingWhatsNew = nil
    self.WhatsNewFrame:Show()
end

function iST:MaybeShowWhatsNew()
    if not iSTAccountSettings
        or iSTAccountSettings.whatsNewSeenVersion == WHATS_NEW_VERSION then
        self.State.PendingWhatsNew = nil
        return
    end
    local _, class = UnitClass("player")
    if class ~= "PALADIN" then return end
    if CombatLocked() then
        self.State.PendingWhatsNew = true
        return
    end
    self:OpenWhatsNew()
end

function iST:CreateQuickMacroPanel()
    if self.QuickMacroFrame then return end
    local width, inset = 520, 16
    local frame = CreateFrame("Frame", "iSTQuickMacroFrame", UIParent, BACKDROP_TEMPLATE)
    frame:SetWidth(width)
    frame:SetPoint("CENTER", UIParent, "CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    StyleSettingsSurface(frame)
    table.insert(UISpecialFrames, frame:GetName())

    local header = CreateSettingsHeader(frame, 42)
    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 24)
    icon:SetPoint("LEFT", header, "LEFT", 13, 0)
    icon:SetTexture(iconPath)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetPoint("RIGHT", header, "RIGHT", -42, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetTextColor(unpack(PANEL_COLORS.text))
    title:SetText(L["QuickMacroTitle"])

    local formTop, formHeight = -55, 128
    local form = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
    form:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, formTop)
    form:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -inset, formTop)
    form:SetHeight(formHeight)
    StyleSettingsSurface(form, false, "raised")

    local columnInset, columnGap = 12, 24
    local columnWidth = (width - 2 * (inset + columnInset) - columnGap) / 2
    local intoX = columnInset + columnWidth + columnGap

    local function Label(text, x, y, secondary)
        local label = form:CreateFontString(nil, "OVERLAY", secondary and "GameFontHighlightSmall" or "GameFontNormal")
        label:SetPoint("TOPLEFT", form, "TOPLEFT", x, y)
        label:SetWidth(columnWidth)
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label:SetTextColor(unpack(secondary and PANEL_COLORS.muted or PANEL_COLORS.category))
        label:SetText(text)
    end
    Label(L["TwistFromSeal"], columnInset, -11)
    Label(L["TwistIntoSeal"], intoX, -11)
    local fromDropdown, intoDropdown
    fromDropdown = CreateStyledDropdown(form, columnWidth, GetSealPairOptions,
        function() return iSTSettings.twistFromSeal end,
        function(value)
            if self:SetTwistSeal("From", value) then intoDropdown:Refresh() end
        end, nil,
        OtherSealSelected("twistIntoSeal", "TwistIntoSeal"))
    fromDropdown:SetPoint("TOPLEFT", form, "TOPLEFT", columnInset, -31)
    intoDropdown = CreateStyledDropdown(form, columnWidth, GetSealPairOptions,
        function() return iSTSettings.twistIntoSeal end,
        function(value)
            if self:SetTwistSeal("Into", value) then fromDropdown:Refresh() end
        end, nil,
        OtherSealSelected("twistFromSeal", "TwistFromSeal"))
    intoDropdown:SetPoint("TOPLEFT", form, "TOPLEFT", intoX, -31)

    Label(L["SwitchAtStacks"], columnInset, -70, true)
    Label(L["SwitchAtStacks"], intoX, -70, true)
    local stackOptions = {
        { value = 0, text = L["AnyEchoStack"] },
        { value = 1, text = L["OneStack"] },
        { value = 2, text = L["TwoStacks"] },
        { value = 3, text = L["ThreeStacks"] },
    }
    local fromTarget = CreateStyledDropdown(form, columnWidth,
        function() return stackOptions end,
        function() return iSTSettings.twistFromStacks end,
        function(value) self:SetTwistStackTarget("From", value) end)
    fromTarget:SetPoint("TOPLEFT", form, "TOPLEFT", columnInset, -88)
    local intoTarget = CreateStyledDropdown(form, columnWidth,
        function() return stackOptions end,
        function() return iSTSettings.twistIntoStacks end,
        function(value) self:SetTwistStackTarget("Into", value) end)
    intoTarget:SetPoint("TOPLEFT", form, "TOPLEFT", intoX, -88)

    local helpGap = 12
    local help = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    help:SetPoint("TOPLEFT", form, "BOTTOMLEFT", 0, -helpGap)
    help:SetWidth(width - 2 * inset)
    help:SetJustifyH("LEFT")
    help:SetWordWrap(true)
    help:SetTextColor(unpack(PANEL_COLORS.muted))
    help:SetText(L["QuickMacroDesc"])
    local macroY = formTop - formHeight - helpGap - math.max(14, help:GetStringHeight()) - 14
    local RefreshMacroReset, resetButtons = CreateMacroResetChoices(frame, inset, macroY, 116, 158, 2)
    for _, button in ipairs(resetButtons) do
        button:HookScript("OnEnter", function(owner)
            if not GameTooltip then return end
            GameTooltip:SetOwner(owner, "ANCHOR_TOPLEFT")
            GameTooltip:SetText(L["TwistMacroReset"], 1, 0.82, 0)
            GameTooltip:AddLine(L["TwistMacroResetDesc"], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        button:HookScript("OnLeave", HideOwnedTooltip)
        button:HookScript("OnHide", HideOwnedTooltip)
    end
    local macroWidth = 148
    local macros = CreateSettingsButtonAt(frame, L["OpenMacros"], macroWidth, width - inset - macroWidth, macroY, OpenMacroWindow)
    frame:SetHeight(-macroY + macros:GetHeight() + inset)
    frame:SetScript("OnShow", function()
        CloseOtherAddonMenus()
        for _, dropdown in ipairs({ fromDropdown, intoDropdown, fromTarget, intoTarget }) do
            dropdown:Refresh()
        end
        RefreshMacroReset()
    end)
    frame:SetScript("OnHide", function()
        if openDropdown and openDropdown.menu then openDropdown.menu:Hide() end
        openDropdown = nil
    end)
    frame:Hide()
    self.QuickMacroFrame = frame
end

function iST:QuickMacroToggle()
    if self.QuickMacroFrame and self.QuickMacroFrame:IsShown() then
        self.QuickMacroFrame:Hide()
        return
    end
    if CombatLocked() then return end
    if not self.QuickMacroFrame then self:CreateQuickMacroPanel() end
    if not self.QuickMacroFrame then return end
    if self.SettingsFrame then self.SettingsFrame:Hide() end
    self.QuickMacroFrame:Show()
end

function iST:SettingsToggle()
    if self.QuickMacroFrame then self.QuickMacroFrame:Hide() end
    if self.SettingsFrame and self.SettingsFrame:IsShown() then
        self.SettingsFrame:Hide()
    elseif CombatLocked() then
        return
    elseif self.SettingsFrame then
        self.SettingsFrame:Show()
    else
        self:CreateOptionsPanel()
        if self.SettingsFrame then
            self.SettingsFrame:Show()
        end
    end
end

function iST:SettingsOpen()
    if CombatLocked() then return end
    if self.QuickMacroFrame then self.QuickMacroFrame:Hide() end
    if not self.SettingsFrame then
        self:CreateOptionsPanel()
    end
    if self.SettingsFrame then
        self.SettingsFrame:Show()
    end
end

function iST:SettingsClose()
    if self.SettingsFrame then
        self.SettingsFrame:Hide()
    end
end
