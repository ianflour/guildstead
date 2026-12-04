local _, ns = ...
local L = ns.L

-- Stock Settings panel (Esc > Options > AddOns > Iemon Crew).
function ns.InitOptions()
	if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
	local category = Settings.RegisterVerticalLayoutCategory(ns.NAME)

	local rank = Settings.RegisterAddOnSetting(category, "IEMONCREW_OFFICER_RANK", "officerRank", ns.db,
		Settings.VarType.Number, L["Officer ranks"], 1)
	local function RankOptions()
		local container = Settings.CreateControlTextContainer()
		local n = (GuildControlGetNumRanks and GuildControlGetNumRanks()) or 0
		if n == 0 then n = 10 end
		for i = 1, n do
			local name = GuildControlGetRankName and GuildControlGetRankName(i) or ""
			if name == "" then name = L["Rank "] .. i end
			container:Add(i - 1, name .. (i == 1 and "" or L[" and above"]))
		end
		return container:GetData()
	end
	Settings.CreateDropdown(category, rank, RankOptions,
		L["Members at or above this guild rank can edit everyone's entries and read officer notes. Everyone in the guild should use the same setting."])

	-- Minimap button: LibDBIcon keeps "hide" in IemonCrewDB.minimap; the checkbox shows the inverse.
	if Settings.RegisterProxySetting and ns.MinimapButton and ns.MinimapButton.object then
		local minimap = Settings.RegisterProxySetting(category, "IEMONCREW_MINIMAP", Settings.VarType.Boolean,
			L["Show minimap button"], true, ns.MinimapButton.IsShown, ns.MinimapButton.SetShown)
		Settings.CreateCheckbox(category, minimap,
			L["The button can also be collected by minimap addons such as Leatrix Plus or MinimapButtonButton. /iemon minimap toggles it."])
	end

	local polls = Settings.RegisterAddOnSetting(category, "IEMONCREW_POLL_NOTIFY", "pollNotify", ns.db,
		Settings.VarType.Boolean, L["Announce new polls in chat"], true)
	Settings.CreateCheckbox(category, polls, L["Print a chat line when a guild member starts a poll or raid sign-up."])
	local gamble = Settings.RegisterAddOnSetting(category, "IEMONCREW_GAMBLE_NOTIFY", "gambleNotify", ns.db,
		Settings.VarType.Boolean, L["Announce new gambling games in chat"], true)
	Settings.CreateCheckbox(category, gamble, L["Print a chat line when a guild member opens a death roll or cross roll."])

	Settings.RegisterAddOnCategory(category)
	ns.settingsCategory = category
end

function ns.OpenOptions()
	if ns.settingsCategory then Settings.OpenToCategory(ns.settingsCategory:GetID()) end
end
