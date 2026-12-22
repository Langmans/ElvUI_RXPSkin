-- The plugin on a simulated client (tests/wow.lua): its page in ElvUI's options, the first-run
-- installer and the API for other plugins, and the skins for RestedXP Guides, Loreward and
-- RestedXP Navigator.

---A frame's shadow as far as the tests look at it, or nil when it has none showing.
---@param frame table
---@return table?
local function shadowOf(frame)
    local s = frame.shadow
    if not s or not s:IsShown() then return nil end
    return { length = s.length, colored = s.colored, wind = s.wind }
end

---@param c table an ElvUI colour
---@param a number? the alpha expected, default the colour's own or 1
---@return number[]
local function rgba(c, a)
    return { c.r, c.g, c.b, a or c.a or 1 }
end

describe("the plugin", function()
    it("registers with LibElvUIPlugin under its folder name and adds its module", function()
        local client = NewClient()
        assert.equals("ElvUI_RXPSkin", client.plugin)
        assert.equals("ElvUI_RXPSkin", client.registered)
    end)

    it("loads only with one of the addons it skins, after ElvUI", function()
        local client = NewClient()
        assert.equals("1", TOC_METADATA.LoadOnDemand)
        assert.equals("ElvUI", TOC_METADATA.RequiredDeps)
        local loadWith = {}
        for addon in TOC_METADATA.LoadWith:gmatch("[^,%s]+") do
            loadWith[#loadWith + 1] = addon
        end
        local skinned = {}
        for _, module in ipairs(client.ns.addons) do
            skinned[#skinned + 1] = module.ADDON
        end
        table.sort(loadWith)
        table.sort(skinned)
        assert.same(skinned, loadWith)
    end)

    it("takes every name others see from its folder", function()
        local client = NewClient({ name = "Tester" })
        assert.equals("Tester", client.plugin)
        assert.is_table(client.E.db.Tester)
        assert.is_table(client.E.private.Tester)
        assert.is_table(_G.Tester)
        assert.is_table(client:LoadOptions())
    end)

    it("skins all three addons by default and hides RestedXP's banners", function()
        local db = NewClient():Db()
        local expected = {
            restedxp = true,
            loreward = true,
            navigator = true,
            waymark = true,
            professions = true,
            hideArt = true,
            scrollHover = true,
            markSteps = true,
            nameColors = true,
            shadow = true,
            style = "elvui",
            stepStyle = "same",
            pastStyle = "same",
            currentStyle = "same",
            futureStyle = "same",
            stepAlpha = 0.8,
            pastAlpha = 0.5,
            currentAlpha = 1,
            futureAlpha = 0.8,
            alpha = 0.5,
            -- ElvUI's general font and its style (OUTLINE here), without a shadow.
            fonts = true,
            fontFromElvUI = true,
            font = "PT Sans Narrow",
            fontStyle = "OUTLINE",
            fontShadow = false,
        }
        assert.same(expected, db)
    end)
end)

describe("the installer", function()
    it("is queued once, a moment after login, on a character that never ran it", function()
        local client = NewClient()
        assert.equals(0, #client.PI.queue)
        client:RunDelays()
        assert.equals(1, #client.PI.queue)
        assert.equals("ElvUI_RXPSkin", client.PI.queue[1].Name)
    end)

    it("is not queued once it ran", function()
        local client = NewClient({ installed = true })
        client:RunDelays()
        assert.equals(0, #client.PI.queue)
    end)

    it("is not queued with none of its addons loaded, but opens from its button", function()
        local client = NewClient({ rxp = false, loreward = false, waymark = false })
        client:RunDelays()
        assert.equals(0, #client.PI.queue)
        client:LoadOptions().args.install.func()
        assert.equals(1, #client.PI.queue)
    end)

    it("waits for ElvUI's own installer", function()
        local client = NewClient({ elvuiInstalled = false })
        client:RunDelays()
        assert.equals(0, #client.PI.queue)
    end)

    it("has a page per loaded addon between its welcome and its end", function()
        local client = NewClient()
        client:RunDelays()
        assert.equals(6, #client.PI.queue[1].Pages)
        client = NewClient({ loreward = false, navigator = false, waymark = false })
        client:RunDelays()
        assert.equals(3, #client.PI.queue[1].Pages)
    end)

    it("puts RestedXP on the ElvUI theme, or leaves it be", function()
        local client = NewClient()
        client:RunDelays()
        local frame = client:InstallPage(2)
        assert.is_true(frame.Option1.shown and frame.Option2.shown)
        local renders = client.rxp.renders
        client:Click(1)
        assert.equals("ElvUI", client.rxp.settings.profile.activeTheme)
        assert.is_true(client:Db().restedxp)
        assert.equals(renders + 1, client.rxp.renders)

        client = NewClient({ rxpTheme = "RXP Green" })
        client:RunDelays()
        client:InstallPage(2)
        client:Click(2)
        assert.equals("RXP Green", client.rxp.settings.profile.activeTheme)
        assert.is_false(client:Db().restedxp)
    end)

    it("turns the Loreward, Navigator and Waymark skins on or off", function()
        local client = NewClient()
        client:RunDelays()
        client:InstallPage(3)
        client:Click(2)
        assert.is_false(client:Db().loreward)
        client:InstallPage(4)
        client:Click(2)
        assert.is_false(client:Db().navigator)
        client:InstallPage(4)
        client:Click(1)
        assert.is_true(client:Db().navigator)
        client:InstallPage(5)
        client:Click(2)
        assert.is_false(client:Db().waymark)
    end)

    it("is done on its last page, which offers a reload", function()
        local client = NewClient()
        client:RunDelays()
        client:InstallPage(6)
        client:Click(1)
        assert.is_true(client.E.private.ElvUI_RXPSkin.installed)
        assert.is_true(client.reloaded)
    end)

    it("can be skipped on its first page", function()
        local client = NewClient()
        client:RunDelays()
        local frame = client:InstallPage(1)
        assert.is_true(frame.Option1.shown)
        client:Click(1)
        assert.is_true(client.E.private.ElvUI_RXPSkin.installed)
        assert.is_nil(client.reloaded)
    end)
end)

describe("the API for other plugins", function()
    it("sets the known switches, ignores the rest, and counts as the installer", function()
        local client = NewClient()
        local api = _G.ElvUI_RXPSkin
        assert.is_false(api:IsInstalled())
        api:Configure({ loreward = false, hideArt = false, navigator = "no", shadow = false, bogus = true })
        local db = client:Db()
        assert.same(
            { true, false, true, false, false },
            { db.restedxp, db.loreward, db.navigator, db.hideArt, db.shadow }
        )
        assert.is_nil(db.bogus)
        assert.is_true(api:IsInstalled())
        client:RunDelays()
        assert.equals(0, #client.PI.queue)
    end)

    it("puts RestedXP on the ElvUI theme when asked to", function()
        local client = NewClient()
        _G.ElvUI_RXPSkin:Configure({ rxpTheme = true })
        assert.equals("ElvUI", client.rxp.settings.profile.activeTheme)
    end)

    it("works without a table and without RestedXP", function()
        NewClient({ rxp = false })
        _G.ElvUI_RXPSkin:Configure()
        _G.ElvUI_RXPSkin:Configure({ rxpTheme = true })
        assert.is_true(_G.ElvUI_RXPSkin:IsInstalled())
    end)

    it("shows the installer again", function()
        local client = NewClient({ installed = true })
        _G.ElvUI_RXPSkin:ShowInstaller()
        assert.equals(1, #client.PI.queue)
    end)
end)

describe("the options page", function()
    it("is a page in ElvUI's options with a switch per addon", function()
        local client = NewClient()
        local page = client:LoadOptions()
        assert.equals("group", page.type)
        for _, key in ipairs({ "restedxp", "loreward", "navigator", "waymark", "hideArt", "scrollHover", "shadow" }) do
            assert.equals("toggle", client:Option(key).type)
            assert.is_true(page.get({ key }))
        end
    end)

    it("groups its options in two tabs of fieldsets, the description and installer above them", function()
        local page = NewClient():LoadOptions()
        assert.equals("tab", page.childGroups)
        assert.equals("description", page.args.desc.type)
        assert.equals("execute", page.args.install.type)
        -- Each tab's fieldsets (inline groups) and what is in them.
        local layout = {
            general = {
                addons = { "restedxp", "loreward", "navigator", "waymark", "professions" },
                look = { "style", "alpha", "shadow" },
                fonts = { "fonts", "fontFromElvUI", "font", "fontStyle", "fontShadow" },
            },
            rxp = {
                window = { "hideArt", "scrollHover", "nameColors" },
                active = { "stepStyle", "stepAlpha" },
                list = {
                    "markSteps",
                    "pastStyle",
                    "pastAlpha",
                    "currentStyle",
                    "currentAlpha",
                    "futureStyle",
                    "futureAlpha",
                },
            },
        }
        for tabKey, fieldsets in pairs(layout) do
            local tab = page.args[tabKey]
            assert.equals("group", tab.type)
            for setKey, keys in pairs(fieldsets) do
                local fieldset = tab.args[setKey]
                assert.is_true(fieldset.inline)
                local names = {}
                for name in pairs(fieldset.args) do
                    names[#names + 1] = name
                end
                table.sort(names)
                table.sort(keys)
                assert.same(keys, names)
            end
        end
    end)

    it("orders a fieldset as it reads: the style first, its alpha, then the shadows", function()
        local look = NewClient():LoadOptions().args.general.args.look.args
        assert.is_true(look.style.order > 0)
        assert.is_true(look.style.order < look.alpha.order and look.alpha.order < look.shadow.order)
        -- The window's switches wide enough for their names, two to a line.
        local window = NewClient():LoadOptions().args.rxp.args.window.args
        assert.equals("double", window.hideArt.width)
    end)

    it("greys out the RestedXP tab while RestedXP's skin is off", function()
        local client = NewClient()
        local page = client:LoadOptions()
        assert.is_false(page.args.rxp.disabled())
        client:Set("restedxp", false)
        assert.is_true(page.args.rxp.disabled())
    end)

    it("greys out the switch of an addon that is not loaded, and the RestedXP tab without RestedXP", function()
        local client = NewClient({ loreward = false })
        local addons = client:LoadOptions().args.general.args.addons.args
        assert.is_true(addons.loreward.disabled())
        assert.is_true(addons.professions.disabled())
        assert.is_false(addons.restedxp.disabled())
        assert.is_false(addons.waymark.disabled())
        local page = NewClient({ rxp = false }):LoadOptions()
        assert.is_true(page.args.rxp.disabled())
        assert.is_true(page.args.general.args.addons.args.restedxp.disabled())
    end)

    it("asks for a reload when a skin is turned off, not when one is turned on", function()
        local client = NewClient()
        client:Set("loreward", false)
        assert.same({ "CONFIG_RL" }, client.popups)
        client:Set("loreward", true)
        assert.same({ "CONFIG_RL" }, client.popups)
    end)

    it("runs the installer again from its button", function()
        local client = NewClient({ installed = true })
        client:LoadOptions().args.install.func()
        assert.equals(1, #client.PI.queue)
    end)

    it("is not built without ElvUI_Options", function()
        assert.is_nil(NewClient({ noOptions = true }).E.Options)
    end)
end)

describe("RestedXP Guides", function()
    it("gets an ElvUI theme in ElvUI's colours and font", function()
        local client = NewClient()
        local theme = client.rxp.themes.ElvUI
        local m = client.E.media
        assert.same(rgba(m.backdropfadecolor), theme.background)
        assert.same(rgba(m.backdropcolor), theme.bottomFrameBG)
        assert.same(rgba(m.rgbvaluecolor, 0.5), theme.bottomFrameHighlight)
        assert.same(rgba(m.rgbvaluecolor), theme.mapPins)
        -- The plugin's font (ElvUI's general one by default); ElvUI's own file with the fonts off.
        assert.equals("Fonts\\SharedMedia\\PT Sans Narrow.ttf", theme.font)
        assert.equals(m.blankTex, theme.bgTextures.edge)
        assert.is_true(theme.applicable)
    end)

    it("draws with it at once when RestedXP had it saved", function()
        local client = NewClient({ rxpTheme = "ElvUI" })
        assert.equals(client.rxp.themes.ElvUI, client.rxp.activeTheme)
    end)

    it("follows ElvUI's colours when they change", function()
        local client = NewClient({ rxpTheme = "ElvUI" })
        local theme = client.rxp.themes.ElvUI
        local background = theme.background
        client.E.media.backdropfadecolor = { r = 0.3, g = 0.2, b = 0.1, a = 0.5 }
        local renders = client.rxp.renders
        client.E:UpdateMedia()
        assert.equals(background, theme.background)
        assert.same({ 0.3, 0.2, 0.1, 0.5 }, theme.background)
        assert.equals(renders + 1, client.rxp.renders)
        -- SharedMedia announcing a font changes nothing of ElvUI's own.
        client.E:UpdateMedia("font")
        assert.equals(renders + 1, client.rxp.renders)
    end)

    it("leaves RestedXP's window alone on a colour change while another theme is on", function()
        local client = NewClient()
        local renders = client.rxp.renders
        client.E:UpdateMedia()
        assert.equals(renders, client.rxp.renders)
    end)

    it("gives the v2 copy ElvUI's border colour and a one-pixel edge", function()
        local client = NewClient({ v2 = true })
        local v2 = client.rxp.v2.themes.ElvUI
        local border = rgba(client.E.media.bordercolor)
        assert.same(border, v2.borderColors.common)
        assert.same(border, v2.borderColors.commonEdge)
        assert.equals(client.E.mult, v2.edge.edgeSize)
        client.E.media.bordercolor = { r = 0.5, g = 0.5, b = 0.5 }
        client.E:UpdateMedia()
        assert.same({ 0.5, 0.5, 0.5, 1 }, client.rxp.v2.themes.ElvUI.borderColors.common)
    end)

    it("puts the guide window's frames in ElvUI's template, RestedXP's colour kept", function()
        local client = NewClient({ rxpTheme = "ElvUI" })
        local frame = client.rxp.RXPFrame
        for _, key in ipairs({ "BottomFrame", "GuideName", "Footer" }) do
            assert.equals("Transparent", frame[key].template)
            assert.equals(client.E.media.blankTex, frame[key].backdrop.edgeFile)
            assert.same(rgba(client.E.media.bordercolor), frame[key].borderColor)
        end
        -- RestedXP sets its backdrop again on the next render: ElvUI's comes back.
        client.rxp:UpdateTheme()
        assert.equals(client.E.media.blankTex, frame.BottomFrame.backdrop.edgeFile)
        assert.same(client.rxp.themes.ElvUI.background, frame.BottomFrame.backdropColor)
        assert.is_true(frame.BottomFrame.ignoreUpdates)
    end)

    it("skins the active steps and the step list as RestedXP builds them", function()
        local client = NewClient()
        client.rxp.SetStep(2)
        local pool = client.rxp.RXPFrame.CurrentStepFrame.framePool
        assert.equals("Transparent", pool[2].template)
        assert.equals("Transparent", pool[2].number.template)
        client.rxp:LoadGuide(3)
        local list = client.rxp.RXPFrame.ScrollChild.framePool[3]
        assert.equals("Default", list.template)
        assert.same(client.rxp.colors.bottomFrameBG, list.backdropColor)
    end)

    it("skins the step list's scroll bar, and RestedXP no longer puts its own art back", function()
        local client = NewClient()
        local bar = client.rxp.RXPFrame.ScrollFrame.ScrollBar
        assert.equals("ScrollBar", bar.handled)
        local themed = bar.themed
        client.rxp:UpdateTheme()
        assert.equals(themed, bar.themed)
    end)

    ---A guide of four steps at step 3: step 1 finished, step 2 passed, step 3 active.
    ---@param client table
    ---@return table[] rows
    local function guideAtStep3(client)
        local rxp = client.rxp
        rxp:LoadGuide(4)
        local steps = rxp.currentGuide.steps
        steps[1].completed = true
        steps[3].active = true
        rxp.progress = 3
        rxp.SetStep(1)
        return rxp.RXPFrame.ScrollChild.framePool
    end

    it("marks the current step in the list with a stripe, the rows as RestedXP draws them", function()
        local client = NewClient()
        local rows = guideAtStep3(client)
        local alphas = {}
        for i, row in ipairs(rows) do
            alphas[i] = row:GetAlpha()
        end
        -- RestedXP's own: finished and passed steps at half.
        assert.same({ 0.5, 0.5, 1, 1 }, alphas)
        local value = client.E.media.rgbvaluecolor
        local accent = client.ns.RestedXP.accentOf(rows[3])
        assert.is_true(accent:IsShown())
        assert.same({ value.r, value.g, value.b, 1 }, accent.color)
        assert.is_false(client.ns.RestedXP.accentOf(rows[4]):IsShown())
        assert.same({ 1, 1, 1 }, rows[3].number.text.color)
    end)

    it("keeps the stripe when RestedXP updates the list, a hidden step still hidden", function()
        local client = NewClient()
        local rows = guideAtStep3(client)
        rows[4].hidden = true
        client.rxp.RXPFrame.BottomFrame.UpdateFrame()
        assert.same(
            { 0.5, 0.5, 1, 0 },
            { rows[1]:GetAlpha(), rows[2]:GetAlpha(), rows[3]:GetAlpha(), rows[4]:GetAlpha() }
        )
        assert.is_true(client.ns.RestedXP.accentOf(rows[3]):IsShown())
    end)

    it("takes the stripe off with its switch off, at once", function()
        local client = NewClient()
        local rows = guideAtStep3(client)
        client:Set("markSteps", false)
        assert.is_false(client.ns.RestedXP.accentOf(rows[3]):IsShown())
        assert.same(
            { 0.5, 0.5, 1, 1 },
            { rows[1]:GetAlpha(), rows[2]:GetAlpha(), rows[3]:GetAlpha(), rows[4]:GetAlpha() }
        )
        assert.same({}, client.popups)
    end)

    it("redraws RestedXP on a change without loading its guide again", function()
        -- A reload rebuilds the list: quest names wait on the server, some steps hide meanwhile.
        local client = NewClient({ rxpTheme = "ElvUI" })
        local rows = guideAtStep3(client)
        client:Set("scrollHover", false)
        client.E.media.backdropcolor = { r = 0.3, g = 0.2, b = 0.1 }
        client.E:UpdateMedia()
        assert.equals(0, client.rxp.guideReloads)
        -- The list's rows, coloured when the guide loaded, take the new colour.
        assert.same({ 0.3, 0.2, 0.1, 1 }, rows[2].backdropColor)
    end)

    it("shows the step list's scroll bar only while the pointer is over the guide window", function()
        local client = NewClient()
        local frame = client.rxp.RXPFrame
        local bar = frame.ScrollFrame.ScrollBar
        local driver = client.ns.RestedXP.scrollDriver
        assert.equals(0, bar:GetAlpha())
        assert.equals(frame, driver.parent)
        frame.mouseOver = true
        driver.scripts.OnUpdate(driver, 0.2)
        assert.same({ "in", 0.15, 0, 1 }, client.fades[#client.fades])
        local fades = #client.fades
        driver.scripts.OnUpdate(driver, 0.2)
        assert.equals(fades, #client.fades)
        frame.mouseOver = false
        driver.scripts.OnUpdate(driver, 0.05)
        assert.equals(fades, #client.fades) -- a tenth of a second between looks
        driver.scripts.OnUpdate(driver, 0.06)
        assert.same({ "out", 0.4, 1, 0 }, client.fades[#client.fades])
    end)

    it("keeps the scroll bar in sight with its switch off, at once", function()
        local client = NewClient()
        local bar = client.rxp.RXPFrame.ScrollFrame.ScrollBar
        local driver = client.ns.RestedXP.scrollDriver
        client:Set("scrollHover", false)
        assert.equals(1, bar:GetAlpha())
        assert.is_false(driver:IsShown())
        assert.same({}, client.popups)
        client:Set("scrollHover", true)
        assert.equals(0, bar:GetAlpha())
        assert.is_true(driver:IsShown())
    end)

    it("skins the Active Targets window and its title once RestedXP builds them", function()
        local client = NewClient({ eltruism = true })
        local f, window = client:RXPTargetFrame()
        assert.is_nil(f.template)
        client:Tick()
        assert.equals("Transparent", f.template)
        assert.equals("Transparent", window.title.template)
        assert.same(rgba(client.E.media.backdropfadecolor), f.backdropColor)
        assert.is_table(f.shadow)
        -- RestedXP's own backdrop pieces are hidden, also after it draws the window again.
        for _, part in ipairs({ f, window.title }) do
            assert.is_false(part.rxpBackground:IsShown())
            assert.is_false(part.rxpBorder:IsShown())
        end
        window:UpdateTheme()
        assert.is_false(f.rxpBackground:IsShown())
        assert.is_false(window.title.rxpShadow:IsShown())
    end)

    it("skins RestedXP's v2 guide window once RestedXP makes it", function()
        -- Made after the plugin loaded: v2 switched on in RestedXP's settings while playing.
        local client = NewClient({ eltruism = true })
        client.rxp.settings.profile.enableV2Interface = true
        local window = client.rxp.v2:GetGuideWindow()
        assert.equals("Transparent", window.upperFrame.template)
        assert.equals("Transparent", window.guideStepsFrame.template)
        assert.is_table(window.frame.shadow)
        -- RestedXP's own backdrops and footer background are hidden, also after it draws again.
        for _ = 1, 2 do
            for _, part in ipairs({ window.upperFrame, window.guideNameFrame, window.guideStepsFrame }) do
                assert.is_false(part.rxpBackground:IsShown())
                assert.is_false(part.rxpBorder:IsShown())
                assert.is_false(part.rxpShadow:IsShown())
            end
            assert.is_false(window.footerBackground:IsShown())
            window:UpdateTheme()
        end
        -- Made once: a second call finds the same window.
        assert.equals(window, client.rxp.v2:GetGuideWindow())
    end)

    ---The v2 window with a guide in its step list: step 1 finished, 2 current, 3 ahead, 4 hidden.
    ---@param client table
    ---@return table window, table[] items
    local function v2List(client)
        local window = client.rxp.v2:GetGuideWindow()
        window.guideSteps:SetRows({
            { index = 1, complete = true },
            { index = 2, current = true },
            { index = 3 },
            { index = 4, hidden = true },
        })
        return window, window.guideSteps.items
    end

    it("skins the v2 step list's rows: ElvUI's backdrop, not RestedXP's border and shadow", function()
        local client = NewClient({ v2 = true })
        local window, items = v2List(client)
        for _ = 1, 2 do
            for _, part in ipairs({ items[1].frame, items[1].numberFrame, items[3].frame }) do
                assert.equals("Default", part.template)
                assert.is_false(part.rxpBackground:IsShown())
                assert.is_false(part.rxpBorder:IsShown())
                assert.is_false(part.rxpShadow:IsShown())
            end
            window:UpdateTheme()
        end
    end)

    it("marks the current step in the v2 list with a stripe, the rows as RestedXP draws them", function()
        local client = NewClient({ v2 = true })
        local window, items = v2List(client)
        local value = client.E.media.rgbvaluecolor
        local accentOf = client.ns.RestedXP.accentOf
        for _ = 1, 2 do
            assert.same(
                { 0.5, 1, 1 },
                { items[1].frame:GetAlpha(), items[2].frame:GetAlpha(), items[3].frame:GetAlpha() }
            )
            assert.is_true(accentOf(items[2].frame):IsShown())
            assert.same({ value.r, value.g, value.b, 1 }, accentOf(items[2].frame).color)
            assert.is_false(accentOf(items[3].frame):IsShown())
            assert.same({ 1, 0.82, 0 }, items[2].number.color)
            window:UpdateTheme()
        end
        client:Set("markSteps", false)
        assert.same({ 0.5, 1, 1 }, { items[1].frame:GetAlpha(), items[2].frame:GetAlpha(), items[3].frame:GetAlpha() })
        assert.is_false(accentOf(items[2].frame):IsShown())
        assert.same({}, client.popups)
    end)

    it("gives the v2 step list ElvUI's scroll bar, shown on hover", function()
        local client = NewClient({ v2 = true })
        local window = client.rxp.v2:GetGuideWindow()
        local scroll = window.guideSteps.scroll
        local bar = scroll.scrollbar
        assert.equals("ScrollBar", bar.handled)
        assert.is_false(scroll.scrollbg:IsShown())
        -- RestedXP no longer puts its own art on it.
        local themed = scroll.themed
        window:UpdateTheme()
        assert.equals(themed, scroll.themed)
        assert.equals(0, bar:GetAlpha())
        client:Set("scrollHover", false)
        assert.equals(1, bar:GetAlpha())
    end)

    it("skins RestedXP's v2 active steps as they come: card and title, not RestedXP's border", function()
        local client = NewClient({ v2 = true, eltruism = true })
        local first = client:V2ActiveStep()
        local second = client:V2ActiveStep()
        for _, item in ipairs({ first, second }) do
            for _ = 1, 2 do
                assert.equals("Transparent", item.card.template)
                assert.equals("Transparent", item.title.template)
                assert.is_table(item.card.shadow)
                for _, part in ipairs({ item.card, item.title }) do
                    assert.is_false(part.rxpBackground:IsShown())
                    assert.is_false(part.rxpBorder:IsShown())
                    assert.is_false(part.rxpShadow:IsShown())
                end
                item:UpdateTheme()
            end
        end
        -- Laid out again: each item skinned once.
        client.rxp.v2:GetActiveStepsFrame("Tester"):LayoutFinished()
    end)

    it("starts the v2 step list a little lower in the transparent style, away from the header's text", function()
        local client = NewClient({ v2 = true, db = { style = "transparent" } })
        local window = client.rxp.v2:GetGuideWindow()
        local list, frame = window.guideSteps.frame, window.guideStepsFrame
        for _ = 1, 2 do
            assert.same({ "TOPLEFT", frame, "TOPLEFT", 2, -8 }, list.points[1])
            assert.same({ "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 16 }, list.points[2])
            window:UpdateTheme()
        end
        -- With a backdrop on the header, where RestedXP puts it.
        client:Set("style", "elvui")
        assert.same({ "TOPLEFT", frame, "TOPLEFT", 2, -2 }, list.points[1])
    end)

    it("leaves no shadow of the v1 window behind with v2 on", function()
        -- RXPFrame stays shown under v2; only its parts are hidden.
        local client = NewClient()
        local holder = client.ns.RestedXP.shadowFrame
        assert.is_true(holder:IsShown())
        client.rxp.v2:DisableLegacyGuideWindow()
        assert.is_false(holder:IsShown())
        -- Back to v1: the step list shows again, and the shadow with it.
        client.rxp.RXPFrame.BottomFrame:Show()
        assert.is_true(holder:IsShown())
        client = NewClient({ v2 = true })
        assert.is_false(client.ns.RestedXP.shadowFrame:IsShown())
    end)

    it("gives the v2 guide window ElvUI's art: no banner, the class icon, tinted buttons", function()
        -- With v2 on at login the window is there before the plugin loads.
        local client = NewClient({ v2 = true })
        local window = client.rxp.v2:GetGuideWindow()
        local value = client.E.media.rgbvaluecolor
        local holder = client.ns.RestedXP.v2ClassIcon
        for _ = 1, 2 do
            assert.is_false(window.banner:IsShown())
            assert.is_false(window.iconLogo:IsShown())
            assert.is_false(window.classIcon:IsShown())
            assert.is_true(holder:IsShown())
            for _, button in ipairs({ window.settingsButton, window.guideSelectButton }) do
                assert.same({ value.r, value.g, value.b, 1 }, button:GetNormalTexture().color)
            end
            window:UpdateTheme()
        end
        assert.equals(window.header, holder.parent)
        local cog = window.settingsButton
        cog.scripts.OnEnter(cog)
        assert.same({ 1, 1, 1, 1 }, cog:GetNormalTexture().color)
        client:Set("hideArt", false)
        assert.is_true(window.banner:IsShown())
        assert.is_true(window.iconLogo:IsShown())
        assert.is_false(holder:IsShown())
        assert.is_false(cog:GetNormalTexture().desaturated)
    end)

    it("hides the banners behind the guide name and footer, unless told not to", function()
        local client = NewClient()
        local frame = client.rxp.RXPFrame
        assert.is_false(frame.GuideName.bg:IsShown())
        assert.is_false(frame.Footer.bg:IsShown())
        client:Set("hideArt", false)
        assert.is_true(frame.GuideName.bg:IsShown())
        client:Set("hideArt", true)
        assert.is_false(frame.Footer.bg:IsShown())
    end)

    it("puts the player's class icon in an ElvUI frame where RestedXP's logo was", function()
        local client = NewClient()
        local guideName = client.rxp.RXPFrame.GuideName
        assert.is_false(guideName.icon:IsShown())
        assert.is_false(guideName.classIcon:IsShown())
        local holder = client.ns.RestedXP.classIcon
        assert.equals(guideName, holder.parent)
        assert.same({ "CENTER", guideName, "LEFT", 16, 0 }, holder.points[1])
        assert.equals("Default", holder.template)
        assert.is_true(holder:IsShown())
        local icon = holder.icon
        assert.equals("Interface\\WorldStateFrame\\Icons-Classes", icon.file)
        -- The warrior's cell, its round edge cropped.
        assert.same({ 0.02, 0.23, 0.02, 0.23 }, icon.coords)
        -- RestedXP sets its logo again on a render: it stays hidden.
        client.rxp:UpdateTheme()
        guideName.icon:Show()
        client.rxp:UpdateTheme()
        assert.is_false(guideName.icon:IsShown())
    end)

    it("tints the settings cog in ElvUI's value colour, white under the pointer", function()
        local client = NewClient()
        local cog = client.rxp.RXPFrame.Footer.cog
        local texture = cog:GetNormalTexture()
        local value = client.E.media.rgbvaluecolor
        assert.is_true(texture.desaturated)
        assert.same({ value.r, value.g, value.b, 1 }, texture.color)
        client.rxp:UpdateTheme()
        assert.is_true(texture.desaturated)
        assert.same({ value.r, value.g, value.b, 1 }, texture.color)
        cog.scripts.OnEnter(cog)
        assert.same({ 1, 1, 1, 1 }, texture.color)
        cog.scripts.OnLeave(cog)
        assert.same({ value.r, value.g, value.b, 1 }, texture.color)
    end)

    it("gives RestedXP's own logo and cog back with its art switch off, at once", function()
        local client = NewClient()
        local frame = client.rxp.RXPFrame
        client:Set("hideArt", false)
        assert.is_true(frame.GuideName.icon:IsShown())
        assert.is_true(frame.GuideName.classIcon:IsShown())
        assert.is_false(client.ns.RestedXP.classIcon:IsShown())
        local texture = frame.Footer.cog:GetNormalTexture()
        assert.is_false(texture.desaturated)
        assert.same({ 1, 1, 1, 1 }, texture.color)
        frame.Footer.cog.scripts.OnLeave(frame.Footer.cog)
        assert.same({ 1, 1, 1, 1 }, texture.color)
    end)

    it("frames the class icon as a part inside the window: no backdrop in the see-through styles", function()
        local client = NewClient({ db = { style = "transparent" } })
        assert.equals("NoBackdrop", client.ns.RestedXP.classIcon.template)
    end)

    it("leaves RestedXP untouched with its switch off", function()
        local client = NewClient({ db = { restedxp = false } })
        assert.is_nil(client.rxp.themes.ElvUI)
        assert.is_nil(client.rxp.RXPFrame.BottomFrame.template)
        client.rxp.SetStep(1)
        assert.is_nil(client.rxp.RXPFrame.CurrentStepFrame.framePool[1].template)
        assert.is_true(client.rxp.RXPFrame.GuideName.bg:IsShown())
        assert.is_nil(client.rxp.RXPFrame.ScrollFrame.ScrollBar.handled)
        local f = client:RXPTargetFrame()
        client:Tick()
        assert.is_nil(f.template)
    end)

    it("does nothing without RestedXP", function()
        local client = NewClient({ rxp = false })
        assert.is_nil(client.rxp)
        client.E:UpdateMedia()
    end)
end)

describe("names in guide text", function()
    local ENEMY, FRIENDLY, LOOT = "|cFFFF5722", "|cFF00FF25", "|cFF00BCD4"

    ---A step as RestedXP parses it: its .mob, .target and .collect lines, and a text line.
    ---@param text string
    ---@param mobs string[]?
    local function step(text, mobs)
        local s = { elements = {} }
        s.elements[1] = { mobs = mobs or { "Grimson the Pale" }, step = s }
        s.elements[2] = { targets = { "Dalar Dawnweaver" }, step = s }
        s.elements[3] = { itemName = "Head of Grimson", step = s }
        s.elements[4] = { text = text, step = s }
        return s, s.elements[4]
    end

    it("colours a step's mobs, NPCs and items in its text, in RestedXP's own colours", function()
        local client = NewClient()
        local _, line = step("Kill Grimson the Pale for the Head of Grimson. Back to Dalar Dawnweaver.")
        client.rxp.settings.ReplaceColors(line)
        local want = "Kill "
            .. ENEMY
            .. "Grimson the Pale|r for the "
            .. LOOT
            .. "Head of Grimson|r. Back to "
            .. FRIENDLY
            .. "Dalar Dawnweaver|r."
        assert.equals(want, line.text)
    end)

    it("takes a plural along, and the longer of two names first", function()
        local client = NewClient()
        local _, line = step("Kill 8 Dalaran Watchers.", { "Dalaran", "Dalaran Watcher" })
        client.rxp.settings.ReplaceColors(line)
        assert.equals("Kill 8 " .. ENEMY .. "Dalaran Watchers|r.", line.text)
    end)

    it("colours the objective lines RestedXP builds as it updates, once", function()
        local client = NewClient()
        local s = step("", { "Dalaran Watcher" })
        local objective = { text = "0/8 Dalaran Watcher slain", step = s }
        local function update() end
        client.rxp.Call("complete", update, objective, "WindowUpdate")
        assert.equals("0/8 " .. ENEMY .. "Dalaran Watcher|r slain", objective.text)
        client.rxp.Call("complete", update, objective, "WindowUpdate")
        assert.equals("0/8 " .. ENEMY .. "Dalaran Watcher|r slain", objective.text)
    end)

    it("leaves a name the guide coloured itself, ids and other calls alone", function()
        local client = NewClient()
        local _, line = step("Kill |cRXP_ENEMY_Grimson the Pale|r.", { "Grimson the Pale", "4321" })
        client.rxp.settings.ReplaceColors(line)
        assert.equals("Kill " .. ENEMY .. "Grimson the Pale|r.", line.text)
        assert.has_no.errors(function()
            client.rxp.Call("other", function() end, "not an element")
        end)
        assert.equals("plain", client.rxp.settings.ReplaceColors("plain"))
    end)

    it("stops with its switch off", function()
        local client = NewClient({ db = { nameColors = false } })
        local _, line = step("Kill Grimson the Pale.")
        client.rxp.settings.ReplaceColors(line)
        assert.equals("Kill Grimson the Pale.", line.text)
    end)
end)

describe("Loreward", function()
    it("skins a window the moment it exists, ElvUI's colours over Loreward's own", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardWhereNextBox")
        assert.is_nil(box.template)
        client:Tick()
        assert.equals("Transparent", box.template)
        local fade = rgba(client.E.media.backdropfadecolor)
        assert.same(fade, box.backdropColor)
        -- Loreward recolours the card for its theme: ElvUI's colours stay.
        box:SetBackdropColor(0.95, 0.88, 0.7, 0.9)
        box:SetBackdropBorderColor(0.6, 0.45, 0.2, 1)
        assert.same(fade, box.backdropColor)
        assert.same(rgba(client.E.media.bordercolor), box.borderColor)
        box:SetBackdrop({ bgFile = "parchment" })
        assert.equals(client.E.media.blankTex, box.backdrop.bgFile)
    end)

    it("skins its buttons, template check boxes, edit boxes and scroll bars", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        assert.equals("Button", box.button.handled)
        assert.equals("CheckBox", box.check.handled)
        assert.is_nil(box.ownCheck.handled)
        assert.equals("Default", box.edit.template)
        assert.equals("SliderFrame", box.bar.handled)
    end)

    it("skins widgets added later when the window is shown again, each once", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardRecapCard")
        client:Tick()
        local row = client.Frame("Button", nil, box, "UIPanelButtonNoTooltipTemplate")
        box:Show()
        assert.equals("Button", row.handled)
        row.handled = nil
        box:Show()
        assert.is_nil(row.handled)
    end)

    it("skins widgets a window gains while it stays open, a few times a second", function()
        -- Find builds its rows (an Open button each) as you search or scroll, without showing again.
        local client = NewClient()
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        local driver
        for _, child in ipairs({ box:GetChildren() }) do
            if child.scripts.OnUpdate then driver = child end
        end
        local list = client.Frame("Frame", nil, box)
        local row = client.Frame("Button", nil, list, "UIPanelButtonNoTooltipTemplate")
        driver.scripts.OnUpdate(driver, 0.1)
        assert.is_nil(row.handled)
        driver.scripts.OnUpdate(driver, 0.2)
        assert.equals("Button", row.handled)
    end)

    it("gives its progress strip's bar the look of ElvUI's data bars", function()
        local client = NewClient()
        local strip = client:LorewardStrip()
        client:Tick()
        local bar, m = strip.bar, client.E.media
        assert.equals(m.normTex, bar.texture)
        assert.is_true(client.E.statusbars[bar])
        assert.same(rgba(m.rgbvaluecolor), bar.color)
        assert.is_false(bar.track:IsShown())
        assert.equals("Transparent", bar.template)
        assert.same(rgba(m.bordercolor), strip.divider.color)
    end)

    it("keeps the bar in ElvUI's value colour when that changes, and in step with the style", function()
        local client = NewClient()
        local strip = client:LorewardStrip()
        client:Tick()
        client.E.media.rgbvaluecolor = { r = 1, g = 0.5, b = 0 }
        client.E:UpdateMedia()
        assert.same({ 1, 0.5, 0, 1 }, strip.bar.color)
        client:Set("style", "translucent")
        assert.equals("NoBackdrop", strip.bar.template)
    end)

    it("stops looking once every window it knows is there", function()
        local client = NewClient({ rxp = false, waymark = false })
        assert.equals(1, client:LiveTimers())
        for _, windowName in ipairs(client.ns.Loreward.WINDOWS) do
            client:LorewardWindow(windowName)
        end
        client:Tick()
        assert.equals(0, client:LiveTimers())
    end)

    it("is left alone with its switch off, or without Loreward", function()
        -- Without RestedXP and Waymark too, whose skins look for frames of their own.
        assert.equals(0, NewClient({ loreward = false, rxp = false, waymark = false }):LiveTimers())
        local client = NewClient({ db = { loreward = false }, rxp = false, waymark = false })
        assert.equals(0, client:LiveTimers())
    end)
end)

describe("Waymark", function()
    it("hides the As Told panel's glass and puts ElvUI's backdrop under its words", function()
        local client = NewClient({ eltruism = true })
        local panel = client:WaymarkPanel()
        client:Tick()
        for _, texture in ipairs(panel.glass) do
            assert.is_false(texture:IsShown())
        end
        assert.is_true(panel.body.mark:IsShown())
        local backdrop = client.ns.Waymark.backdrop
        assert.equals(panel, backdrop.parent)
        assert.equals("Transparent", backdrop.template)
        assert.same({ "TOPLEFT", panel, "TOPLEFT", 0, 0 }, backdrop.points[1])
        assert.same({ "BOTTOMRIGHT", panel, "BOTTOMRIGHT", -18, 0 }, backdrop.points[2])
        assert.equals(panel.level, backdrop.level)
        assert.is_true(panel.body.level > backdrop.level)
        assert.is_table(backdrop.shadow)
    end)

    it("is left alone with its switch off, or without Waymark", function()
        for _, opts in ipairs({ { db = { waymark = false } }, { waymark = false } }) do
            local client = NewClient(opts)
            local panel = client:WaymarkPanel()
            client:Tick()
            assert.is_true(panel.glass[1]:IsShown())
        end
    end)
end)

describe("the translucent style", function()
    local TRANSLUCENT = { style = "translucent", alpha = 0.4 }

    it("gives windows a see-through backdrop and nested parts none", function()
        local client = NewClient({ db = TRANSLUCENT, rxpTheme = "ElvUI" })
        local rxp = client.rxp
        rxp.SetStep(1)
        rxp:LoadGuide(1)
        local step = rxp.RXPFrame.CurrentStepFrame.framePool[1]
        assert.equals("Transparent", step.template)
        assert.equals(0.4, step.customBackdropAlpha)
        assert.equals("NoBackdrop", step.number.template)
        assert.equals("NoBackdrop", rxp.RXPFrame.ScrollChild.framePool[1].template)
        assert.equals(0.4, rxp.themes.ElvUI.background[4])
        local box = client:LorewardWindow("LorewardStepNotes")
        client:Tick()
        assert.equals(0.4, box.backdropColor[4])
        assert.equals("NoBackdrop", box.edit.template)
        -- Loreward colours its edit box: nothing comes back.
        box.edit:SetBackdropColor(1, 1, 1, 1)
        assert.equals("NoBackdrop", box.edit.template)
        local _, window = client:RXPTargetFrame()
        client:Tick()
        assert.equals("NoBackdrop", window.title.template)
    end)

    it("leaves the windows you open (Loreward's Find and the like) in ElvUI's own skin", function()
        local client = NewClient({ db = TRANSLUCENT })
        local find = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        assert.equals("Transparent", find.template)
        assert.is_nil(find.customBackdropAlpha)
        assert.same(rgba(client.E.media.backdropfadecolor), find.backdropColor)
        assert.equals("Default", find.edit.template)
    end)

    it("switches back and forth without a reload, and follows its alpha", function()
        local client = NewClient()
        client.rxp:LoadGuide(1)
        local row = client.rxp.RXPFrame.ScrollChild.framePool[1]
        local bottom = client.rxp.RXPFrame.BottomFrame
        client:Set("style", "translucent")
        assert.equals("NoBackdrop", row.template)
        assert.equals(0.5, bottom.customBackdropAlpha)
        client:Set("alpha", 0.3)
        assert.equals(0.3, bottom.customBackdropAlpha)
        client:Set("style", "elvui")
        assert.equals("Default", row.template)
        assert.is_nil(bottom.customBackdropAlpha)
        assert.same({}, client.popups)
    end)

    it("has a style choice, and an alpha slider greyed out in ElvUI's style", function()
        local client = NewClient()
        local style, alpha = client:Option("style"), client:Option("alpha")
        assert.equals("select", style.type)
        assert.is_table(style.values.elvui and style.values.translucent and style.values)
        assert.equals("range", alpha.type)
        assert.is_true(alpha.disabled())
        client:Set("style", "translucent")
        assert.is_false(alpha.disabled())
        -- Each part's alpha, beside its style, only with a see-through style of its own.
        local info = { "ElvUI_RXPSkin", "rxp", "list", "pastAlpha" }
        local pastAlpha = client:Option("pastAlpha")
        assert.equals("range", pastAlpha.type)
        assert.is_true(pastAlpha.disabled(info))
        client:Set("pastStyle", "transparent")
        assert.is_false(pastAlpha.disabled(info))
        client:Set("pastStyle", "elvui")
        assert.is_true(pastAlpha.disabled(info))
    end)

    it("can be set through the API, a wrong value ignored", function()
        local client = NewClient()
        _G.ElvUI_RXPSkin:Configure({ style = "translucent", alpha = 0.25 })
        assert.equals("translucent", client:Db().style)
        assert.equals(0.25, client:Db().alpha)
        _G.ElvUI_RXPSkin:Configure({ style = "glass", alpha = 2 })
        assert.equals("translucent", client:Db().style)
        assert.equals(0.25, client:Db().alpha)
    end)
end)

describe("the step style", function()
    it("gives the active steps a style of their own, or the plugin's", function()
        local client = NewClient({ v2 = true, db = { style = "transparent", stepStyle = "elvui" } })
        local rxp = client.rxp
        rxp.SetStep(1)
        local v1 = rxp.RXPFrame.CurrentStepFrame.framePool[1]
        local v2 = client:V2ActiveStep()
        -- The steps framed while the rest stays transparent.
        assert.equals("Transparent", v1.template)
        assert.equals("Transparent", v2.card.template)
        assert.equals("NoBackdrop", rxp.RXPFrame.BottomFrame.template)
        client:Set("stepStyle", "translucent")
        assert.equals(0.8, v2.card.customBackdropAlpha)
        -- The title tab sits across the card's top edge: it keeps a backdrop over that line.
        assert.equals("Transparent", v2.title.template)
        assert.equals(0.8, v2.title.customBackdropAlpha)
        -- "Same as Style": the plugin's style again.
        client:Set("stepStyle", "same")
        assert.equals("NoBackdrop", v1.template)
        assert.equals("NoBackdrop", v2.card.template)
        assert.same({}, client.popups)
    end)

    it("is the plugin's style by default, and Configure takes it", function()
        local client = NewClient()
        for _, part in ipairs({ "step", "past", "current", "future" }) do
            local key, alpha = part .. "Style", part .. "Alpha"
            assert.equals("same", client:Db()[key])
            _G.ElvUI_RXPSkin:Configure({ [key] = "transparent", [alpha] = 0.25 })
            assert.equals("transparent", client:Db()[key])
            assert.equals(0.25, client:Db()[alpha])
            _G.ElvUI_RXPSkin:Configure({ [key] = "bogus", [alpha] = 2 })
            assert.equals("transparent", client:Db()[key])
            assert.equals(0.25, client:Db()[alpha])
        end
    end)

    -- Finished steps see-through, the current one framed, the ones ahead translucent.
    local LIST = { pastStyle = "transparent", currentStyle = "elvui", futureStyle = "translucent" }

    it("gives the step list's finished, current and upcoming steps a style each, as the guide moves", function()
        local client = NewClient({ db = LIST })
        local rxp = client.rxp
        rxp:LoadGuide(4)
        local steps = rxp.currentGuide.steps
        steps[1].completed = true
        steps[2].active = true
        rxp.progress = 2
        rxp.SetStep(1)
        local rows = rxp.RXPFrame.ScrollChild.framePool
        assert.equals("NoBackdrop", rows[1].template)
        assert.equals("Default", rows[2].template)
        assert.is_nil(rows[2].customBackdropAlpha)
        -- A list row with a translucent style of its own gets the see-through backdrop, at its
        -- part's alpha.
        assert.equals("Default", rows[3].template)
        assert.equals(0.8, rows[3].customBackdropAlpha)
        -- On to step 3: step 2 is finished now.
        steps[2].active, steps[2].completed, steps[3].active = false, true, true
        rxp.progress = 3
        rxp.SetStep(1)
        assert.equals("NoBackdrop", rows[2].template)
        assert.is_nil(rows[3].customBackdropAlpha)
        -- Back to "same": the style's, with the list rows as parts inside the window again.
        client:Set("futureStyle", "same")
        assert.equals("Default", rows[4].template)
        client:Set("style", "translucent")
        assert.equals("NoBackdrop", rows[4].template)
    end)

    it("styles the v2 list's finished, current and upcoming steps each too", function()
        local client = NewClient({ v2 = true, db = LIST })
        local items = client.rxp.v2:GetGuideWindow().guideSteps.items
        client.rxp.v2:GetGuideWindow().guideSteps:SetRows({
            { index = 1, complete = true },
            { index = 2, current = true },
            { index = 3 },
        })
        assert.equals("NoBackdrop", items[1].frame.template)
        assert.equals("Default", items[2].frame.template)
        assert.equals(0.8, items[3].frame.customBackdropAlpha)
        assert.equals(0.8, items[3].numberFrame.customBackdropAlpha)
    end)

    it("gives each part its own alpha: the backdrop's when translucent, the text's when transparent", function()
        local client = NewClient({
            v2 = true,
            db = {
                style = "transparent",
                pastStyle = "translucent",
                pastAlpha = 0.3,
                currentStyle = "elvui",
                futureStyle = "transparent",
                futureAlpha = 0.6,
                stepStyle = "transparent",
                stepAlpha = 0.7,
            },
        })
        local rxp = client.rxp
        rxp:LoadGuide(3)
        local steps = rxp.currentGuide.steps
        steps[1].completed, steps[2].active, rxp.progress = true, true, 2
        rxp.SetStep(1)
        local rows = rxp.RXPFrame.ScrollChild.framePool
        -- Finished: the backdrop at 0.3, the text as RestedXP has it (half).
        assert.same({ 0.3, 0.5 }, { rows[1].customBackdropAlpha, rows[1]:GetAlpha() })
        -- Current, in ElvUI's style: the template's alpha, the text full.
        assert.same({ nil, 1 }, { rows[2].customBackdropAlpha, rows[2]:GetAlpha() })
        -- Upcoming, transparent: no backdrop, the text at 0.6.
        assert.same({ "NoBackdrop", 0.6 }, { rows[3].template, rows[3]:GetAlpha() })
        client:Set("futureAlpha", 0.4)
        assert.equals(0.4, rows[3]:GetAlpha())
        -- The same in the v2 list.
        local list = rxp.v2:GetGuideWindow().guideSteps
        list:SetRows({ { index = 1, complete = true }, { index = 2, current = true }, { index = 3 } })
        assert.same({ 0.3, 0.5 }, { list.items[1].frame.customBackdropAlpha, list.items[1].frame:GetAlpha() })
        assert.equals(0.4, list.items[3].frame:GetAlpha())
        -- The active steps, transparent: their text at 0.7; translucent: their backdrop.
        local v1 = rxp.RXPFrame.CurrentStepFrame.framePool[1]
        local v2 = client:V2ActiveStep()
        assert.same({ 0.7, 0.7 }, { v1:GetAlpha(), v2.frame:GetAlpha() })
        client:Set("stepStyle", "translucent")
        assert.same({ 1, 1 }, { v1:GetAlpha(), v2.frame:GetAlpha() })
        assert.equals(0.7, v2.card.customBackdropAlpha)
    end)
end)

describe("the transparent style", function()
    it("takes every backdrop, border and shadow off the HUD, not off the windows you open", function()
        local client = NewClient({ eltruism = true, db = { style = "transparent" }, rxpTheme = "ElvUI" })
        local rxp = client.rxp
        rxp.SetStep(1)
        rxp:LoadGuide(1)
        local frame = rxp.RXPFrame
        for _, f in ipairs({ frame.BottomFrame, frame.GuideName, frame.Footer, frame.CurrentStepFrame.framePool[1] }) do
            assert.equals("NoBackdrop", f.template)
        end
        assert.equals("NoBackdrop", frame.ScrollChild.framePool[1].template)
        assert.equals(0, rxp.themes.ElvUI.background[4])
        local box = client:LorewardWindow("LorewardStepNotes")
        local panel = client:WaymarkPanel()
        local find = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        assert.equals("NoBackdrop", box.template)
        assert.equals("NoBackdrop", client.ns.Waymark.backdrop.template)
        assert.is_nil(shadowOf(box))
        assert.is_nil(shadowOf(client.ns.RestedXP.shadowFrame))
        assert.is_false(panel.glass[1]:IsShown())
        assert.equals("Transparent", find.template)
        assert.same({ length = 4, colored = true }, shadowOf(find))
    end)

    it("gives everything back when the style goes back to ElvUI's", function()
        local client = NewClient({ eltruism = true, db = { style = "transparent" } })
        local box = client:LorewardWindow("LorewardStepNotes")
        client:Tick()
        client:Set("style", "elvui")
        assert.equals("Transparent", box.template)
        assert.equals("Transparent", client.rxp.RXPFrame.BottomFrame.template)
        assert.same({ length = 4, colored = true }, shadowOf(box))
    end)

    it("is a choice in the options, with the alpha greyed out; the windows keep their shadow switch", function()
        local client = NewClient({ eltruism = true })
        assert.is_string(client:Option("style").values.transparent)
        client:Set("style", "transparent")
        assert.is_false(client:Option("shadow").disabled())
        assert.is_true(client:Option("alpha").disabled())
    end)
end)

describe("the fonts", function()
    local SM = "Fonts\\SharedMedia\\"

    ---What ElvUI's FontTemplate was last given for a font string.
    local function template(client, fs)
        return client.E.texts[fs]
    end

    it("put the chosen font on the text in a skinned window, at the size the addon gave it", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        for _, fs in ipairs({ box.title, box.row.text }) do
            assert.same({ fontName = "PT Sans Narrow", fontSize = 12, fontStyle = "OUTLINE" }, template(client, fs))
            assert.equals(SM .. "PT Sans Narrow.ttf", (fs:GetFont()))
        end
    end)

    it("come back when the addon sets a font or a font object again", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        box.title:SetFont("Fonts\\MORPHEUS.ttf", 16, "")
        assert.equals(SM .. "PT Sans Narrow.ttf", (box.title:GetFont()))
        assert.equals(16, template(client, box.title).fontSize)
        box.title:SetFontObject(GameFontNormal)
        assert.equals(SM .. "PT Sans Narrow.ttf", (box.title:GetFont()))
        assert.equals(12, template(client, box.title).fontSize)
    end)

    it("leave text outside the skinned windows alone", function()
        local client = NewClient()
        client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        local other = client.Frame("Frame", "ChatFrame1", UIParent):CreateFontString()
        other:SetFont("Fonts\\FRIZQT__.TTF", 14, "")
        assert.equals("Fonts\\FRIZQT__.TTF", (other:GetFont()))
        assert.is_nil(template(client, other))
    end)

    it("reach text a window gains later, when it shows again or changes size", function()
        local client = NewClient()
        local box = client:LorewardWindow("LorewardFindWindow")
        local panel = client:WaymarkPanel()
        client:Tick()
        local shown = box:CreateFontString(nil, nil, "GameFontNormal")
        box:Show()
        assert.is_table(template(client, shown))
        local line = panel.body:CreateFontString(nil, nil, "GameFontNormal")
        panel.scripts.OnSizeChanged(panel, 300, 80)
        assert.is_table(template(client, line))
        assert.is_table(template(client, panel.body.line))
    end)

    it("give RestedXP's theme the chosen font, and reach its steps' text", function()
        local client = NewClient({ rxpTheme = "ElvUI" })
        assert.equals(SM .. "PT Sans Narrow.ttf", client.rxp.themes.ElvUI.font)
        client.rxp.SetStep(1)
        local text = client.rxp.RXPFrame.CurrentStepFrame.framePool[1].text
        assert.equals("PT Sans Narrow", template(client, text).fontName)
        local targets = client:RXPTargetFrame()
        targets.label = targets:CreateFontString(nil, nil, "GameFontNormal")
        client:Tick()
        assert.is_table(template(client, targets.label))
    end)

    it("follow ElvUI's own font and style by default, also when they change in ElvUI", function()
        local client = NewClient({ rxpTheme = "ElvUI", elvuiFont = "Expressway", elvuiFontStyle = "SHADOWOUTLINE" })
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        assert.same(
            { fontName = "Expressway", fontSize = 12, fontStyle = "SHADOWOUTLINE" },
            template(client, box.title)
        )
        assert.equals(SM .. "Expressway.ttf", client.rxp.themes.ElvUI.font)
        client.E.db.general.font, client.E.db.general.fontStyle = "Roboto", "NONE"
        client.E:UpdateMedia()
        assert.same({ fontName = "Roboto", fontSize = 12, fontStyle = "NONE" }, template(client, box.title))
        assert.equals(SM .. "Roboto.ttf", client.rxp.themes.ElvUI.font)
        -- The plugin's own choice once it no longer follows ElvUI, at once.
        client:Set("fontFromElvUI", false)
        assert.same({ fontName = "PT Sans Narrow", fontSize = 12, fontStyle = "OUTLINE" }, template(client, box.title))
        assert.same({}, client.popups)
    end)

    it("follow a change of font, outline or shadow at once", function()
        local client = NewClient({ rxpTheme = "ElvUI", db = { fontFromElvUI = false } })
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        client:Set("font", "Expressway")
        assert.equals("Expressway", template(client, box.title).fontName)
        assert.equals(SM .. "Expressway.ttf", client.rxp.themes.ElvUI.font)
        client:Set("fontShadow", true)
        assert.equals("SHADOWOUTLINE", template(client, box.title).fontStyle)
        client:Set("fontStyle", "NONE")
        assert.equals("SHADOW", template(client, box.title).fontStyle)
        client:Set("fontShadow", false)
        assert.equals("NONE", template(client, box.title).fontStyle)
        assert.same({}, client.popups)
    end)

    it("stop with their switch off, which asks for a reload; on again, they reach every window", function()
        local client = NewClient({ db = { fonts = false }, rxpTheme = "ElvUI" })
        local box = client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        assert.is_nil(template(client, box.title))
        assert.equals(client.E.media.normFont, client.rxp.themes.ElvUI.font)
        client:Set("fonts", true)
        assert.is_table(template(client, box.title))
        client:Set("fonts", false)
        assert.same({ "CONFIG_RL" }, client.popups)
        box.title:SetFont("Fonts\\MORPHEUS.ttf", 16, "")
        assert.equals("Fonts\\MORPHEUS.ttf", (box.title:GetFont()))
    end)

    it(
        "have a font, an outline without ElvUI's shadow styles, and a shadow switch, greyed out with fonts off",
        function()
            local client = NewClient()
            local args = client:LoadOptions().args.general.args.fonts.args
            assert.equals("toggle", args.fonts.type)
            assert.equals("LSM30_Font", args.font.dialogControl)
            assert.is_nil(args.fontStyle.values.SHADOW)
            assert.is_nil(args.fontStyle.values.SHADOWOUTLINE)
            assert.equals("Outline", args.fontStyle.values.OUTLINE)
            assert.equals("toggle", args.fontShadow.type)
            assert.equals("toggle", args.fontFromElvUI.type)
            -- Greyed out while they follow ElvUI's font, the default.
            for _, key in ipairs({ "font", "fontStyle", "fontShadow" }) do
                assert.is_true(args[key].disabled())
            end
            client:Set("fontFromElvUI", false)
            for _, key in ipairs({ "font", "fontStyle", "fontShadow" }) do
                assert.is_false(args[key].disabled())
            end
            client:Set("fonts", false)
            assert.is_true(args.font.disabled())
            assert.is_true(args.fontFromElvUI.disabled())
        end
    )

    it("can be set through the API, a wrong value ignored", function()
        local client = NewClient()
        local api = _G.ElvUI_RXPSkin
        api:Configure({
            fonts = false,
            fontFromElvUI = false,
            font = "Expressway",
            fontStyle = "NONE",
            fontShadow = true,
        })
        local db = client:Db()
        local got = { db.fonts, db.fontFromElvUI, db.font, db.fontStyle, db.fontShadow }
        assert.same({ false, false, "Expressway", "NONE", true }, got)
        api:Configure({ font = 3, fontStyle = "SHADOW", fontShadow = "yes", fontFromElvUI = 1 })
        assert.same({ false, "Expressway", "NONE", true }, { db.fontFromElvUI, db.font, db.fontStyle, db.fontShadow })
    end)
end)

describe("Eltruism", function()
    it("puts its shadow round the guide window and every skinned window when its shadows are on", function()
        local client = NewClient({ eltruism = true })
        local loreward = client:LorewardWindow("LorewardPlanWindow")
        local navigator = client:NavigatorWindow("RXPNavigatorNews")
        client:Tick()
        for _, frame in ipairs({ client.ns.RestedXP.shadowFrame, loreward, navigator }) do
            assert.same({ length = 4, colored = true }, shadowOf(frame))
        end
    end)

    it("takes the shadows off and puts them back with the switch, without a reload", function()
        local client = NewClient({ eltruism = true })
        local box = client:LorewardWindow("LorewardPlanWindow")
        client:Tick()
        local holder = client.ns.RestedXP.shadowFrame
        client:Set("shadow", false)
        assert.is_nil(shadowOf(holder))
        assert.is_nil(shadowOf(box))
        client:Set("shadow", true)
        assert.same({ length = 4, colored = true }, shadowOf(holder))
        assert.same({ length = 4, colored = true }, shadowOf(box))
        assert.same({}, client.popups)
    end)

    it("makes the shadows when the switch goes on after a login with it off", function()
        local client = NewClient({ eltruism = true, db = { shadow = false } })
        local box = client:LorewardWindow("LorewardPlanWindow")
        client:Tick()
        assert.is_nil(shadowOf(box))
        client:Set("shadow", true)
        assert.same({ length = 4, colored = true }, shadowOf(box))
        assert.same({ length = 4, colored = true }, shadowOf(client.ns.RestedXP.shadowFrame))
    end)

    it("puts the guide window's shadow round what shows, not round RestedXP's wider frame", function()
        local client = NewClient({ eltruism = true })
        local frame = client.rxp.RXPFrame
        local holder = client.ns.RestedXP.shadowFrame
        assert.is_nil(frame.shadow)
        assert.equals(frame, holder.parent)
        assert.same({ "TOPLEFT", frame.BottomFrame, "TOPLEFT" }, holder.points[1])
        assert.same({ "BOTTOMRIGHT", frame.Footer, "BOTTOMRIGHT" }, holder.points[2])
        assert.is_true(holder.level < frame.BottomFrame.level)
    end)

    it("leaves the shadows out with Eltruism's shadows off, or without Eltruism", function()
        for _, opts in ipairs({ { eltruism = false }, {} }) do
            local client = NewClient(opts)
            local box = client:LorewardWindow("LorewardPlanWindow")
            client:Tick()
            assert.is_nil(shadowOf(client.ns.RestedXP.shadowFrame))
            assert.is_nil(shadowOf(box))
        end
    end)
end)

describe("WindTools", function()
    it("puts its shadow round the skinned windows while its skins are on", function()
        local client = NewClient({ windtools = true })
        local box = client:LorewardWindow("LorewardPlanWindow")
        client:Tick()
        assert.same({ wind = true }, shadowOf(client.ns.RestedXP.shadowFrame))
        assert.same({ wind = true }, shadowOf(box))
    end)

    it("leaves them out with its skins off", function()
        local client = NewClient({ windtools = false })
        assert.is_nil(shadowOf(client.ns.RestedXP.shadowFrame))
    end)

    it("gives way to Eltruism's shadow, so a window has one", function()
        local client = NewClient({ windtools = true, eltruism = true })
        assert.same({ length = 4, colored = true }, shadowOf(client.ns.RestedXP.shadowFrame))
    end)

    it("leaves them out with its shadow option off, its skins on", function()
        local client = NewClient({ windtools = true, windtoolsShadow = false })
        assert.is_nil(shadowOf(client.ns.RestedXP.shadowFrame))
    end)
end)

describe("the shadow variant", function()
    it("is the one whose addon is loaded with its shadow option on, Eltruism first", function()
        -- Eltruism's at its length and in its colour; WindTools' made by its own CreateShadow.
        local eltruism, windtools = { length = 4, colored = true }, { wind = true }
        local cases = {
            { {}, nil },
            { { eltruism = true }, eltruism },
            { { eltruism = false }, nil },
            { { windtools = true }, windtools },
            { { windtools = true, windtoolsShadow = false }, nil },
            { { eltruism = false, windtools = true }, windtools },
            { { eltruism = true, windtools = true }, eltruism },
        }
        for _, case in ipairs(cases) do
            local client = NewClient(case[1])
            assert.same(case[2], shadowOf(client.ns.RestedXP.shadowFrame))
        end
    end)

    it("is none with the plugin's own shadow switch off", function()
        local client = NewClient({ eltruism = true, db = { shadow = false } })
        assert.is_nil(shadowOf(client.ns.RestedXP.shadowFrame))
        local box = client:LorewardWindow("LorewardPlanWindow")
        client:Tick()
        assert.is_nil(shadowOf(box))
    end)

    it("has its switch greyed out while neither Eltruism nor WindTools is loaded", function()
        assert.is_true(NewClient():Option("shadow").disabled())
        -- Loaded with its own option off still counts: the switch is there for when it is on.
        assert.is_false(NewClient({ eltruism = false }):Option("shadow").disabled())
        assert.is_false(NewClient({ windtools = false }):Option("shadow").disabled())
    end)
end)

describe("RestedXP Navigator", function()
    it("builds its panels from ElvUI's colours", function()
        local client = NewClient()
        local colors = client.navigator.UI.colors
        local m = client.E.media
        assert.same(rgba(m.backdropfadecolor), colors.background)
        assert.same(rgba(m.backdropcolor), colors.card)
        assert.same(rgba(m.bordercolor), colors.border)
        assert.same(rgba(m.rgbvaluecolor), colors.accent)
    end)

    it("skins the close buttons and drop-downs of its windows", function()
        local client = NewClient({ loreward = false })
        local f = client:NavigatorWindow("RXPNavigatorControlCenter")
        client:Tick()
        assert.equals("CloseButton", f.close.handled)
        assert.equals("DropDownBox", f.dropdown.handled)
        assert.is_nil(f.dropdown.Button.handled)
    end)

    it("puts its waypoint header on ElvUI's backdrop instead of its panel art, as part of the HUD", function()
        local client = NewClient({ eltruism = true })
        local header = client:NavigatorHeader()
        client:Tick()
        for _, slice in ipairs(header.slices) do
            assert.is_false(slice:IsShown())
        end
        assert.is_true(header.icon:IsShown())
        assert.equals("Transparent", header.template)
        assert.is_table(header.shadow)
        client:Set("style", "transparent")
        assert.equals("NoBackdrop", header.template)
    end)
end)

describe("RestedXP Professions", function()
    it("puts its window on ElvUI's backdrop as part of the HUD, also after a RestedXP theme change", function()
        local client = NewClient({ professions = true, eltruism = true })
        local f = client:ProfessionsWindow()
        client:Tick()
        local fade = client.E.media.backdropfadecolor
        for _ = 1, 2 do
            assert.equals("Transparent", f.template)
            assert.same({ fade.r, fade.g, fade.b, fade.a }, f.backdropColor)
            assert.equals("Transparent", f.titleBar.template)
            assert.is_false(f.titleBar.bg:IsShown())
            f.ApplySkin()
        end
        assert.equals("CloseButton", f.closeButton.handled)
        assert.is_table(f.shadow)
        client:Set("style", "transparent")
        assert.equals("NoBackdrop", f.template)
    end)

    it("gives its setup dialog ElvUI's skin, in every style", function()
        local client = NewClient({ professions = true, db = { style = "transparent" } })
        local f = client:ProfessionsSetup()
        client:Tick()
        assert.equals("Transparent", f.template)
        assert.equals("CheckBox", f.check.handled)
        assert.equals("Button", f.okButton.handled)
    end)

    it("leaves it alone with its switch off, a switch under Addons", function()
        local client = NewClient({ professions = true, db = { professions = false } })
        local f = client:ProfessionsWindow()
        client:Tick()
        assert.is_nil(f.template)
        assert.is_nil(f.titleBar.template)
        assert.is_true(f.titleBar.bg:IsShown())
        assert.equals("toggle", client:LoadOptions().args.general.args.addons.args.professions.type)
    end)
end)
