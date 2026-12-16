local addonName, ns = ...

ns.CONTRACT = 6
-- A QuestieDB without GetLibQuestieDB is older than contract 6. Contract 4 is the oldest with Enum.classKeys.
ns.LEGACY_CONTRACT = 4
ns.onReady = ns.onReady or {}
ns.Init = {}

-- Reads the LibQuestieDB global only when GetLibQuestieDB is missing, because QuestieDB names
-- each addon that reads the global in chat. A nil library with a nil message means that
-- QuestieDB refused the contract and already told the player why, so its second return is dropped.
function ns.Init.Library(globals)
	if globals.GetLibQuestieDB then
		local lib = globals.GetLibQuestieDB(ns.CONTRACT, addonName)
		return lib
	end
	local lib = globals.LibQuestieDB
	if not lib then
		return nil, ns.L["LoreCompletion: QuestieDB not found"]
	end
	local ok, message = lib.RequireContract(ns.LEGACY_CONTRACT, addonName)
	if not ok then
		return nil, "LoreCompletion: " .. tostring(message)
	end
	return lib
end

function ns.Init.Check(env)
	if not env.LibQuestieDB then
		return false, env.libraryMessage
	end
	return true
end

-- Fills only missing keys, so saved user values survive a version update.
function ns.Init.ApplyDefaults(db, defaults)
	for key, value in pairs(defaults) do
		if db[key] == nil then
			if type(value) == "table" then
				db[key] = {}
				ns.Init.ApplyDefaults(db[key], value)
			else
				db[key] = value
			end
		end
	end
	return db
end

function ns.Init.OnLoad(env)
	local ok, message = ns.Init.Check(env)
	if not ok then
		ns.disabled = true
		if message then
			env.print(message)
		end
		return
	end
	LoreCompletionDB = ns.Init.ApplyDefaults(
		LoreCompletionDB or {},
		{ showTracker = true, hideWhenComplete = false, showNames = false }
	)
	LoreCompletionCharDB =
		ns.Init.ApplyDefaults(LoreCompletionCharDB or {}, { unknownQuests = {}, pinned = {}, completedZones = {} })
	for _, fn in ipairs(ns.onReady) do
		fn(env)
	end
end

function ns.Init.BuildEnv(globals)
	local lib, message = ns.Init.Library(globals)
	return {
		LibQuestieDB = lib,
		libraryMessage = message,
		QuestDB = lib and lib.Quest,
		NpcDB = lib and lib.Npc,
		ObjectDB = lib and lib.Object,
		C_Map = C_Map,
		C_QuestLog = C_QuestLog,
		UnitFactionGroup = UnitFactionGroup,
		UnitClass = UnitClass,
		UnitRace = UnitRace,
		UnitLevel = UnitLevel,
		UnitQuestTrivialLevelRange = UnitQuestTrivialLevelRange,
		GetQuestGreenRange = GetQuestGreenRange,
		Enum = Enum,
		Memories = Memories,
		print = print,
	}
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, arg1)
	if arg1 ~= addonName then
		return
	end
	self:UnregisterEvent("ADDON_LOADED")
	ns.Init.OnLoad(ns.Init.BuildEnv(_G))
end)
