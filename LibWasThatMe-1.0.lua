-- LibWasThatMe-1.0: tells whether a hit was yours. UNIT_COMBAT names every hit on a unit, but not whose it is.
--
-- What the game does tell is when you swing and when you cast. A spell's hit comes at once with the cast; a swing's
-- comes later, and how much later differs from one session to the next, so that is learned from the hits.
-- All else comes at a time of its own. For that there is the combat log: its lines cannot be read, but with the filter
-- "My actions" a line that comes is the word that something was yours.

local MAJOR, MINOR = "LibWasThatMe-1.0", 3
---@type LibWasThatMe
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

local PHYSICAL = 1
-- The schools of classes that have only these; the mask of all.
---@type table<string, number>
local SCHOOLS = { WARRIOR = PHYSICAL, PALADIN = PHYSICAL + 2 }
-- What only a cast brings. All else can come from a weapon too.
local CAST_ONLY = { HEAL = true, ENERGIZE = true }
-- What has a line in the combat log.
local LOGGED = { WOUND = true, HEAL = true }
local LOG_EVENT = "COMBAT_LOG_MESSAGE"
-- In seconds: how long after a cast its hit comes, or after a swing what the weapon adds; and how long before it.
local AT_ONCE, CAST_LEAD = 0.15, 0.03
local LINE_ROOM = 0.03 -- how far apart a hit and its line may be
local ROOM = 0.2 -- how far from when it is expected a swing's hit may be
local SOONEST, LATEST = 0.1, 1.8 -- what a hit is learned from
local STEP, GROUP_STEP = 0.1, 0.03 -- how much one hit teaches; in a group it can be somebody else's
local WAITING = 8 -- how many hits an addon can have waiting for a cast

-- What outlives this copy of the library when a newer one takes over.
lib.askers = lib.askers or {}
lib.castAt, lib.learnedAt, lib.lineAt = lib.castAt or 0, lib.learnedAt or 0, lib.lineAt or 0
-- Each hand's last swing, and how long after it the hit lands.
lib.hands = lib.hands or {}
lib.Asker = lib.Asker or {}
local Asker, hands = lib.Asker, lib.hands
local Hand = Enum.PlayerSwingType
hands[Hand.MainHand] = hands[Hand.MainHand] or { at = 0, lag = 0.47 }
hands[Hand.OffHand] = hands[Hand.OffHand] or { at = 0, lag = 1.1 }
hands[Hand.Ranged] = hands[Hand.Ranged] or { at = 0, lag = 0.5 }
Asker.__index = Asker

---Whether the client lets an addon look at a value.
---@param value LibWasThatMeValue
---@return boolean
local function Readable(value)
    return not issecretvalue(value)
end

---Whether the game says no; what it hides can still be.
---@param answer LibWasThatMeValue
---@return boolean
local function IsNo(answer)
    return Readable(answer) and not answer
end

---Whether a part of the combat log's filter lets through what others do.
---@param part LibWasThatMeFilter
---@return boolean
local function LetsOthersThrough(part)
    if part.destFlags then
        local some = false
        for _, on in pairs(part.destFlags) do
            some = some or on
        end
        -- With all of them off the game lets nothing through.
        if not some then return false end
    end
    if not part.sourceFlags then return true end
    for flag, on in pairs(part.sourceFlags) do
        if on and flag ~= COMBATLOG_FILTER_MINE and flag ~= COMBATLOG_FILTER_MY_PET then return true end
    end
    return false
end

---Whether a line of the combat log is always of something that you or your pet did: the filter is the player's.
---@return boolean
local function LinesAreYours()
    local settings = Blizzard_CombatLog_CurrentSettings --[[@as LibWasThatMeLog?]]
    if not settings or not settings.filters or not next(settings.filters) then return false end
    for _, part in pairs(settings.filters) do
        if LetsOthersThrough(part) then return false end
    end
    return true
end

---Has the game send those lines when they help. It stops that by itself as the window of the combat log closes.
local function AskForLines()
    if IsInGroup() and not C_CombatLog.AreFilteredEventsEnabled() and LinesAreYours() then
        C_CombatLog.SetFilteredEventsEnabled(true)
        lib.askedForLines = true
    end
end

---Leaves that as it was.
local function LeaveLines()
    if lib.askedForLines and not COMBATLOG:IsShown() then C_CombatLog.SetFilteredEventsEnabled(false) end
    lib.askedForLines = false
end

---The hand whose last swing a hit that lands now fits best, and how far it is off.
---@param now number
---@return LibWasThatMeHand
---@return number off
local function Nearest(now)
    local nearest, off = hands[Hand.MainHand], math.huge
    for _, hand in pairs(hands) do
        local far = math.abs(now - hand.at - hand.lag)
        if far < off then
            nearest, off = hand, far
        end
    end
    return nearest, off
end

---Whether you just swung, with any hand.
---@param now number
---@return boolean
local function JustSwung(now)
    for _, hand in pairs(hands) do
        if now - hand.at <= AT_ONCE then return true end
    end
    return false
end

---Learns from a physical hit on the target how long a swing's takes. Each moves it a step at most, so it ends up where
---as many land before as after: a few that are not yours, or one that is late, hardly matter.
---@param now number
local function Learn(now)
    -- Every addon that asks shows the library the same hit.
    if lib.learnedAt == now or now - lib.castAt <= AT_ONCE then return end
    local hand = Nearest(now)
    local since = now - hand.at
    if since < SOONEST or since > LATEST then return end
    lib.learnedAt = now
    local step = IsInGroup() and GROUP_STEP or STEP
    hand.lag = hand.lag + math.max(-step, math.min(step, since - hand.lag))
end

---Whether what happened cannot be yours.
---@param unit string
---@param action string
---@param school number? nil: hidden
---@return boolean
local function CannotBe(unit, action, school)
    if CAST_ONLY[action] then return false end
    -- Who just died of the hit can't be attacked any more either.
    if IsNo(UnitCanAttack("player", unit)) and IsNo(UnitIsDead(unit)) then return true end
    local schools = SCHOOLS[UnitClassBase("player")]
    if not IsInGroup() or not schools or not school or school == 0 then return false end
    return bit.band(school, schools) == 0
end

---Whether one of your swings explains it.
---@param now number
---@param unit string
---@param action string
---@param school number? nil: hidden
---@return boolean
local function FromSwing(now, unit, action, school)
    if CAST_ONLY[action] or IsNo(UnitIsUnit(unit, "target")) then return false end
    local _, off = Nearest(now)
    return off <= ROOM or school ~= nil and school ~= PHYSICAL and JustSwung(now)
end

---Keeps what you passed along, for when a cast or a line explains it yet. The rows are made once.
---@param asker LibWasThatMeAsker
---@param now number
---@param logged boolean? whether it has a line in the combat log
---@param ... any
local function Wait(asker, now, logged, ...)
    asker.last = asker.last % WAITING + 1
    local row = asker.waiting[asker.last]
    if not row then
        row = {}
        asker.waiting[asker.last] = row
    end
    row.at, row.logged, row.count = now, logged, select("#", ...)
    for index = 1, row.count do
        row[index] = (select(index, ...))
    end
end

---Tells an addon of the hits that came just before the cast you did now, or before their line, the first one first.
---@param asker LibWasThatMeAsker
---@param now number
---@param room number how long before it
---@param byLine boolean
local function Explain(asker, now, room, byLine)
    for offset = 1, WAITING do
        local row = asker.waiting[(asker.last + offset - 1) % WAITING + 1]
        if row and row.at and now - row.at <= room and (row.logged or not byLine) then
            row.at = nil
            securecallfunction(asker.told, unpack(row, 1, row.count))
        end
    end
end

---Tells whether something that UNIT_COMBAT names was yours, and calls the addon's function when it was. With "can't
---tell" that call may still come, a moment later. Call it for every hit, as the library learns from them.
---@param unit string
---@param action string UNIT_COMBAT's event: WOUND, HEAL and so on
---@param school number? UNIT_COMBAT's
---@param ... any for the addon's function
---@return boolean? mine nil: can't tell
function Asker:Hear(unit, action, school, ...)
    if not Readable(action) then return nil end
    if not Readable(school) then school = nil end
    if CannotBe(unit, action, school) then return false end
    local now = GetTime()
    local logged = LOGGED[action]
    local mine = not IsInGroup()
        or now - lib.castAt <= AT_ONCE
        or logged and now - lib.lineAt <= LINE_ROOM
        or FromSwing(now, unit, action, school)
    -- A hidden school teaches as well: most hits are your weapon's.
    if action == "WOUND" and unit == "target" and (school or PHYSICAL) == PHYSICAL then Learn(now) end
    if mine then
        self.told(...)
        return true
    end
    if lib.askers[self] then Wait(self, now, logged, ...) end
    return nil
end

---@param _ Frame
---@param event string
---@param _first string|number
---@param hand Enum.PlayerSwingType PLAYER_SWING's second value
---@param _g number
---@param _b number
---@param order Enum.CombatLogMessageOrder a line's
local function OnEvent(_, event, _first, hand, _g, _b, order)
    local now = GetTime()
    if event == "PLAYER_SWING" then
        hands[hand].at = now
        return
    elseif event == "PLAYER_REGEN_DISABLED" then
        AskForLines()
        return
    end
    local byLine = event == LOG_EVENT
    if byLine then
        -- The oldest come when the window fills itself with what was before.
        if order == Enum.CombatLogMessageOrder.Oldest or not LinesAreYours() then return end
        lib.lineAt = now
    else
        lib.castAt = now
    end
    for asker in pairs(lib.askers) do
        Explain(asker, now, byLine and LINE_ROOM or CAST_LEAD, byLine)
    end
end

lib.ears = lib.ears or CreateFrame("Frame")
lib.ears:SetScript("OnEvent", OnEvent)

local function Listen()
    lib.ears:RegisterEvent("PLAYER_SWING")
    lib.ears:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    lib.ears:RegisterEvent(LOG_EVENT)
    lib.ears:RegisterEvent("PLAYER_REGEN_DISABLED")
    AskForLines()
end
-- An older copy listened to less.
if next(lib.askers) then Listen() end

---Listens to your swings and casts, for as long as you ask about hits.
function Asker:Start()
    if not next(lib.askers) then Listen() end
    lib.askers[self] = true
end

---Stops that.
function Asker:Stop()
    lib.askers[self] = nil
    for _, row in pairs(self.waiting) do
        row.at = nil
    end
    if next(lib.askers) then return end
    lib.ears:UnregisterAllEvents()
    LeaveLines()
end

---An asker for one addon. It listens once you Start it.
---@param told fun(...: any) called for each hit that was yours, with what you passed to Hear
---@return LibWasThatMeAsker
function lib:New(told)
    ---@type LibWasThatMeAsker
    local asker = setmetatable({ told = told, waiting = {}, last = 0 }, Asker)
    return asker
end
