---@meta
-- Editor-only types for the library. Not listed in the .toc, not in releases.

---What the game gives an addon: it may be hidden.
---@alias LibWasThatMeValue string|number|boolean|nil

---@class LibWasThatMeHand
---@field at number when it last swung
---@field lag number how long after that its hit lands

---A part of the combat log's filter: unit flag (or somebody's GUID) -> whether it lets them through.
---@class LibWasThatMeFilter
---@field sourceFlags? table<number|string, boolean>
---@field destFlags? table<number|string, boolean>

---What the combat log uses now.
---@class LibWasThatMeLog
---@field filters? table<number, LibWasThatMeFilter>

---A hit that waits for a cast or a line: what the addon passed along, by number.
---@class LibWasThatMeRow
---@field at? number nil: it waits no more
---@field logged? boolean it has a line in the combat log
---@field count number
---@field [number] any

---@class LibWasThatMeAsker
---@field __index table
---@field told fun(...: any)
---@field waiting LibWasThatMeRow[]
---@field last number the row filled last
---@field Hear fun(self: LibWasThatMeAsker, unit: string, action: string, school?: number, ...: any): boolean?
---@field Start fun(self: LibWasThatMeAsker)
---@field Stop fun(self: LibWasThatMeAsker)

---@class LibWasThatMe
---@field askers table<LibWasThatMeAsker, boolean> those that listen
---@field Asker LibWasThatMeAsker the askers' methods
---@field hands table<Enum.PlayerSwingType, LibWasThatMeHand>
---@field castAt number when you last cast
---@field learnedAt number
---@field lineAt number when the last line of yours came
---@field askedForLines? boolean the library had the game send them
---@field ears? Frame
---@field New fun(self: LibWasThatMe, told: fun(...: any)): LibWasThatMeAsker
