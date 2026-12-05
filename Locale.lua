local _, ns = ...

-- Translations. Code writes L["English text"]; the lookup goes:
--   1. on a non-English client, the game's own translation when the game has the same
--      word (GAME below: "Close" -> CLOSE, "Tank" -> TANK...), so it matches the rest of
--      the UI in any language;
--   2. this addon's own translation for the client's language (Locales/<lang>.lua);
--   3. the English text itself.
-- Names of items, spells, recipes, professions, classes, zones and quests are not here:
-- they come from the game in its own language. Boss names stay as they are.
-- Values must keep the key's %s/%d placeholders in the same order (tests check this).
local LOCALE = (GetLocale and GetLocale()) or "enUS"
ns.LOCALE = LOCALE
local ENGLISH = LOCALE == "enUS" or LOCALE == "enGB"

-- English text -> name of the game's global string with the same meaning.
local GAME = {
	["Close"] = "CLOSE",
	["Status"] = "STATUS",
	["Type"] = "TYPE",
	["Options"] = "OPTIONS",
	["Members"] = "MEMBERS",
	["Spec"] = "SPECIALIZATION",
	["Specialization"] = "SPECIALIZATION",
	["Tank"] = "TANK",
	["Tanks"] = "TANK",
	["Heal"] = "HEALER",
	["Healers"] = "HEALER",
	["Damage"] = "DAMAGER",
	["Note"] = "LABEL_NOTE",
	["Online"] = "GUILD_ONLINE_LABEL",
	["Professions"] = "TRADE_SKILLS",
	["Raid Lockouts"] = "RAID_INFO",
	["Start"] = "START",
	-- Character details
	["Melee"] = "MELEE",
	["Ranged"] = "RANGED",
	["Spells"] = "SPELLS",
	["Defense"] = "DEFENSE",
	["Resistances"] = "RESISTANCE_LABEL",
	["Other"] = "OTHER",
	["Durability"] = "DURABILITY",
	["Attack power"] = "STAT_ATTACK_POWER",
	["Haste"] = "STAT_HASTE",
	["Expertise"] = "STAT_EXPERTISE",
	["Dodge chance"] = "STAT_DODGE",
	["Parry chance"] = "STAT_PARRY",
	["Block chance"] = "STAT_BLOCK",
}
ns.L_GAME = GAME -- tests

local T = {}
ns.L_TABLES = {} -- tests

-- Each Locales/<lang>.lua asks for its table first; only the client's language gets one,
-- so the other languages' texts are never kept in memory.
function ns.LocaleTable(...)
	for i = 1, select("#", ...) do
		if select(i, ...) == LOCALE then
			ns.L_TABLES[LOCALE] = T
			return T
		end
	end
end

local L = setmetatable({}, {
	__index = function(self, key)
		local value
		if not ENGLISH and GAME[key] then
			local g = _G[GAME[key]]
			if type(g) == "string" and g ~= "" then value = g end
		end
		value = value or T[key] or key
		rawset(self, key, value)
		return value
	end,
})
ns.L = L
