-- The plugin's page in ElvUI's options (/ec > RXP Skin), in two tabs of fieldsets (General,
-- RestedXP); every option read and written by its own key in the profile, whatever group it is in.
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

---RestedXP's options do something only with its skin on and RestedXP Guides loaded.
---@return boolean
local function rxpOff()
    return not ns.db().restedxp or not C_AddOns.IsAddOnLoaded(ns.RestedXP.ADDON)
end

---An addon's switch, greyed out while that addon is not loaded.
---@param module ElvUIRXPSkinAddon
---@return fun(): boolean
local function notLoaded(module)
    return function()
        return not C_AddOns.IsAddOnLoaded(module.ADDON)
    end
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
    return style ~= ns.Skin.styles.translucent and style ~= ns.Skin.styles.transparent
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

-- Where each switch goes: its tab and fieldset.
local SWITCH_PLACES = {
    restedxp = "addons",
    loreward = "addons",
    navigator = "addons",
    waymark = "addons",
    professions = "addons",
    shadow = "look",
    fonts = "fonts",
    hideArt = "window",
    scrollHover = "window",
    nameColors = "window",
    markSteps = "list",
}

---A fieldset: an inline group with a title.
---@param ACH LibAceConfigHelper
---@param title string
---@param order number
---@return {args: table<string, table>, inline: boolean?}
local function fieldset(ACH, title, order)
    local group = ACH:Group(title, nil, order)
    group.inline = true
    return group
end

---LibElvUIPlugin calls this once ElvUI's options are loaded. The page: its description and the
---installer above two tabs. General: the addons, the look and the fonts. RestedXP (greyed out with
---its skin off): its window, its active steps, and its step list with a style and alpha per part.
function ns.InsertOptions()
    local ACH = E.Libs.ACH
    local page = ACH:Group(L.TITLE, nil, 100, "tab", get, set)
    page.args.desc = ACH:Description(L.DESC, 0)
    page.args.install = ACH:Execute(L.INSTALL_AGAIN, nil, 1, function()
        ns.Install.Queue(true)
    end)
    local general = ACH:Group(L.TAB_GENERAL, nil, 10)
    local rxp = ACH:Group(L.TAB_RESTEDXP, nil, 20, nil, nil, nil, rxpOff)
    page.args.general, page.args.rxp = general, rxp
    ---@type table<string, table>
    local sets = {
        addons = fieldset(ACH, L.SET_ADDONS, 1),
        look = fieldset(ACH, L.SET_LOOK, 2),
        fonts = fieldset(ACH, L.SET_FONTS, 3),
        window = fieldset(ACH, L.SET_WINDOW, 1),
        active = fieldset(ACH, L.SET_ACTIVE, 2),
        list = fieldset(ACH, L.SET_LIST, 3),
    }
    general.args.addons, general.args.look, general.args.fonts = sets.addons, sets.look, sets.fonts
    rxp.args.window, rxp.args.active, rxp.args.list = sets.window, sets.active, sets.list
    for order, key in ipairs(ns.SWITCHES) do
        sets[SWITCH_PLACES[key]].args[key] = ACH:Toggle(L[key .. "_TITLE"], L[key .. "_DESC"], order)
    end
    for _, module in ipairs(ns.addons) do
        sets.addons.args[module.key].disabled = notLoaded(module)
    end
    sets.look.args.shadow.disabled = noShadow
    sets.look.args.shadow.order = 30
    sets.list.args.markSteps.width = "full"
    -- The window's switches have long names: two to a line.
    for _, key in ipairs({ "hideArt", "scrollHover", "nameColors" }) do
        sets.window.args[key].width = "double"
    end
    ---@type table<string, string>
    local styles = {
        [ns.Skin.styles.elvui] = L.STYLE_ELVUI,
        [ns.Skin.styles.translucent] = L.STYLE_TRANSLUCENT,
        [ns.Skin.styles.transparent] = L.STYLE_TRANSPARENT,
    }
    sets.look.args.style = ACH:Select(L.STYLE, L.STYLE_DESC, 10, styles)
    local range = { min = 0, max = 1, step = 0.05, isPercent = true }
    sets.look.args.alpha = ACH:Range(L.ALPHA, L.ALPHA_DESC, 11, range, nil, nil, nil, notTranslucent)
    -- Each part's style with its alpha beside it, a pair to a line.
    local stepStyles = { [ns.Skin.SAME] = L.STEP_STYLE_SAME }
    for key, label in pairs(styles) do
        stepStyles[key] = label
    end
    for i, part in ipairs(ns.PARTS) do
        local key = part:upper() .. "STYLE"
        local into = part == "step" and sets.active or sets.list
        into.args[part .. "Style"] = ACH:Select(L[key], L[key .. "_DESC"], 20 + i * 2, stepStyles, nil, 2)
        into.args[part .. "Alpha"] =
            ACH:Range(L.PART_ALPHA, L.PART_ALPHA_DESC, 21 + i * 2, range, 2, nil, nil, noPartAlpha)
    end
    local fonts = sets.fonts.args ---@type table<string, table>
    -- The two switches fill the first line; font, outline and shadow the second.
    fonts.fontFromElvUI = ACH:Toggle(L.FONT_FROM_ELVUI, L.FONT_FROM_ELVUI_DESC, 21, nil, nil, 3, nil, nil, fontsOff)
    fonts.font = ACH:SharedMediaFont(L.FONT, nil, 22, nil, nil, nil, ownFontOff)
    fonts.fontStyle = ACH:FontFlags(L.FONT_STYLE, nil, 23, nil, nil, nil, ownFontOff)
    fonts.fontStyle.values = ns.outlines()
    fonts.fontShadow = ACH:Toggle(L.FONT_SHADOW, L.FONT_SHADOW_DESC, 24, nil, nil, nil, nil, nil, ownFontOff)
    E.Options.args[NAME] = page
end
