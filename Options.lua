local _, ns = ...
local L = ns.L

-- Stock Settings panel (Esc > Options > AddOns > Starhall).
function ns.InitOptions()
	if not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
	local category, layout = Settings.RegisterVerticalLayoutCategory(ns.NAME)

	-- Officer ranks are saved per guild (ranks differ between guilds).
	local rank
	if Settings.RegisterProxySetting then
		rank = Settings.RegisterProxySetting(category, "STARHALL_OFFICER_RANK", Settings.VarType.Number,
			L["Officer ranks"], 1, ns.OfficerRank, ns.SetOfficerRank)
	else
		rank = Settings.RegisterAddOnSetting(category, "STARHALL_OFFICER_RANK", "officerRank", ns.db,
			Settings.VarType.Number, L["Officer ranks"], 1)
	end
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

	-- Minimap button: LibDBIcon keeps "hide" in StarhallDB.minimap; the checkbox shows the inverse.
	if Settings.RegisterProxySetting and ns.MinimapButton and ns.MinimapButton.object then
		local minimap = Settings.RegisterProxySetting(category, "STARHALL_MINIMAP", Settings.VarType.Boolean,
			L["Show minimap button"], true, ns.MinimapButton.IsShown, ns.MinimapButton.SetShown)
		Settings.CreateCheckbox(category, minimap,
			L["The button can also be collected by minimap addons such as Leatrix Plus or MinimapButtonButton. /starhall minimap toggles it."])
	end

	local polls = Settings.RegisterAddOnSetting(category, "STARHALL_POLL_NOTIFY", "pollNotify", ns.db,
		Settings.VarType.Boolean, L["Announce new polls in chat"], true)
	Settings.CreateCheckbox(category, polls, L["Print a chat line when a guild member starts a poll or raid sign-up."])
	local gamble = Settings.RegisterAddOnSetting(category, "STARHALL_GAMBLE_NOTIFY", "gambleNotify", ns.db,
		Settings.VarType.Boolean, L["Announce new gambling games in chat"], true)
	Settings.CreateCheckbox(category, gamble, L["Print a chat line when a guild member opens a death roll or cross roll."])
	local remind = Settings.RegisterAddOnSetting(category, "STARHALL_REMIND_EVENTS", "remindEvents", ns.db,
		Settings.VarType.Boolean, L["Remind me of calendar events"], true)
	Settings.CreateCheckbox(category, remind, L["Before a guild or calendar event starts, and when it starts: a chat line, a banner and a sound. Not for events you declined."])
	local lead = Settings.RegisterAddOnSetting(category, "STARHALL_REMIND_LEAD", "remindLead", ns.db,
		Settings.VarType.Number, L["Remind me before an event"], 15)
	Settings.CreateDropdown(category, lead, function()
		local container = Settings.CreateControlTextContainer()
		for _, m in ipairs(ns.Pages.Events and ns.Pages.Events.REMIND_LEADS or { 15 }) do
			container:Add(m, (L["%d minutes"]):format(m))
		end
		return container:GetData()
	end, L["How long before an event the first reminder comes. A second one comes when it starts."])
	local ttt = Settings.RegisterAddOnSetting(category, "STARHALL_TTT_HINT", "tttFlightHint", ns.db,
		Settings.VarType.Boolean, L["Suggest mini-games on flights"], true)
	Settings.CreateCheckbox(category, ttt, L["On the first flight of a session, print a hint about the mini-games (/starhall ttt, /starhall ships, /starhall rps)."])

	-- Key binding: the game's own binding row when this client has it, else a button that
	-- opens the addon's "press a key" dialog. Both write the same binding as Esc > Key Bindings.
	local KB = ns.Keybind
	if KB then
		local index
		for i = 1, tonumber(GetNumBindings and GetNumBindings()) or 0 do
			if GetBinding(i) == KB.COMMAND then index = i break end
		end
		local added = false
		if index and layout and type(CreateKeybindingEntryInitializer) == "function" then
			added = pcall(function() layout:AddInitializer(CreateKeybindingEntryInitializer(index, true)) end)
		end
		if not added and layout and type(CreateSettingsButtonInitializer) == "function" then
			pcall(function()
				layout:AddInitializer(CreateSettingsButtonInitializer(L["Key to open Starhall"], L["Set key"],
					function() KB:Show(false) end,
					L["Press a key or key combination to open the window. Also under Esc > Options > Key Bindings > AddOns."], true))
			end)
		end
		local ask = Settings.RegisterAddOnSetting(category, "STARHALL_KEYBIND_ASK", "keybindAsk", ns.db,
			Settings.VarType.Boolean, L["Ask for a key at login"], true)
		Settings.CreateCheckbox(category, ask, L["At login or reload, offer to set a key when none opens Starhall."])
	end

	Settings.RegisterAddOnCategory(category)
	ns.settingsCategory = category

	-- Subpage: Character details (hidden values of the current character).
	if ns.CharInfo and Settings.RegisterCanvasLayoutSubcategory then
		pcall(Settings.RegisterCanvasLayoutSubcategory, category, ns.CharInfo.BuildPanel(), L["Character details"])
	end
end

function ns.OpenOptions()
	if ns.Prereq.Blocked() then ns.Prereq.Show() return end
	if ns.settingsCategory then Settings.OpenToCategory(ns.settingsCategory:GetID()) end
end
