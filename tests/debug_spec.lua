-- The log for _DebugLog (Debug.lua), on a stand-in for that addon's DLAPI.

describe("the debug log", function()
    local lines
    before_each(function()
        lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, format, ...)
                lines[#lines + 1] = tab .. ": " .. format:format(...)
            end,
        }
    end)
    after_each(function()
        _G.DLAPI = nil
    end)

    local function count(text)
        local n = 0
        for _, line in ipairs(lines) do
            if line == text then n = n + 1 end
        end
        return n
    end

    it("says of each addon when it is skinned first, and when it is switched off", function()
        local client = NewClient({ name = "Tester", db = { loreward = false } })
        client.E:UpdateMedia()
        assert.are.equal(1, count("Tester: start~RXPGuides"))
        assert.are.equal(1, count("Tester: WARN~start~switched off: Loreward"))
    end)

    it("has each window as it is found, once", function()
        local client = NewClient()
        client:LorewardWindow("LorewardFindWindow")
        client:Tick()
        client:Tick()
        assert.are.equal(1, count("ElvUI_RXPSkin: found~LorewardFindWindow"))
    end)

    it("keeps a | from colouring the line, a ~ from ending a flag, and a % as it is", function()
        local log = NewClient().ns.Log
        lines = {}
        log("skin", "a | b ~8 100%")
        assert.are.same({ "ElvUI_RXPSkin: skin~a || b ≈8 100%" }, lines)
    end)
end)
