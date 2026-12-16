local loader = require("spec.helpers.load")
local fake = require("spec.helpers.questiedb_fake")

describe("Init", function()
	local ns, ctx
	before_each(function()
		ns, ctx = loader.load({ "src/Init.lua", "src/Locale.lua" })
	end)
	after_each(loader.reset)

	local function env(lib, message)
		return { LibQuestieDB = lib, libraryMessage = message, print = _G.print }
	end

	describe("Library", function()
		it("asks GetLibQuestieDB for contract 6 with the addon name", function()
			local lib = fake({})
			assert.equals(lib, (ns.Init.Library({ GetLibQuestieDB = lib.GetLibQuestieDB })))
			assert.same({ 6, "LoreCompletion" }, lib.calls.GetLibQuestieDB)
		end)

		it("does not read the LibQuestieDB global when GetLibQuestieDB exists", function()
			local lib = fake({})
			local globals = setmetatable({ GetLibQuestieDB = lib.GetLibQuestieDB }, {
				__index = function(_, key)
					error("read global " .. key)
				end,
			})
			assert.equals(lib, (ns.Init.Library(globals)))
		end)

		it("returns nil and no message when GetLibQuestieDB refuses", function()
			local lib = fake({}, { contractOk = false })
			local got, message = ns.Init.Library({ GetLibQuestieDB = lib.GetLibQuestieDB, LibQuestieDB = lib })
			assert.is_nil(got)
			assert.is_nil(message)
		end)

		it("uses the global and RequireContract(4) on an older QuestieDB", function()
			local lib = fake({})
			assert.equals(lib, (ns.Init.Library({ LibQuestieDB = lib })))
			assert.same({ 4, "LoreCompletion" }, lib.calls.RequireContract)
		end)

		it("returns the reason when an older QuestieDB fails the contract", function()
			local got, message = ns.Init.Library({ LibQuestieDB = fake({}, { contractOk = false }) })
			assert.is_nil(got)
			assert.is_truthy(message:find("contract mismatch", 1, true))
		end)

		it("returns not found when QuestieDB is missing", function()
			local got, message = ns.Init.Library({})
			assert.is_nil(got)
			assert.equals("LoreCompletion: QuestieDB not found", message)
		end)
	end)

	describe("BuildEnv", function()
		it("takes the entity tables from the library", function()
			local lib = fake({})
			local e = ns.Init.BuildEnv({ GetLibQuestieDB = lib.GetLibQuestieDB })
			assert.equals(lib, e.LibQuestieDB)
			assert.equals(lib.Quest, e.QuestDB)
			assert.equals(lib.Npc, e.NpcDB)
			assert.equals(lib.Object, e.ObjectDB)
		end)
	end)

	it("Check passes with a library", function()
		assert.is_true((ns.Init.Check(env(fake({})))))
	end)

	it("Check fails with the library message", function()
		local ok, message = ns.Init.Check(env(nil, "LoreCompletion: contract mismatch"))
		assert.is_false(ok)
		assert.equals("LoreCompletion: contract mismatch", message)
	end)

	it("OnLoad prints nothing when QuestieDB already told the player", function()
		ns.Init.OnLoad(env(nil, nil))
		assert.equals(0, #ctx.printed)
		assert.is_true(ns.disabled)
	end)

	it("OnLoad on failure prints once, disables and skips onReady", function()
		local called = false
		table.insert(ns.onReady, function()
			called = true
		end)
		ns.Init.OnLoad(env(nil, "LoreCompletion: contract mismatch"))
		assert.equals(1, #ctx.printed)
		assert.is_true(ns.disabled)
		assert.is_false(called)
		assert.is_nil(loader.G.LoreCompletionDB)
	end)

	it("OnLoad on success fills defaults and keeps existing values", function()
		loader.G.LoreCompletionDB = { showNames = true }
		local called = false
		table.insert(ns.onReady, function()
			called = true
		end)
		ns.Init.OnLoad(env(fake({})))
		local db = loader.G.LoreCompletionDB
		assert.is_true(db.showNames)
		assert.is_true(db.showTracker)
		assert.is_false(db.hideWhenComplete)
		assert.same({}, loader.G.LoreCompletionCharDB.unknownQuests)
		assert.is_true(called)
		loader.G.LoreCompletionDB, loader.G.LoreCompletionCharDB = nil, nil
	end)

	it("ADDON_LOADED for another addon does nothing", function()
		local frame = ctx.frames[1]
		assert.is_true(frame.events.ADDON_LOADED)
		frame:Fire("ADDON_LOADED", "OtherAddon")
		assert.is_true(frame.events.ADDON_LOADED)
		assert.is_nil(ns.disabled)
	end)

	it("ADDON_LOADED for this addon runs OnLoad and unregisters", function()
		local frame = ctx.frames[1]
		frame:Fire("ADDON_LOADED", "LoreCompletion")
		assert.is_nil(frame.events.ADDON_LOADED)
		assert.is_true(ns.disabled)
		assert.equals(1, #ctx.printed)
	end)
end)
