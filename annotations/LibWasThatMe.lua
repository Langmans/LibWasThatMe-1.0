---@meta
-- Editor-only types for the library. Not listed in the .toc, not in releases.

---What the game gives an addon: it may be hidden.
---@alias LibWasThatMeValue string|number|boolean|nil

---@class LibWasThatMeHand
---@field at number when it last swung
---@field lag number how long after that its hit lands

---A hit that waits for a cast: what the addon passed along, by number.
---@class LibWasThatMeRow
---@field at? number nil: it waits no more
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
---@field ears? Frame
---@field New fun(self: LibWasThatMe, told: fun(...: any)): LibWasThatMeAsker
