-- RestedXP Guides. Its windows draw from the active theme (Themes.lua): a table of colours and
-- textures, picked by name in RestedXP's profile, with a v2 copy of each made by ConvertThemes.
-- This adds an "ElvUI" theme whose colours are ElvUI's, refilled in place when ElvUI's media
-- change. A saved theme RestedXP does not know falls back to its default, so the name in its
-- profile is harmless when this plugin is off.
-- The v1 window's frames and the Active Targets frame set RestedXP's own border texture on every
-- redraw; Skin.Backdrop puts ElvUI's template back and keeps RestedXP's colour, which marks the
-- step states. The step list's scroll bar is ElvUI's, by default shown only while the pointer is
-- over the guide window. With the art switch on, RestedXP's banners
-- and logo give way to the player's class icon in an ElvUI frame, and its cog is tinted.
-- The v2 interface has a guide window of its own; its header and step list frame get ElvUI's
-- template and the same art, its step list is still RestedXP's.

local _, ns = ... ---@type string, ElvUIRXPSkinNamespace
local E = ElvUI[1]
local Skin = ns.Skin

---@class ElvUIRXPSkinRestedXP: ElvUIRXPSkinAddon
---@field shadowFrame? Frame the frame the guide window's shadow goes round
---@field classIcon? table the player's class icon in an ElvUI frame, in place of RestedXP's logo
---@field scrollDriver? table the frame whose OnUpdate fades the scroll bar in and out on hover
---@field v2Window? RXPGuidesV2Window the v2 guide window, once skinned
---@field v2ClassIcon? table the class icon in an ElvUI frame on the v2 window's header
---@field v2ActiveSteps? RXPGuidesV2ActiveSteps the player's v2 active steps, once hooked
local R = { ADDON = "RXPGuides", key = "restedxp", THEME = "ElvUI" }
ns.RestedXP = R
-- RestedXP's frames built on first use (Targeting.lua).
R.TARGET_FRAMES = { "RXPTargetFrame" }
-- Everything of RestedXP's stays on screen while playing: all of it follows the see-through styles.
local HUD = true
local S = E:GetModule("Skins") ---@type ElvUISkins

-- RestedXP's addon object, from Load on; nil without RestedXP.
local rxp ---@type RXPGuidesAddon
---@type RXPGuidesTheme
local theme = {
    name = R.THEME,
    displayName = "ElvUI",
    author = "ElvUI",
    applicable = true,
    background = {},
    bottomFrameBG = {},
    bottomFrameHighlight = {},
    mapPins = {},
    bgTextures = {},
}
-- The one border colour of the v2 copy, shared by all its border keys.
local border = {}

---Fills an { r, g, b, a } table from an ElvUI colour.
---@param t number[]
---@param c ElvUIColor
---@param a number? the alpha, default the colour's own or 1
local function fill(t, c, a)
    t[1], t[2], t[3], t[4] = c.r, c.g, c.b, a or c.a or 1
end

---The theme's values from ElvUI's media.
local function color()
    local m = E.media
    fill(theme.background, m.backdropfadecolor, Skin.Alpha())
    fill(theme.bottomFrameBG, m.backdropcolor)
    fill(theme.bottomFrameHighlight, m.rgbvaluecolor, 0.5)
    fill(theme.mapPins, m.rgbvaluecolor)
    theme.tooltip = m.hexvaluecolor
    local db = ns.db()
    theme.font = db.fonts and E.Libs.LSM:Fetch("font", (ns.Fonts.Current())) or m.normFont
    theme.bgTextures.edge, theme.bgTextures.bottom = m.blankTex, m.blankTex
end

---ConvertThemes gives the v2 copy every border in the highlight colour; ElvUI's is its border
---colour, one pixel wide.
local function fixV2()
    local copy = rxp.v2.themes[R.THEME]
    if not copy then return end
    fill(border, E.media.bordercolor)
    for key in pairs(copy.borderColors) do
        copy.borderColors[key] = border
    end
    copy.edge.edgeFile, copy.edge.edgeSize = E.media.blankTex, E.mult
end

---RestedXP reads its theme again and redraws its windows; its menu is left as it is, and so is
---the guide: loading it again rebuilds the step list, with quest names waiting on the server.
---The list's rows took their colour when the guide loaded, so they get the new one here.
local function redraw()
    rxp:UpdateTheme(true, true)
    for _, row in ipairs(rxp.RXPFrame.ScrollChild.framePool) do
        row:SetBackdropColor(unpack(rxp.colors.bottomFrameBG))
    end
end

---Whether RestedXP's profile has the ElvUI theme.
---@return boolean
local function active()
    return rxp.settings.profile.activeTheme == R.THEME
end

-- The game's sheet of class icons; each cell has a round rim, cropped by this much on every side.
local CLASS_ICONS = "Interface\\WorldStateFrame\\Icons-Classes"
local CROP = 0.02

---The player's class icon in an ElvUI frame, where RestedXP's logo sits: 30 pixels, its centre
---this far from the left edge of the frame it is on.
---@param parent table
---@param x number
---@return table
local function makeClassIcon(parent, x)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(30, 30)
    holder:SetPoint("CENTER", parent, "LEFT", x, 0)
    holder:SetFrameLevel(parent:GetFrameLevel() + 3)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetInside()
    icon:SetTexture(CLASS_ICONS)
    local _, class = UnitClass("player")
    -- The class's cell on the sheet: left, right, top, bottom.
    ---@type number[]
    local cell = CLASS_ICON_TCOORDS[class]
    icon:SetTexCoord(cell[1] + CROP, cell[2] - CROP, cell[3] + CROP, cell[4] - CROP)
    holder.icon = icon
    Skin.Backdrop(holder, "Default", true, true, HUD)
    return holder
end

---The settings cog: with the art switch on, grey and in ElvUI's value colour, white under the
---pointer; off, as RestedXP draws it.
---@param cog table
---@param hover boolean?
local function tintCog(cog, hover)
    local texture = cog:GetNormalTexture() ---@type table?
    if not texture then return end
    local on = ns.db().hideArt
    texture:SetDesaturated(on)
    local c = on and not hover and E.media.rgbvaluecolor or nil
    if c then
        texture:SetVertexColor(c.r, c.g, c.b, 1)
    else
        texture:SetVertexColor(1, 1, 1, 1)
    end
end

---@param cog table
local function cogEnter(cog)
    tintCog(cog, true)
end

---RestedXP's art or ElvUI's in its place: the banners behind the guide name and the footer, the
---logo with its class icon, and the cog. RestedXP sets them again on each render.
local function art()
    local on = ns.db().hideArt
    local frame = rxp.RXPFrame
    frame.GuideName.bg:SetShown(not on)
    frame.Footer.bg:SetShown(not on)
    frame.GuideName.icon:SetShown(not on)
    frame.GuideName.classIcon:SetShown(not on)
    local holder = R.classIcon
    if holder then holder:SetShown(on) end
    tintCog(frame.Footer.cog)
    local window, icon = R.v2Window, R.v2ClassIcon
    if not window then return end
    if not icon then return end
    window.banner:SetShown(not on)
    window.iconLogo:SetShown(not on)
    window.classIcon:SetShown(not on)
    icon:SetShown(on)
    tintCog(window.settingsButton)
    tintCog(window.guideSelectButton)
end

-- The v2 guide window's frames with a backdrop of RestedXP's own.
local V2_BACKDROPS = { "upperFrame", "guideNameFrame", "guideStepsFrame" }

---What the v2 guide window's UpdateSubTheme draws again: RestedXP's own backdrops and footer
---background, hidden; its art, or ElvUI's in its place.
---@param window RXPGuidesV2Window
local function v2Theme(window)
    for _, key in ipairs(V2_BACKDROPS) do
        rxp.ui.v2:SetFrameBackdropShown(window[key], false)
    end
    window.footerBackground:Hide()
    art()
end

-- How far inside its frame the v2 step list starts: RestedXP's 2 pixels, more in the transparent
-- style, where no backdrop parts the header's text from a row half scrolled out of the list.
local LIST_TOP, LIST_TOP_TRANSPARENT = 2, 8

---Places the v2 step list in its frame as RestedXP's UpdateFrameLayout does, lower in the
---transparent style.
---@param window RXPGuidesV2Window
local function placeList(window)
    local list, frame = window.guideSteps.frame, window.guideStepsFrame
    local top = Skin.Transparent() and LIST_TOP_TRANSPARENT or LIST_TOP
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -top)
    list:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 16)
end

---RestedXP's v2 guide window (UI\V2\Core.lua), an AceGUI widget made by GetGuideWindow on first
---use, drawing its own backdrops of textures: those give way to ElvUI's template on the header
---and the step list below it, with a shadow round the whole.
local function skinV2()
    local window = rxp.v2.state and rxp.v2.state.guideWindow
    if not window or R.v2Window then return end
    R.v2Window = window
    Skin.Backdrop(window.upperFrame, "Transparent", true, false, HUD)
    Skin.Backdrop(window.guideStepsFrame, "Transparent", true, false, HUD)
    Skin.Shadow(window.frame, HUD)
    R.v2ClassIcon = makeClassIcon(window.header, 21)
    for _, button in ipairs({ window.settingsButton, window.guideSelectButton }) do
        button:HookScript("OnEnter", cogEnter)
        button:HookScript("OnLeave", tintCog)
    end
    hooksecurefunc(window, "UpdateSubTheme", v2Theme)
    v2Theme(window)
    hooksecurefunc(window, "UpdateFrameLayout", placeList)
    placeList(window)
    R.skinV2List(window.guideSteps)
    ns.Fonts.Watch(window.frame)
end

---An active step's alpha: its text's when the active steps are transparent by their own setting,
---else full. One RestedXP hides (alpha 0) stays hidden.
---@param frame table
local function stepAlpha(frame)
    if frame:GetAlpha() > 0 then frame:SetAlpha(Skin.TextAlpha(Skin.STEPS) or 1) end
end

---The active steps, built and pooled by SetStep, each with a number box.
local function skinSteps()
    for _, step in ipairs(rxp.RXPFrame.CurrentStepFrame.framePool) do
        Skin.Backdrop(step, "Transparent", false, false, Skin.STEPS)
        Skin.Backdrop(step.number, "Transparent", false, true, Skin.STEPS)
        stepAlpha(step)
    end
    ns.Fonts.Sweep(rxp.RXPFrame.CurrentStepFrame)
end

---The step list below them, built by LoadGuide: rows inside the list's window.
local function skinList()
    for _, row in ipairs(rxp.RXPFrame.ScrollChild.framePool) do
        Skin.Backdrop(row, "Default", false, true, HUD)
    end
    ns.Fonts.Sweep(rxp.RXPFrame.ScrollChild)
end

-- RestedXP's own alpha of a finished step in its list; the rest is full.
local RXP_DONE = 0.5

---The part of the HUD a step list row is in, for its style: the current step, a finished one or
---one still ahead.
---@param current boolean
---@param done boolean?
---@return string
function R.partOf(current, done)
    if current then return Skin.parts.current end
    return done and Skin.parts.past or Skin.parts.future
end

---A list row's alpha: its part's text alpha when that part is transparent by its own setting,
---else RestedXP's own (a finished step at half).
---@param part string
---@param done boolean?
---@return number
local function rowAlpha(part, done)
    return Skin.TextAlpha(part) or (done and RXP_DONE or 1)
end
-- The accent bar at the left of each row, made once per row. Weak keys.
---@type table<Frame, Texture>
local accents = setmetatable({}, { __mode = "k" })

---A row's accent bar: ElvUI's value colour down its left edge.
---@param row Frame
---@return Texture
function R.accentOf(row)
    local accent = accents[row]
    if not accent then
        accent = row:CreateTexture(nil, "OVERLAY")
        accent:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
        accent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
        accent:SetWidth(3)
        accent:Hide()
        accents[row] = accent
    end
    return accent
end

---A list row's accent bar in ElvUI's value colour, shown on the current step with the switch on.
---@param row Frame
---@param current boolean
local function markRow(row, current)
    local value = E.media.rgbvaluecolor
    local accent = R.accentOf(row)
    accent:SetColorTexture(value.r, value.g, value.b, 1)
    accent:SetShown(ns.db().markSteps and current)
end

---The step list's rows after RestedXP drew them (SetStep, BottomFrame.UpdateFrame): each in the
---part for its step (finished, current, ahead) with that part's style and alpha, and the current
---one marked. A row RestedXP hides (alpha 0, a step above your level) stays hidden.
local function markSteps()
    -- Nothing before a guide is loaded.
    local progress = rxp.GetGuideProgress() or 0
    for _, row in ipairs(rxp.RXPFrame.ScrollChild.framePool) do
        local step = row.step
        if step and row:GetAlpha() > 0 then
            local current = step.active == true
            local done = step.completed or step.index < progress
            local part = R.partOf(current, done)
            Skin.SetPart(row, part)
            row:SetAlpha(rowAlpha(part, done))
            markRow(row, current)
        end
    end
end

-- The v2 list's rows already given ElvUI's template; AceGUI pools them. Weak keys.
---@type table<table, true>
local skinnedItems = setmetatable({}, { __mode = "k" })

---A row of the v2 step list after RestedXP's SetRow: its own backdrop and shadow (on the row and
---its number box) hidden for ElvUI's template, its part, alpha and mark as on the v1 list.
---@param item RXPGuidesV2StepItem
local function v2Row(item)
    local frame = item.frame
    if not skinnedItems[item] then
        skinnedItems[item] = true
        Skin.Backdrop(frame, "Default", true, true, HUD)
        Skin.Backdrop(item.numberFrame, "Default", true, true, HUD)
    end
    rxp.ui.v2:SetFrameBackdropShown(frame, false)
    rxp.ui.v2:SetFrameBackdropShown(item.numberFrame, false)
    local row = item.row
    if not row then return end
    local current = row.current == true
    local part = R.partOf(current, row.complete)
    Skin.SetPart(frame, part)
    Skin.SetPart(item.numberFrame, part)
    frame:SetAlpha(rowAlpha(part, row.complete))
    markRow(frame, current)
end

---Every row of the v2 step list, after RestedXP's SetRows (which its theme updates call too).
---@param steps RXPGuidesV2Steps
local function v2Rows(steps)
    for _, item in pairs(steps.items) do
        v2Row(item)
    end
end

---The v2 window's step list: its rows, and ElvUI's scroll bar, whose art RestedXP's
---UpdateSubTheme no longer sets.
---@param steps RXPGuidesV2Steps
function R.skinV2List(steps)
    hooksecurefunc(steps, "SetRows", v2Rows)
    v2Rows(steps)
    local scroll = steps.scroll
    S:HandleScrollBar(scroll.scrollbar)
    scroll.scrollbg:Hide()
    scroll.UpdateSubTheme = function() end
    scroll.scrollbar:SetAlpha(ns.db().scrollHover and 0 or 1)
end

---Hides RestedXP's own backdrop and shadow of a v2 active step's card and title tab, which its
---UpdateSubTheme draws again.
---@param item RXPGuidesV2ActiveStep
local function hideActiveBackdrop(item)
    rxp.ui.v2:SetFrameBackdropShown(item.card, false)
    rxp.ui.v2:SetFrameBackdropShown(item.title, false)
end

-- The v2 active steps already skinned; AceGUI pools them. Weak keys.
---@type table<table, true>
local skinnedSteps = setmetatable({}, { __mode = "k" })

---After each layout of the v2 active steps: every new one (a card with a title tab) gets ElvUI's
---template in the step style, as the v1 active steps do, and a shadow round its card.
---@param container RXPGuidesV2ActiveSteps
local function v2ActiveSteps(container)
    for _, item in ipairs(container.children) do
        if item.card and not skinnedSteps[item] then
            skinnedSteps[item] = true
            hideActiveBackdrop(item)
            hooksecurefunc(item, "UpdateSubTheme", hideActiveBackdrop)
            Skin.Backdrop(item.card, "Transparent", true, false, Skin.STEPS)
            -- Not a part inside the card: the tab sits across the card's top edge, and its own
            -- backdrop is what keeps that line out of the step's name.
            Skin.Backdrop(item.title, "Transparent", true, false, Skin.STEPS)
            Skin.Shadow(item.card, Skin.STEPS)
            ns.Fonts.Watch(item.card)
        end
        if item.card then stepAlpha(item.frame) end
    end
end

---The player's v2 active steps (an RXPV2ActiveStepsFrame container), made by
---GetActiveStepsFrame on first use; AceGUI calls its LayoutFinished after each layout.
local function skinActiveSteps()
    local state = rxp.v2.state and rxp.v2.state.player[rxp.player.name]
    local container = state and state.activeStepFrame
    if not container or R.v2ActiveSteps then return end
    R.v2ActiveSteps = container
    hooksecurefunc(container, "LayoutFinished", v2ActiveSteps)
    v2ActiveSteps(container)
end

---The step list's scroll bar in ElvUI's style. RestedXP's UpdateScrollBar does nothing but put
---the theme's arrows and knob on it, on every render, through the RXPFrame table; it is replaced
---so ElvUI's stay.
local function skinScrollBar()
    S:HandleScrollBar(rxp.RXPFrame.ScrollFrame.ScrollBar)
    rxp.RXPFrame.UpdateScrollBar = function() end
end

-- The scroll bar on hover, as the Carrot tracker has its own: how often the pointer is looked
-- for, and how long the bar takes to fade in and out.
local HOVER_EVERY, FADE_IN, FADE_OUT = 0.1, 0.15, 0.4
local since, over = 0, false

---Looks a few times a second (only while the guide window shows) whether the pointer is over
---it, and fades the scroll bar in or out when that changed.
---@param _ table the driver
---@param elapsed number
local function hoverScroll(_, elapsed)
    since = since + elapsed
    if since < HOVER_EVERY then return end
    since = 0
    local window, bar = R.scrollParts()
    local now = window:IsMouseOver()
    if now == over then return end
    over = now
    if now then
        E:UIFrameFadeIn(bar, FADE_IN, bar:GetAlpha(), 1)
    else
        E:UIFrameFadeOut(bar, FADE_OUT, bar:GetAlpha(), 0)
    end
end

---The scroll bar hidden until the pointer is over the guide window, or always in sight.
local function scrollMode()
    local on = ns.db().scrollHover
    local driver = R.scrollDriver
    if driver then driver:SetShown(on) end
    over = false
    rxp.RXPFrame.ScrollFrame.ScrollBar:SetAlpha(on and 0 or 1)
    local window = R.v2Window
    if window then window.guideSteps.scroll.scrollbar:SetAlpha(on and 0 or 1) end
end

---The guide window the pointer is looked for over, and its step list's scroll bar: the v2
---window's under the v2 interface, else the v1 window's.
---@return Frame window, Slider bar
function R.scrollParts()
    local window = R.v2Window
    if window and rxp.v2:IsEnabled() then return window.frame, window.guideSteps.scroll.scrollbar end
    return rxp.RXPFrame, rxp.RXPFrame.ScrollFrame.ScrollBar
end

---Hides RestedXP's own backdrop pieces of the Active Targets window, which its UpdateSubTheme
---draws again at every theme update.
---@param window RXPGuidesMiniFrame
local function hideTargetsBackdrop(window)
    rxp.ui.v2:SetFrameBackdropShown(window.frame, false)
    rxp.ui.v2:SetFrameBackdropShown(window.title, false)
end

---The Active Targets window (RXPTargetFrame), built on first use: an RXPV2MiniFrame widget that
---draws its own backdrop of textures, not SetBackdrop. Those are hidden, and the frame and its
---title tab get ElvUI's template in ElvUI's colours.
---@param frame table
local function skinTargets(frame)
    local window = rxp.targeting.activeTargetWindow
    if not window or window.frame ~= frame then return end
    hideTargetsBackdrop(window)
    hooksecurefunc(window, "UpdateSubTheme", hideTargetsBackdrop)
    Skin.Backdrop(frame, "Transparent", true, false, HUD)
    Skin.Backdrop(window.title, "Transparent", true, true, HUD)
    Skin.Shadow(frame, HUD)
    ns.Fonts.Watch(frame)
end

function R:Load()
    rxp = LibStub("AceAddon-3.0"):GetAddon(self.ADDON, true) --[[@as RXPGuidesAddon]]
    if not rxp then return end
    color()
    rxp:RegisterTheme(theme)
    if rxp.v2:IsEnabled() then fixV2() end
    local frame = rxp.RXPFrame
    for _, key in ipairs({ "BottomFrame", "GuideName", "Footer" }) do
        Skin.Backdrop(frame[key], "Transparent", false, false, HUD)
    end
    -- RXPFrame is 3 pixels wider on each side than its step list and footer, so a shadow round it
    -- shows as a second edge beside the list; this frame covers just the two, under them.
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetPoint("TOPLEFT", frame.BottomFrame, "TOPLEFT")
    holder:SetPoint("BOTTOMRIGHT", frame.Footer, "BOTTOMRIGHT")
    holder:SetFrameLevel(math.max(frame.BottomFrame:GetFrameLevel() - 1, 0))
    -- Under the v2 interface RXPFrame stays shown with its parts hidden: the shadow goes with them.
    holder:SetShown(frame.BottomFrame:IsShown())
    frame.BottomFrame:HookScript("OnShow", function()
        holder:Show()
    end)
    frame.BottomFrame:HookScript("OnHide", function()
        holder:Hide()
    end)
    R.shadowFrame = holder
    Skin.Shadow(holder, HUD)
    R.classIcon = makeClassIcon(frame.GuideName, 16)
    frame.Footer.cog:HookScript("OnEnter", cogEnter)
    frame.Footer.cog:HookScript("OnLeave", tintCog)
    hooksecurefunc(frame, "UpdateSubTheme", art)
    hooksecurefunc(rxp, "SetStep", skinSteps)
    hooksecurefunc(rxp, "SetStep", markSteps)
    hooksecurefunc(frame.BottomFrame, "UpdateFrame", markSteps)
    hooksecurefunc(rxp, "LoadGuide", skinList)
    ns.Names.Hook(rxp)
    ns.Fonts.Watch(frame)
    skinSteps()
    skinList()
    skinScrollBar()
    -- Its OnUpdate runs only while it is shown, inside the guide window.
    R.scrollDriver = CreateFrame("Frame", nil, frame)
    R.scrollDriver:SetScript("OnUpdate", hoverScroll)
    scrollMode()
    Skin.Watch(R.TARGET_FRAMES, skinTargets)
    hooksecurefunc(rxp.v2, "GetGuideWindow", skinV2)
    skinV2()
    hooksecurefunc(rxp.v2, "GetActiveStepsFrame", skinActiveSteps)
    skinActiveSteps()
    art()
    -- RestedXP read its saved theme before this one existed.
    if active() then redraw() end
end

function R:Update()
    if not rxp then return end
    color()
    if rxp.v2:IsEnabled() then
        rxp.v2:ConvertThemes()
        fixV2()
    end
    art()
    scrollMode()
    markSteps()
    skinSteps()
    if R.v2ActiveSteps then v2ActiveSteps(R.v2ActiveSteps) end
    if R.v2Window then placeList(R.v2Window) end
    -- The v2 list drawn again with force, then its parts and marks.
    local steps = R.v2Window and R.v2Window.guideSteps
    if steps and steps.rows then steps:SetRows(steps.rows, true) end
    if active() then redraw() end
end

---Puts RestedXP on the ElvUI theme and redraws it.
function R.UseTheme()
    if not rxp then return end
    rxp.settings.profile.activeTheme = R.THEME
    redraw()
end

ns.AddAddon(R)
