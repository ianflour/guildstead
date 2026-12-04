local _, ns = ...
local L = ns.L

-- Minimap button through LibDataBroker-1.1 + LibDBIcon-1.0, the standard way: it is a
-- regular LibDBIcon button ("LibDBIcon10_IemonCrew"), so minimap/button addons such as
-- Leatrix Plus, MinimapButtonButton, SexyMap or ElvUI can collect, hide or move it.
-- Its position and visibility are saved in IemonCrewDB.minimap (LibDBIcon's format).
-- The launcher is also a plain LDB object, so broker bars (Titan Panel, ChocolateBar...)
-- can show it too.
local MB = {}
ns.MinimapButton = MB

local NAME = "IemonCrew"
-- The guild tabard (round portrait), made by tools/tabard_images.ps1 from media/tabard-round.png.
local ICON = "Interface\\AddOns\\IemonCrew\\Textures\\Minimap"

local function Libs()
	if not LibStub then return end
	return LibStub("LibDataBroker-1.1", true), LibStub("LibDBIcon-1.0", true)
end

-- A few live lines for the tooltip (only what is cheap to count).
local function TooltipLines(tt)
	tt:AddLine(ns.NAME)
	if ns.g then
		local online = 0
		for _, info in ipairs(ns.rosterList) do if info.online then online = online + 1 end end
		tt:AddLine((L["Online: %d / %d"]):format(online, #ns.rosterList), 1, 1, 1)
		local open, todo, me = 0, 0, ns.Me()
		for id, p in pairs(ns.g.polls) do
			if not ns.PollEnded(p) then
				open = open + 1
				local v = ns.g.votes[ns.VoteKey(id, me)]
				if not (v and #v.c > 0) then todo = todo + 1 end
			end
		end
		if open > 0 then tt:AddLine((L["Open polls: %d (%d not answered)"]):format(open, todo), 1, 1, 1) end
		local games = 0
		for _, g in pairs(ns.Gamble and ns.Gamble.games or {}) do
			if g.state == "open" or g.state == "active" then games = games + 1 end
		end
		if games > 0 then tt:AddLine((L["Gambling games running: %d"]):format(games), 1, 1, 1) end
	end
	tt:AddLine(" ")
	tt:AddLine(L["|cffffd200Left-click|r to open"], 0.8, 0.8, 0.8)
	tt:AddLine(L["|cffffd200Right-click|r for settings"], 0.8, 0.8, 0.8)
end

function MB.Init()
	local LDB, Icon = Libs()
	if not (LDB and Icon) or MB.object then return end
	ns.db.minimap = type(ns.db.minimap) == "table" and ns.db.minimap or { hide = false }
	MB.object = LDB:NewDataObject(NAME, {
		type = "launcher",
		label = ns.NAME,
		text = ns.NAME,
		icon = ICON,
		OnClick = function(_, button)
			if button == "RightButton" then ns.OpenOptions() else ns.UI:Toggle() end
		end,
		OnTooltipShow = function(tt) if tt and tt.AddLine then TooltipLines(tt) end end,
	})
	-- The addon compartment entry comes from the TOC already: no second one here.
	Icon:Register(NAME, MB.object, ns.db.minimap)
end

function MB.IsShown() return ns.db and ns.db.minimap and not ns.db.minimap.hide end

function MB.SetShown(show)
	local _, Icon = Libs()
	if not (Icon and MB.object) then return end
	ns.db.minimap.hide = not show
	if show then Icon:Show(NAME) else Icon:Hide(NAME) end
end
