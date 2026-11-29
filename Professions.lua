-- RestedXP Professions (UI.lua): a window made at login and a setup dialog made the first time it
-- opens, both named. The window draws itself in RestedXP's theme: its backdrop and its title bar's
-- set again on every theme change, the title bar's banner a texture set then too. The window
-- stays on screen while playing, so it is part of the HUD; the setup dialog keeps ElvUI's skin.
-- Its own EllesmereUI look is left alone.

local _, ns = ... ---@type string, ElvUIRXPSkinNamespace
local S = ElvUI[1]:GetModule("Skins") ---@type ElvUISkins
local Skin = ns.Skin

---@class ElvUIRXPSkinProfessions: ElvUIRXPSkinAddon
local P = { ADDON = "RXPProfessions", key = "professions" }
ns.Professions = P

P.HUD = { "RXPProfessionsFrame" }
P.WINDOWS = { "RXPProfessionsSetup" }

---The window: ElvUI's template forced over RestedXP's colours, on it and its title bar (a part
---inside it); the banner hidden, which a new texture leaves hidden; ElvUI's close button.
---@param frame table
local function skinWindow(frame)
    local bar = frame.titleBar ---@type table
    Skin.Backdrop(frame, "Transparent", true, false, true)
    Skin.Backdrop(bar, "Transparent", true, true, true)
    bar.bg:Hide()
    S:HandleCloseButton(frame.closeButton)
    Skin.Shadow(frame, true)
    ns.Fonts.Watch(frame)
end

---@param frame table
local function skinSetup(frame)
    Skin.Window(frame, "Transparent")
end

function P:Load()
    Skin.Watch(self.HUD, skinWindow)
    Skin.Watch(self.WINDOWS, skinSetup)
end

-- ElvUI keeps the colours of templates it made up to date itself.
function P:Update() end

ns.AddAddon(P)
