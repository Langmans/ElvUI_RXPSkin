-- The plugin's page in ElvUI's options (/ec > RXP Skin): a switch per addon, RestedXP's banners,
-- the shadows, the style, the active steps' own style and the alpha, and the fonts, read and written by key in the profile.
-- Switching a skin or the fonts off asks for a reload, which is what takes it off; everything else
-- applies at once.

local NAME, ns = ... ---@type string, ElvUIRXPSkinNamespace
local E = ElvUI[1]
local L = LibStub("AceLocale-3.0"):GetLocale(NAME)

---@param info string[]
---@return boolean|string|number
local function get(info)
    return ns.db()[info[#info]] --[[@as boolean|string|number]]
end

-- The switches that take effect both ways at once; switching off any other skin needs a reload.
-- Names coloured stay so until RestedXP builds that text again.
local live = {
    hideArt = true,
    scrollHover = true,
    markSteps = true,
    nameColors = true,
    shadow = true,
    fontShadow = true,
    fontFromElvUI = true,
}

---@param info string[]
---@param value boolean|string|number
local function set(info, value)
    local key = info[#info]
    ns.db()[key] = value
    if value == false and not live[key] then E:StaticPopup_Show("CONFIG_RL") end
    ns.Update()
end

---@return boolean
local function rxpOff()
    return not ns.db().restedxp
end

---The shadow switch does something only with Eltruism or WindTools loaded. In the transparent
---style the windows you open still have one.
---@return boolean
local function noShadow()
    return not ns.Skin.ShadowAddonLoaded()
end

---The alpha slider does something only in the translucent style.
---@return boolean
local function notTranslucent()
    return ns.db().style ~= ns.Skin.styles.translucent
end

---A part's alpha does something only with a see-through style of its own: the backdrop's when
---translucent, the text's when transparent.
---@param info string[] its option's path, ending in "<part>Alpha"
---@return boolean
local function noPartAlpha(info)
    local part = info[#info]:sub(1, -6)
    local style = ns.db()[part .. "Style"] ---@type string
    return not ns.db().restedxp or (style ~= ns.Skin.styles.translucent and style ~= ns.Skin.styles.transparent)
end

---@return boolean
local function fontsOff()
    return not ns.db().fonts
end

---The plugin's own font choice counts only while it does not follow ElvUI's font.
---@return boolean
local function ownFontOff()
    return not ns.db().fonts or ns.db().fontFromElvUI
end

---LibElvUIPlugin calls this once ElvUI's options are loaded.
function ns.InsertOptions()
    local ACH = E.Libs.ACH
    local page = ACH:Group(L.TITLE, nil, 100, nil, get, set)
    local args = page.args
    args.desc = ACH:Description(L.DESC, 0)
    for order, key in ipairs(ns.SWITCHES) do
        args[key] = ACH:Toggle(L[key .. "_TITLE"], L[key .. "_DESC"], order, nil, nil, "full")
    end
    args.hideArt.disabled = rxpOff
    args.scrollHover.disabled = rxpOff
    args.markSteps.disabled = rxpOff
    args.nameColors.disabled = rxpOff
    args.shadow.disabled = noShadow
    ---@type table<string, string>
    local styles = {
        [ns.Skin.styles.elvui] = L.STYLE_ELVUI,
        [ns.Skin.styles.translucent] = L.STYLE_TRANSLUCENT,
        [ns.Skin.styles.transparent] = L.STYLE_TRANSPARENT,
    }
    args.style = ACH:Select(L.STYLE, L.STYLE_DESC, 10, styles)
    local stepStyles = { [ns.Skin.SAME] = L.STEP_STYLE_SAME }
    for key, label in pairs(styles) do
        stepStyles[key] = label
    end
    local range = { min = 0, max = 1, step = 0.05, isPercent = true }
    args.alpha = ACH:Range(L.ALPHA, L.ALPHA_DESC, 11, range, nil, nil, nil, notTranslucent)
    -- Each part's style with its alpha beside it.
    for i, part in ipairs(ns.PARTS) do
        local key = part:upper() .. "STYLE"
        args[part .. "Style"] =
            ACH:Select(L[key], L[key .. "_DESC"], 10 + i * 2, stepStyles, nil, nil, nil, nil, rxpOff)
        args[part .. "Alpha"] =
            ACH:Range(L.PART_ALPHA, L.PART_ALPHA_DESC, 11 + i * 2, range, nil, nil, nil, noPartAlpha)
    end
    -- The fonts, below the styles.
    args.fonts.order = 20
    args.fontFromElvUI = ACH:Toggle(L.FONT_FROM_ELVUI, L.FONT_FROM_ELVUI_DESC, 21, nil, nil, "full", nil, nil, fontsOff)
    args.font = ACH:SharedMediaFont(L.FONT, nil, 22, nil, nil, nil, ownFontOff)
    args.fontStyle = ACH:FontFlags(L.FONT_STYLE, nil, 23, nil, nil, nil, ownFontOff)
    args.fontStyle.values = ns.outlines()
    args.fontShadow = ACH:Toggle(L.FONT_SHADOW, L.FONT_SHADOW_DESC, 24, nil, nil, nil, nil, nil, ownFontOff)
    args.install = ACH:Execute(L.INSTALL_AGAIN, nil, 30, function()
        ns.Install.Queue(true)
    end)
    E.Options.args[NAME] = page
end
