-- Whose a hit is, as far as your own swings and casts tell.

describe("LibWasThatMe", function()
    local PHYSICAL, HOLY, FROST = 1, 2, 16
    local MAIN, OFF, RANGED = 0, 1, 2
    local client, hits, told

    local function setup(opts)
        client = NewClient(opts)
        told = {}
        hits = client.lib:New(function(...)
            told[#told + 1] = { n = select("#", ...), ... }
        end)
        hits:Start()
    end
    before_each(function()
        setup()
    end)

    local function wound(school, unit)
        return hits:Hear(unit or "target", "WOUND", school or PHYSICAL, "hit")
    end
    ---The answer for a hit so long after a swing; the next one starts from rest.
    local function afterSwing(seconds, school, hand)
        client:swing(hand):wait(seconds)
        local mine = wound(school)
        client:wait(20)
        return mine
    end

    it("tells you of your hits, with what you passed along", function()
        client:cast()
        assert.is_true(hits:Hear("target", "WOUND", HOLY, "a", nil, SECRET, nil))
        assert.are.same({ { n = 4, "a", nil, SECRET, nil } }, told)
    end)

    it("can't tell without a swing or a cast of yours", function()
        assert.is_nil(wound(PHYSICAL))
        assert.is_nil(wound(HOLY))
        assert.is_nil(wound(SECRET))
        assert.are.same({}, told)
    end)

    it("knows a swing's hit, which lands a while after it", function()
        assert.is_true(afterSwing(0.5))
        assert.is_true(afterSwing(0.5, SECRET))
        assert.is_nil(afterSwing(0.1))
        assert.is_nil(afterSwing(0.9))
    end)

    it("knows a miss as it knows a hit", function()
        client:swing():wait(0.5)
        assert.is_true(hits:Hear("target", "DODGE", 0))
        client:wait(1)
        assert.is_nil(hits:Hear("target", "DODGE", 0))
    end)

    it("knows what a weapon adds, at the swing or at its hit", function()
        assert.is_true(afterSwing(0, HOLY))
        assert.is_true(afterSwing(0.5, HOLY))
        assert.is_nil(afterSwing(0.9, HOLY))
    end)

    describe("learns how long a swing's hit takes", function()
        local function train(times, seconds, hand)
            for _ = 1, times do
                client:swing(hand):wait(seconds)
                wound()
                client:wait(2.4)
            end
        end

        it("fast when you are alone", function()
            client.group = false
            train(8, 0.95)
            client.group = true
            assert.is_true(afterSwing(0.95))
            assert.is_nil(afterSwing(0.4))
        end)

        it("slower in a group, where others hit as well", function()
            train(8, 0.95)
            assert.is_nil(afterSwing(0.95))
            train(20, 0.95)
            assert.is_true(afterSwing(0.95))
        end)

        it("for each hand apart", function()
            client.group = false
            train(8, 0.9, MAIN)
            train(12, 1.5, OFF)
            train(12, 0.2, RANGED)
            client.group = true
            assert.is_true(afterSwing(0.9, PHYSICAL, MAIN))
            assert.is_true(afterSwing(1.5, PHYSICAL, OFF))
            assert.is_true(afterSwing(0.2, PHYSICAL, RANGED))
            assert.is_nil(afterSwing(0.5, PHYSICAL, MAIN))
            assert.is_nil(afterSwing(0.9, PHYSICAL, OFF))
        end)

        it("from the hand whose hit it looks like, with both on their way", function()
            client.group = false
            for _ = 1, 10 do
                client:swing(MAIN):swing(OFF):wait(0.6)
                wound()
                client:wait(0.6)
                wound()
                client:wait(2)
            end
            client.group = true
            assert.is_true(afterSwing(0.75, PHYSICAL, MAIN))
            assert.is_nil(afterSwing(0.85, PHYSICAL, MAIN))
            assert.is_true(afterSwing(1.35, PHYSICAL, OFF))
        end)

        it("once from a hit, however many addons ask about it", function()
            client.group = false
            local other = client.lib:New(function() end)
            other:Start()
            client:swing():wait(0.95)
            for _ = 1, 10 do
                other:Hear("target", "WOUND", PHYSICAL)
            end
            client:wait(20)
            client.group = true
            assert.is_nil(afterSwing(0.95))
        end)

        it("not from a spell's hit, a heal, a miss or another unit", function()
            client.group = false
            for _ = 1, 10 do
                client:swing():wait(0.95):cast()
                wound()
                client:wait(1):swing():wait(0.95)
                hits:Hear("target", "HEAL", HOLY)
                hits:Hear("target", "DODGE", PHYSICAL)
                wound(HOLY)
                wound(PHYSICAL, "focus")
                client:wait(2)
            end
            client.group = true
            assert.is_nil(afterSwing(0.95))
            assert.is_true(afterSwing(0.5))
        end)
    end)

    it("knows a spell's hit, at once or a moment before the game says you cast it", function()
        client:cast()
        assert.is_true(wound(FROST))
        assert.is_true(wound(FROST, "focus"))
        client:wait(0.4)
        assert.is_nil(wound(FROST))
        assert.are.equal(2, #told)
        client:cast()
        assert.are.equal(3, #told, "it was yours after all")
        client:wait(0.01):cast()
        assert.are.equal(3, #told, "told once")
        client:wait(20)
        assert.is_nil(wound(FROST))
        client:wait(0.2):cast()
        assert.are.equal(3, #told, "too long ago")
    end)

    it("tells of all that a cast explains, in order, and forgets the first of too many", function()
        for index = 1, 10 do
            hits:Hear("target", "WOUND", FROST, index)
        end
        client:cast()
        local order = {}
        for index, hit in ipairs(told) do
            order[index] = hit[1]
        end
        assert.are.same({ 3, 4, 5, 6, 7, 8, 9, 10 }, order)
    end)

    it("knows your heals by the cast only", function()
        client:swing():wait(0.5)
        assert.is_nil(hits:Hear("target", "HEAL", HOLY))
        assert.is_nil(hits:Hear("target", "ENERGIZE", 0))
        client:cast()
        assert.is_true(hits:Hear("party1", "HEAL", HOLY))
        assert.is_true(hits:Hear("player", "HEAL", HOLY))
    end)

    it("knows that a swing only hits your target", function()
        client:swing():wait(0.5)
        assert.is_nil(wound(PHYSICAL, "focus"))
        client.same.focus = true
        assert.is_true(wound(PHYSICAL, "focus"))
        client.same.focus = SECRET
        assert.is_true(wound(PHYSICAL, "focus"), "hidden: it can be")
    end)

    it("says no to a hit on somebody you can't attack", function()
        client.friends.party1, client.friends.target = true, SECRET
        client:cast()
        assert.is_false(wound(PHYSICAL, "party1"))
        assert.is_true(wound(PHYSICAL, "target"), "hidden: it can be")
        client.group = false
        assert.is_false(wound(PHYSICAL, "party1"))
        assert.is_true(hits:Hear("party1", "HEAL", HOLY))
    end)

    it("knows the hit that kills, though you can't attack the dead", function()
        for _, dead in ipairs({ true, SECRET }) do
            client.friends.target, client.dead.target = true, dead
            assert.is_nil(wound(FROST), "somebody else's, or yours")
            client:cast()
            assert.is_true(wound(FROST))
            client:wait(20)
        end
    end)

    it("says no to a school your class does not have", function()
        setup({ class = "PALADIN" })
        client:cast()
        assert.is_false(wound(FROST))
        assert.is_true(wound(HOLY))
        assert.is_true(wound(PHYSICAL + HOLY))
        assert.is_true(wound(SECRET))
        assert.is_true(hits:Hear("target", "MISS", 0))
        client:wait(20)
        assert.is_false(wound(FROST))
        client:cast()
        assert.are.equal(4, #told, "not after all either")
    end)

    it("takes all for yours when you are alone", function()
        client.group = false
        assert.is_true(wound(PHYSICAL))
        assert.is_true(wound(FROST))
        assert.is_true(hits:Hear("target", "HEAL", HOLY))
    end)

    it("can't tell of what the client hides", function()
        client.group = false
        assert.is_nil(hits:Hear("target", SECRET, SECRET))
        assert.are.same({}, told)
    end)

    it("listens only while an addon does", function()
        local other = client.lib:New(function() end)
        assert.are.same({
            PLAYER_SWING = true,
            UNIT_SPELLCAST_SUCCEEDED = "player",
            COMBAT_LOG_MESSAGE = true,
            PLAYER_REGEN_DISABLED = true,
        }, client.events)
        other:Start()
        wound()
        hits:Stop()
        assert.is_true(client.events.PLAYER_SWING)
        assert.is_nil(wound())
        other:Stop()
        assert.are.same({}, client.events)
        hits:Start()
        client:cast()
        assert.are.same({}, told, "what was waiting is gone")
    end)

    describe("knows by a line of the combat log", function()
        local MINE, PET, ENEMY = 0x511, 0x1111, 0x548

        it("what comes at a time of its own, with the line before or after it", function()
            client:line()
            assert.is_true(wound(FROST))
            assert.is_true(hits:Hear("party1", "HEAL", HOLY))
            client:wait(5)
            assert.is_nil(wound(FROST))
            assert.are.equal(2, #told)
            client:line()
            assert.are.equal(3, #told, "it was yours after all")
            client:line()
            assert.are.equal(3, #told, "told once")
            client:wait(5)
            assert.is_nil(wound(FROST), "that line was another hit's")
            client:wait(0.2):line()
            assert.are.equal(3, #told)
        end)

        it("only a hit or a heal: a miss has no line, but can still have a cast", function()
            assert.is_nil(hits:Hear("target", "DODGE", 0))
            client:line()
            assert.are.equal(0, #told)
            assert.is_nil(hits:Hear("target", "DODGE", 0))
            client:cast()
            assert.are.equal(2, #told)
        end)

        it("not by an old one that fills the window", function()
            assert.is_nil(wound(FROST))
            client:line(true)
            assert.is_nil(wound(FROST))
            assert.are.same({}, told)
        end)

        it("not when the player's filter lets others through", function()
            local settings = Blizzard_CombatLog_CurrentSettings
            local function proves(...)
                settings.filters = { ... }
                client:wait(5):line()
                return wound(FROST) == true
            end
            assert.is_true(proves({ sourceFlags = { [MINE] = true, [PET] = true, [ENEMY] = false } }))
            assert.is_false(proves({ sourceFlags = { [MINE] = true, [ENEMY] = true } }))
            assert.is_false(proves({ sourceFlags = { [MINE] = true } }, { destFlags = { [MINE] = true } }))
            assert.is_false(proves({ sourceFlags = { ["Player-1"] = true } }))
            assert.is_false(proves({}))
            assert.is_false(proves())
            Blizzard_CombatLog_CurrentSettings = nil
            client:wait(5):line()
            assert.is_nil(wound(FROST))
        end)
    end)

    describe("has the game send those lines", function()
        it("in a group, from when you start or a fight does, until you stop", function()
            assert.is_true(client.linesOn)
            client.linesOn = false -- the player closed the window
            client:fight()
            assert.is_true(client.linesOn)
            hits:Stop()
            assert.is_false(client.linesOn)
            client.group = false
            hits:Start()
            assert.is_false(client.linesOn, "alone all is yours")
            client.group = true
            client:fight()
            assert.is_true(client.linesOn)
        end)

        it("not when they prove nothing", function()
            hits:Stop()
            Blizzard_CombatLog_CurrentSettings.filters[1].sourceFlags[0x548] = true
            hits:Start()
            client:fight()
            assert.is_false(client.linesOn)
        end)

        it("and leaves them on for a window that is up, or for who had them on", function()
            client.logShown = true
            hits:Stop()
            assert.is_true(client.linesOn)
            client.logShown = false
            hits:Start()
            hits:Stop()
            assert.is_true(client.linesOn)
        end)
    end)

    it("listens to what is new when it takes over from an older copy", function()
        client.events = { PLAYER_SWING = true }
        LibStub.minors["LibWasThatMe-1.0"] = 1
        LoadLibrary()
        assert.is_true(client.events.COMBAT_LOG_MESSAGE)
        client:line()
        assert.is_true(wound(FROST))
    end)

    it("goes on with a newer copy: what it learned, and who listens", function()
        client.group = false
        for _ = 1, 8 do
            client:swing():wait(0.95)
            wound()
            client:wait(2.4)
        end
        client.group = true
        LibStub.minors["LibWasThatMe-1.0"] = 0
        LoadLibrary()
        assert.are.equal(1, client.frames)
        assert.is_true(afterSwing(0.95))
        LoadLibrary()
        assert.is_true(afterSwing(0.95), "the same copy again")
    end)
end)
