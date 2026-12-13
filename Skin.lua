-- The skinning the three addons share. Their frames set their own backdrops again whenever they
-- redraw, so a skinned frame keeps a hook on SetBackdrop that puts ElvUI's template back. In
-- "keep" mode the owner's backdrop colour stays (RestedXP draws its states with it); in "force"
-- mode ElvUI's colours win every time (Loreward's parchment). The border is always ElvUI's.
-- The see-through styles apply to the HUD only, the frames that stay on screen while playing (the
-- guide window, Loreward's strip and cards, Waymark's panel); windows you open keep ElvUI's own
-- skin. In the translucent style the HUD gets a see-through backdrop at the plugin's alpha and
-- parts nested in it ("inner") none at all; in the transparent style the HUD has no backdrop or
-- shadow, only the text and the addons' own accents are left (as Eltruism's transparent chat).
-- Widgets are found by what their Blizzard template leaves on them, and each is skinned once.

local _, ns = ... ---@type string, ElvUIRXPSkinNamespace
local E = ElvUI[1]
local S = E:GetModule("Skins") ---@type ElvUISkins

local Skin = {}
ns.Skin = Skin

-- The looks the plugin offers.
Skin.styles = { elvui = "elvui", translucent = "translucent", transparent = "transparent" }
-- The step style that is the plugin's style.
Skin.SAME = "same"
-- The HUD's active steps (RestedXP's current steps), which can have a style of their own: the
-- value of `hud` for them; `true` is the rest of the HUD.
Skin.STEPS = "steps"
-- The rows of RestedXP's step list by state, each with a style of its own; a row moves from one
-- to the next as the guide goes on (Skin.SetPart).
Skin.parts = { past = "past", current = "current", future = "future" }
-- The settings of each part: its style, and its alpha (the backdrop's in the translucent style,
-- the text's in the transparent one).
local partSetting = {
    [Skin.STEPS] = "stepStyle",
    [Skin.parts.past] = "pastStyle",
    [Skin.parts.current] = "currentStyle",
    [Skin.parts.future] = "futureStyle",
}
local partAlpha = {
    [Skin.STEPS] = "stepAlpha",
    [Skin.parts.past] = "pastAlpha",
    [Skin.parts.current] = "currentAlpha",
    [Skin.parts.future] = "futureAlpha",
}
-- ElvUI's template for a frame without backdrop.
local NONE = "NoBackdrop"

-- Skinned frames, each with its template, whether ElvUI's colours are forced, whether it is nested
-- in a window, what part of the HUD it is (false outside it), and the template it has now. Weak keys.
---@type table<table, { template: string, force: boolean, inner: boolean, hud: boolean|string, current: string }>
local skinned = setmetatable({}, { __mode = "k" })
-- Frames being skinned right now, whose own hooks must not run.
local locked = setmetatable({}, { __mode = "k" })
-- Widgets already handed to ElvUI's Skins.
local handled = setmetatable({}, { __mode = "k" })
-- The windows that take a shadow, each with what part of the HUD it is (false outside). Weak keys.
---@type table<table, boolean|string>
local shadowed = setmetatable({}, { __mode = "k" })
-- The windows whose widgets are skinned, each with whether it is part of the HUD. Weak keys.
---@type table<table, boolean>
local windows = setmetatable({}, { __mode = "k" })
local updateShadow -- with the shadows, below

---The style a part of the HUD has of its own (the active steps', a list row's), nil while it is
---"same" as the plugin's.
---@param hud boolean|string?
---@return string?
local function ownStyle(hud)
    local key = partSetting[hud]
    ---@type string?
    local style = key and ns.db()[key]
    if style ~= Skin.SAME then return style end
    return nil
end

---The style a frame follows: ElvUI's outside the HUD, its part's own style (the active steps',
---a list row's) unless that is "same", else the plugin's style.
---@param hud boolean|string? what part of the HUD; nil the plugin's style
---@return string
function Skin.StyleOf(hud)
    if hud == false then return Skin.styles.elvui end
    return ownStyle(hud) or ns.db().style
end

---The backdrop alpha of a style: in the translucent style the part's own alpha when it has a style
---of its own, else the plugin's; 0 in the transparent style, nil in ElvUI's own (the template's).
---@param hud boolean|string? what part of the HUD; nil the plugin's style
---@return number?
function Skin.Alpha(hud)
    local style = Skin.StyleOf(hud)
    if style == Skin.styles.transparent then return 0 end
    if style ~= Skin.styles.translucent then return nil end
    local db = ns.db()
    ---@type number
    local own = ownStyle(hud) and db[partAlpha[hud]]
    return own or db.alpha
end

---The text alpha of a part with the transparent style of its own (its backdrop is gone, so its
---alpha is the text's); nil for any other, whose text is left as its owner draws it.
---@param hud boolean|string
---@return number?
function Skin.TextAlpha(hud)
    if ownStyle(hud) ~= Skin.styles.transparent then return nil end
    return ns.db()[partAlpha[hud]] --[[@as number]]
end

---Whether a style is the transparent one.
---@param hud boolean|string? what part of the HUD; nil the plugin's style
---@return boolean
function Skin.Transparent(hud)
    return Skin.StyleOf(hud) == Skin.styles.transparent
end

---The background colour of a template: ElvUI's faded one for "Transparent", the frame's own alpha
---(the translucent style's) over the template's.
---@param frame table
---@param template string
---@return number, number, number, number
local function templateColor(frame, template)
    local c = template == "Transparent" and E.media.backdropfadecolor or E.media.backdropcolor
    return c.r, c.g, c.b, frame.customBackdropAlpha or (template == "Transparent" and c.a) or 1
end

---Puts ElvUI's template on a keep-mode frame, then the colour it had back. The frame stays out
---of ElvUI's colour updates, which would overwrite the owner's colour.
---@param frame table
---@param template string
---@param r number? nil when the frame had no backdrop
---@param g number
---@param b number
---@param a number
local function keepColor(frame, template, r, g, b, a)
    frame:SetTemplate(template, nil, true)
    if r and template ~= NONE then frame:SetBackdropColor(r, g, b, a) end
end

---Puts ElvUI's template on a skinned frame, in the current style; in keep mode its colour from
---before comes back.
---@param frame table
local function apply(frame)
    local info = skinned[frame]
    -- Outside the HUD, ElvUI's own style whatever the setting.
    local alpha = Skin.Alpha(info.hud)
    local transparent = Skin.Transparent(info.hud)
    -- A list row with a style of its own is not a part inside the window: translucent means a
    -- see-through backdrop for it, not none.
    local inner = info.inner and not (Skin.parts[info.hud] and ownStyle(info.hud))
    info.current = (transparent or (alpha and inner)) and NONE or info.template
    -- ElvUI's SetTemplate takes this alpha over the template's.
    frame.customBackdropAlpha = not inner and alpha or nil
    locked[frame] = true
    if info.force or not frame.GetBackdropColor then
        frame:SetTemplate(info.current)
    else
        keepColor(frame, info.current, frame:GetBackdropColor())
    end
    locked[frame] = nil
end

---@param frame table
local function onSetBackdrop(frame)
    if not locked[frame] then apply(frame) end
end

---@param frame table
local function onBackdropColor(frame)
    local current = skinned[frame].current
    if locked[frame] or current == NONE then return end
    locked[frame] = true
    frame:SetBackdropColor(templateColor(frame, current))
    locked[frame] = nil
end

---@param frame table
local function onBorderColor(frame)
    if locked[frame] then return end
    locked[frame] = true
    local c = E.media.bordercolor
    frame:SetBackdropBorderColor(c.r, c.g, c.b, 1)
    locked[frame] = nil
end

---Gives a frame ElvUI's template now and every time its owner sets its backdrop again.
---@param frame table
---@param template string "Default" or "Transparent"
---@param force boolean? ElvUI's background colour over the owner's
---@param inner boolean? nested in a window: no backdrop in the translucent style
---@param hud boolean|string? part of the HUD (true, or Skin.STEPS for the active steps): follows
---the see-through styles; else always ElvUI's style
function Skin.Backdrop(frame, template, force, inner, hud)
    if skinned[frame] then return end
    skinned[frame] = {
        template = template,
        force = not not force,
        inner = not not inner,
        hud = hud or false,
        current = template,
    }
    apply(frame)
    hooksecurefunc(frame, "SetBackdrop", onSetBackdrop)
    hooksecurefunc(frame, "SetBackdropBorderColor", onBorderColor)
    if force then hooksecurefunc(frame, "SetBackdropColor", onBackdropColor) end
end

---Moves a skinned frame to another part of the HUD (a list row whose step was finished or became
---current), and puts its template on again when that changed anything.
---@param frame table
---@param hud boolean|string
function Skin.SetPart(frame, hud)
    local info = skinned[frame]
    if not info or info.hud == hud then return end
    info.hud = hud
    apply(frame)
end

---Puts ElvUI's template on every skinned frame again, and the shadows in line with the switch,
---after the media or a setting changed.
function Skin.Refresh()
    for frame in pairs(skinned) do
        apply(frame)
    end
    for frame in pairs(shadowed) do
        updateShadow(frame)
    end
end

---Whether a button is a UIPanelCloseButton: its normal texture is the red exit button.
---@param button table
---@return boolean
local function isCloseButton(button)
    ---@type table?
    local normal = button.GetNormalTexture and button:GetNormalTexture()
    return normal ~= nil and normal.GetAtlas ~= nil and normal:GetAtlas() == "RedButton-Exit"
end

local walk -- below widget

---Skins one widget by its template's marks, then the widgets inside it.
---@param hud boolean the window it is in is part of the HUD
---@param frame table
local function widget(hud, frame)
    if handled[frame] then return end
    local kind = frame:GetObjectType() ---@type string
    -- The Left, Middle and Right textures of a panel button or a drop-down menu.
    local panel = (frame.Left and frame.Middle and frame.Right) ~= nil
    if kind == "Button" and panel then
        S:HandleButton(frame)
    elseif kind == "Button" and isCloseButton(frame) then
        S:HandleCloseButton(frame)
    elseif kind == "CheckButton" and frame.Text then
        S:HandleCheckBox(frame)
    elseif kind == "Slider" and frame.GetThumbTexture then
        S:HandleSliderFrame(frame)
    elseif kind == "Frame" and panel and frame.Button then
        S:HandleDropDownBox(frame)
    elseif kind == "EditBox" and frame.SetBackdrop then
        Skin.Backdrop(frame, "Default", true, true, hud)
    else
        walk(hud, frame:GetChildren())
        return
    end
    handled[frame] = true
end

---@param hud boolean
---@param ... table
walk = function(hud, ...)
    for i = 1, select("#", ...) do
        widget(hud, (select(i, ...)))
    end
end

---Skins the widgets inside a window that are not yet.
---@param frame table
function Skin.Widgets(frame)
    walk(windows[frame] == true, frame:GetChildren())
end

-- The shadow variants: the ElvUI edit whose shadows the skinned windows get.
Skin.shadows = { eltruism = "eltruism", windtools = "windtools" }

---Whether Eltruism or WindTools is loaded, whatever its own options say.
---@return boolean
function Skin.ShadowAddonLoaded()
    return _G.ElvUI_EltreumUI ~= nil or _G.WindTools ~= nil
end

---The shadow variant in use: Eltruism's when it is loaded with its shadows on, else WindTools'
---when it is loaded with its skins and its shadows on, else none. Each only with its own option
---on, so the windows look like the rest of that edit's frames.
---@return string? variant one of Skin.shadows
function Skin.ShadowVariant()
    if _G.ElvUI_EltreumUI then
        ---@type EltruismShadowSettings
        local shadow = E.db.ElvUI_EltreumUI.skins.shadow
        if shadow.enable then return Skin.shadows.eltruism end
    end
    if _G.WindTools then
        ---@type WindToolsSkinSettings
        local skins = E.private.WT.skins
        if skins.enable and skins.shadow then return Skin.shadows.windtools end
    end
    return nil
end

---Shows a window's shadow, made the first time as the variant in use makes one (Eltruism's at its
---length and in its colour, WindTools' through its own CreateShadow); hides it with the plugin's
---switch off, no variant, or on the HUD in the transparent style, which has no box to cast one.
---A shadow once made stays in its variant's look.
---@param frame table
updateShadow = function(frame)
    local variant = ns.db().shadow and not Skin.Transparent(shadowed[frame]) and Skin.ShadowVariant()
    if not variant then
        if frame.shadow then frame.shadow:Hide() end
        return
    end
    if not frame.shadow then
        if variant == Skin.shadows.eltruism then
            local eltruism = _G.ElvUI_EltreumUI --[[@as EltruismAddon]]
            frame:CreateShadow(E.db.ElvUI_EltreumUI.skins.shadow.length)
            eltruism:ShadowColor(frame.shadow)
        else
            local windTools = _G.WindTools --[[@as WindToolsGlobal]]
            windTools[1].Modules.Skins:CreateShadow(frame)
        end
    end
    if frame.shadow then frame.shadow:Show() end
end

---Gives a window a shadow, as the ElvUI edit in use puts one round the frames it skins, and keeps
---it following the plugin's shadow switch.
---@param frame table
---@param hud boolean|string? part of the HUD (true or Skin.STEPS): no shadow in the transparent style
function Skin.Shadow(frame, hud)
    shadowed[frame] = hud or false
    updateShadow(frame)
end

-- How often an open window is looked through for widgets it gained (rows a list built).
local SWEEP_EVERY = 0.25

---A window's sweeper: a child frame, so its OnUpdate runs only while the window shows.
---@param driver table
---@param elapsed number
local function sweep(driver, elapsed)
    driver.since = driver.since + elapsed
    if driver.since < SWEEP_EVERY then return end
    driver.since = 0
    Skin.Widgets(driver:GetParent())
end

---Skins a window and its widgets, and the widgets it gains later: when it is shown, and a few
---times a second while it stays open (a list that builds rows as you search or scroll).
---@param frame table
---@param template string? with one, the window gets ElvUI's backdrop in its colours too
---@param hud boolean? part of the HUD: it and its widgets follow the see-through styles
function Skin.Window(frame, template, hud)
    windows[frame] = not not hud
    if template then Skin.Backdrop(frame, template, true, false, hud) end
    Skin.Shadow(frame, hud)
    ns.Fonts.Watch(frame)
    Skin.Widgets(frame)
    frame:HookScript("OnShow", Skin.Widgets)
    local driver = CreateFrame("Frame", nil, frame)
    driver.since = 0
    driver:SetScript("OnUpdate", sweep)
end

---Waits for named frames an addon builds on first use, and hands each to `fn` once it exists.
---Looks twice a second and stops once all are there.
---@param names string[]
---@param fn fun(frame: table)
function Skin.Watch(names, fn)
    local pending = {}
    for i, frameName in ipairs(names) do
        pending[i] = frameName
    end
    ---@param ticker FunctionContainer
    C_Timer.NewTicker(0.5, function(ticker)
        for i = #pending, 1, -1 do
            local frame = _G[pending[i]] ---@type table?
            if frame then
                ns.Log("found", pending[i])
                table.remove(pending, i)
                fn(frame)
            end
        end
        if #pending == 0 then ticker:Cancel() end
    end)
end
