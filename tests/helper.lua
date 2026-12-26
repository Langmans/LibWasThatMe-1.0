-- Loaded once by busted before the spec files (see .busted), from the repository root: the test client.

---Runs the library's file, as an addon that embeds it does.
function LoadLibrary()
    assert(loadfile("LibWasThatMe-1.0.lua"))("LibWasThatMe-1.0", {})
end

-- Stands for a value that the client hides.
SECRET = {}

---A fresh client with the library loaded.
---@param opts { class: string? }?
---@return table
function NewClient(opts)
    local client = { time = 1000, group = true, friends = {}, dead = {}, same = {}, events = {} }
    LibStub = nil
    dofile("Libs/LibStub/LibStub.lua")
    Enum = {
        PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 },
        CombatLogMessageOrder = { Newest = 0, Oldest = 1 },
    }
    COMBATLOG_FILTER_MINE, COMBATLOG_FILTER_MY_PET, COMBATLOG_FILTER_HOSTILE_UNITS = 0x511, 0x1111, 0x548
    -- The game's own "My actions": the second part has no unit left in it.
    Blizzard_CombatLog_CurrentSettings = {
        filters = {
            { sourceFlags = { [COMBATLOG_FILTER_MINE] = true } },
            { destFlags = { [COMBATLOG_FILTER_MINE] = false, [COMBATLOG_FILTER_MY_PET] = false } },
        },
    }
    -- The chat window of the combat log, which has the lines come only while it is up.
    COMBATLOG = {
        IsShown = function()
            return client.logShown or false
        end,
    }
    client.linesOn = false
    C_CombatLog = {
        AreFilteredEventsEnabled = function()
            return client.linesOn
        end,
        SetFilteredEventsEnabled = function(on)
            client.linesOn = on
        end,
    }
    issecretvalue = function(value)
        return value == SECRET
    end
    GetTime = function()
        return client.time
    end
    IsInGroup = function()
        return client.group
    end
    UnitClassBase = function(unit)
        assert(unit == "player")
        return opts and opts.class or "ROGUE"
    end
    UnitCanAttack = function(unit, other)
        assert(unit == "player")
        if client.friends[other] == SECRET then return SECRET end
        return not client.friends[other]
    end
    UnitIsDead = function(unit)
        return client.dead[unit] or false
    end
    UnitIsUnit = function(unit, other)
        assert(other == "target")
        return unit == other or client.same[unit] or false
    end
    bit = {
        band = function(a, b)
            local both, value = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then both = both + value end
                a, b, value = math.floor(a / 2), math.floor(b / 2), value * 2
            end
            return both
        end,
    }
    securecallfunction = function(run, ...)
        return run(...)
    end
    CreateFrame = function()
        client.frames = (client.frames or 0) + 1
        local frame = {}
        function frame:RegisterEvent(event)
            client.events[event] = true
        end
        function frame:RegisterUnitEvent(event, unit)
            client.events[event] = unit
        end
        function frame:UnregisterAllEvents()
            client.events = {}
        end
        function frame:SetScript(script, handler)
            assert(script == "OnEvent")
            client.onEvent = handler
        end
        return frame
    end
    LoadLibrary()
    client.lib = LibStub("LibWasThatMe-1.0")
    function client:wait(seconds)
        self.time = self.time + seconds
        return self
    end
    function client:fire(event, ...)
        if self.events[event] then self.onEvent({}, event, ...) end
        return self
    end
    function client:swing(hand)
        return self:fire("PLAYER_SWING", 2.4, hand or 0)
    end
    ---A line of the combat log, which an addon cannot read; an older one when the window fills itself.
    function client:line(older)
        if not self.linesOn then return self end
        return self:fire("COMBAT_LOG_MESSAGE", SECRET, 1, 1, 1, older and 1 or 0)
    end
    function client:fight()
        return self:fire("PLAYER_REGEN_DISABLED")
    end
    function client:cast()
        return self:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 1)
    end
    return client
end
