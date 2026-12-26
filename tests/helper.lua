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
    local client = { time = 1000, group = true, friends = {}, same = {}, events = {} }
    LibStub = nil
    dofile("Libs/LibStub/LibStub.lua")
    Enum = { PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 } }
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
    function client:cast()
        return self:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 1)
    end
    return client
end
