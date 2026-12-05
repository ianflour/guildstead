local _, ns = ...
local L = ns.L

-- Shared parts of the two-player mini-games (battleships, rock paper scissors):
-- invites, turns of who-starts, stats, a small movable window with the usual
-- Computer / Challenge... / Accept / Decline / Give up / Play again buttons.
--
-- Every game has its own Comm record kind (one letter); the shared sub-records are
--   K I id to      invite `to` (the inviter starts)
--   K A id         accept       K D id why    decline ("busy" or "no")
--   K Q id         quit / give up
-- and everything else goes to the game's own OnRecord. Messages travel on the guild
-- addon channel, which every member can read: hidden choices are only ever sent as a
-- salted hash first (Kit.Hash) and revealed once the other side has committed too.
local Kit = {}
ns.GameKit = Kit

Kit.COMPUTER = "*computer*"
local INVITE_TTL = 60

---------------------------------------------------------------------------
-- Commitments
---------------------------------------------------------------------------
-- Two independent 32-bit string hashes (kept below 2^53 so plain Lua numbers stay exact).
function Kit.Hash(s)
	local a, b = 5381, 2166136
	for i = 1, #s do
		local c = s:byte(i)
		a = (a * 33 + c) % 4294967296
		b = (b * 131 + c * 7 + 1) % 4294967296
	end
	return ("%08x%08x"):format(a, b)
end

function Kit.Salt()
	return ("%06x%06x"):format(math.random(0, 0xffffff), math.random(0, 0xffffff))
end

---------------------------------------------------------------------------
-- A game "class"
---------------------------------------------------------------------------
-- def = {
--   kind = "S",                 Comm record kind
--   stats = "shipStats",        key in ns.db
--   frameName, title,           window
--   invitedText,                chat line when someone challenges me (%s = their name)
--   NewGame(g),                 fill in game-specific fields
--   OnStart(g),                 the game became active (both players, or vs computer)
--   OnRecord(g, sub, r),        a game record from the opponent of the current game
--   OnQuit(g),                  optional: the game ended early (give up, offline...)
--   Build(f),                   add the game's own widgets to the window
--   Draw(f, g),                 draw them
--   ActiveText(g),              status line while playing
-- }
---@class IemonCrewGame
---@field def table
---@field game table?
---@field frame table?
---@field computerFirst boolean?
---@field Short fun(name: string): string
---@field Send fun(...)
---@field Stats fun(opp: string): table
---@field Finish fun(g: table, outcome: string, result: string?)
---@field Void fun(g: table, result: string)
---@field Busy fun(): boolean
---@field PlayComputer fun()
---@field Invite fun(name: string)
---@field Accept fun()
---@field Decline fun()
---@field Quit fun()
---@field OnMessage fun(sender: string, r: table)
---@field CheckOpponent fun()
---@field StatusText fun(g: table?): string
---@field Opponents fun(): string[]
---@field Build fun(): table
---@field Refresh fun()
---@field Show fun()
---@field Toggle fun()

-- Fills in the shared methods of game table M.
---@param M IemonCrewGame
function Kit.New(M, def)
	M.def, M.game = def, nil
	local counter = 0

	function M.Short(name) return name == Kit.COMPUTER and L["Computer"] or ns.Short(name) end

	function M.Send(...)
		if ns.Comm and ns.Comm.Send then ns.Comm.Send("GUILD", { def.kind, ... }) end
	end

	function M.Stats(opp)
		local all = ns.db[def.stats] or {}
		ns.db[def.stats] = all
		all[opp] = all[opp] or { w = 0, l = 0, d = 0 }
		return all[opp]
	end

	-- outcome: "win", "loss" or "draw"; result: what the status line shows (defaults to outcome).
	function M.Finish(g, outcome, result)
		if g.state == "done" then return end
		g.state, g.outcome, g.result = "done", outcome, result or outcome
		local s = M.Stats(g.opp)
		if outcome == "win" then s.w = s.w + 1 elseif outcome == "loss" then s.l = s.l + 1 else s.d = s.d + 1 end
		if outcome == "win" and SOUNDKIT and SOUNDKIT.UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE then
			PlaySound(SOUNDKIT.UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE)
		end
	end

	-- Takes back a counted result (the other side's answers turned out not to match).
	function M.Void(g, result)
		local s = M.Stats(g.opp)
		if g.outcome == "win" then s.w = math.max(0, s.w - 1)
		elseif g.outcome == "loss" then s.l = math.max(0, s.l - 1)
		elseif g.outcome == "draw" then s.d = math.max(0, s.d - 1) end
		g.state, g.outcome, g.result = "done", nil, result
	end

	local function NewGame(opp, first, state, id)
		if not id then
			counter = counter + 1
			id = ("%s-%d-%d"):format(ns.Short(ns.Me()), ns.Now(), counter)
		end
		local g = { id = id, opp = opp, first = first, state = state, t = GetTime() }
		if def.NewGame then def.NewGame(g) end
		M.game = g
		return g
	end

	local function Start(g)
		g.state = "active"
		if def.OnStart then def.OnStart(g) end
	end

	function M.Busy()
		local g = M.game
		return g ~= nil and (g.state == "active" or g.state == "inviting") and g.opp ~= Kit.COMPUTER
	end

	function M.PlayComputer()
		M.Quit()
		M.computerFirst = not M.computerFirst -- the computer starts every other game
		Start(NewGame(Kit.COMPUTER, not M.computerFirst, "active"))
		M.Refresh()
	end

	function M.Invite(name)
		if not name or name == ns.Me() then return end
		M.Quit()
		local g = NewGame(name, true, "inviting")
		M.Send("I", g.id, name)
		M.Refresh()
		C_Timer.After(INVITE_TTL, function()
			if M.game == g and g.state == "inviting" then
				g.state, g.result = "done", "expired"
				M.Refresh()
			end
		end)
	end

	function M.Accept()
		local g = M.game
		if not (g and g.state == "invited") then return end
		M.Send("A", g.id)
		Start(g)
		M.Refresh()
	end

	function M.Decline()
		local g = M.game
		if not (g and g.state == "invited") then return end
		M.Send("D", g.id, "no")
		M.game = nil
		M.Refresh()
	end

	function M.Quit()
		local g = M.game
		if not g then return end
		if g.opp ~= Kit.COMPUTER and (g.state == "active" or g.state == "inviting") then
			M.Send("Q", g.id)
			if g.state == "active" then M.Finish(g, "loss") end -- giving up counts as a loss
		elseif g.state == "invited" then
			M.Send("D", g.id, "no")
		end
		if def.OnQuit then def.OnQuit(g) end
		M.game = nil
	end

	function M.OnMessage(sender, r)
		local sub, id, me = r[2], r[3], ns.Me()
		if type(sub) ~= "string" or type(id) ~= "string" or #id > 64 then return end
		local g = M.game
		if sub == "I" then
			if r[4] ~= me then return end
			if M.Busy() or (g and g.state == "invited") then
				M.Send("D", id, "busy")
				return
			end
			local invited = NewGame(sender, false, "invited", id)
			if SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK) end
			ns.Print((def.invitedText):format(ns.Short(sender)))
			if not InCombatLockdown() then M.Show() end
			C_Timer.After(INVITE_TTL, function()
				if M.game == invited and invited.state == "invited" then M.game = nil; M.Refresh() end
			end)
			M.Refresh()
			return
		end
		if not (g and g.id == id and g.opp == sender) then return end
		if sub == "A" then
			if g.state ~= "inviting" then return end
			if SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK) end
			Start(g)
		elseif sub == "D" then
			if g.state ~= "inviting" then return end
			g.state, g.result = "done", r[4] == "busy" and "busy" or "declined"
		elseif sub == "Q" then
			if g.state == "active" then M.Finish(g, "win", "oppquit")
			elseif g.state == "invited" then M.game = nil end
		elseif g.state ~= "invited" and g.state ~= "inviting" and def.OnRecord then
			def.OnRecord(g, sub, r)
		end
		M.Refresh()
	end

	-- The opponent went offline mid-game: the game ends without a result.
	function M.CheckOpponent()
		local g = M.game
		if g and g.opp ~= Kit.COMPUTER and (g.state == "active" or g.state == "inviting") then
			local info = ns.roster[g.opp]
			if info and not info.online then
				g.state, g.result = "done", "left"
				M.Refresh()
			end
		end
	end

	---------------------------------------------------------------------------
	-- Window
	---------------------------------------------------------------------------
	function M.StatusText(g)
		if not g then return L["Play the computer or challenge a guild member."] end
		local opp = M.Short(g.opp)
		if g.state == "inviting" then return (L["Waiting for %s to accept..."]):format(opp) end
		if g.state == "invited" then return (L["%s challenges you."]):format(opp) end
		if g.state == "active" then return def.ActiveText(g) end
		local r = g.result
		if r == "draw" then return L["Draw."] end
		if r == "expired" then return (L["%s didn't answer."]):format(opp) end
		if r == "declined" then return (L["%s declined."]):format(opp) end
		if r == "busy" then return (L["%s is already playing."]):format(opp) end
		if r == "left" then return (L["%s went offline."]):format(opp) end
		if r == "cheat" then return RED_FONT_COLOR:WrapTextInColorCode((L["%s's answers don't match their hidden choice. Not counted."]):format(opp)) end
		if r == "oppquit" then return GREEN_FONT_COLOR:WrapTextInColorCode((L["%s gave up. You win!"]):format(opp)) end
		if r == "win" then return GREEN_FONT_COLOR:WrapTextInColorCode(L["You win!"]) end
		return RED_FONT_COLOR:WrapTextInColorCode((L["%s wins."]):format(opp))
	end

	local function Opponents()
		local list = {}
		for _, name in ipairs(ns.Comm.OnlinePeerNames and ns.Comm.OnlinePeerNames() or {}) do list[#list + 1] = name end
		table.sort(list, function(a, b) return ns.Short(a) < ns.Short(b) end)
		return list
	end
	M.Opponents = Opponents

	function M.Build()
		if M.frame then return M.frame end
		local W = ns.W
		local f = CreateFrame("Frame", def.frameName, UIParent, "BasicFrameTemplateWithInset")
		f:SetSize(def.width, def.height)
		f:SetPoint("CENTER", 300, 0)
		f:SetFrameStrata("MEDIUM")
		f:SetToplevel(true)
		f:EnableMouse(true)
		f:SetMovable(true)
		f:SetClampedToScreen(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		f:Hide()
		tinsert(UISpecialFrames, def.frameName) -- Escape closes it, like other windows
		if type(f.TitleText) == "table" then f.TitleText:SetText(def.title) end

		f.status = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		f.status:SetPoint("TOPLEFT", 14, -30)
		f.status:SetPoint("TOPRIGHT", -14, -30)
		f.status:SetHeight(30)
		f.status:SetJustifyH("CENTER")

		f.record = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
		f.record:SetPoint("BOTTOM", 0, 66)

		f.vsComputer = W.Button(f, L["Computer"], 80)
		f.vsComputer:SetPoint("BOTTOMLEFT", 14, 40)
		f.vsComputer:SetScript("OnClick", function() M.PlayComputer() end)
		f.vsGuild = W.Dropdown(f, 104)
		f.vsGuild:SetPoint("LEFT", f.vsComputer, "RIGHT", 6, 0)
		f.vsGuild:SetDefaultText(L["Challenge..."])
		f.vsGuild:SetupMenu(function(_, root)
			local list = Opponents()
			if #list == 0 then
				root:CreateTitle(L["Nobody online with the addon"])
				return
			end
			for _, name in ipairs(list) do
				root:CreateButton(ns.ColoredName(name), function() M.Invite(name) end)
			end
		end)

		f.accept = W.Button(f, ACCEPT or "Accept", 90)
		f.accept:SetPoint("BOTTOMLEFT", 14, 12)
		f.accept:SetScript("OnClick", function() M.Accept() end)
		f.decline = W.Button(f, DECLINE or "Decline", 90)
		f.decline:SetPoint("LEFT", f.accept, "RIGHT", 6, 0)
		f.decline:SetScript("OnClick", function() M.Decline() end)
		f.quit = W.Button(f, L["Give up"], 90)
		f.quit:SetPoint("BOTTOMLEFT", 14, 12)
		f.quit:SetScript("OnClick", function() M.Quit(); M.Refresh() end)
		f.again = W.Button(f, L["Play again"], 90)
		f.again:SetPoint("BOTTOMLEFT", 14, 12)
		f.again:SetScript("OnClick", function()
			local g = M.game
			if not g then return end
			if g.opp == Kit.COMPUTER then M.PlayComputer() else M.Invite(g.opp) end
		end)
		def.Build(f)
		M.frame = f
		return f
	end

	function M.Refresh()
		local f = M.frame
		if not (f and f:IsShown()) then return end
		local g = M.game
		f.status:SetText(M.StatusText(g))
		if g then
			local s = M.Stats(g.opp)
			f.record:SetText((L["vs %s: %d won, %d lost, %d drawn"]):format(M.Short(g.opp), s.w, s.l, s.d))
		else
			f.record:SetText("")
		end
		local state = g and g.state
		-- Starting another game would end this one: only offered when nothing is running.
		local free = not (state == "active" or state == "inviting" or state == "invited")
		local vsComputer = g and g.opp == Kit.COMPUTER
		f.vsComputer:SetShown(free or vsComputer or false)
		f.vsGuild:SetShown(free or vsComputer or false)
		f.accept:SetShown(state == "invited")
		f.decline:SetShown(state == "invited")
		f.quit:SetShown(state == "active" or state == "inviting")
		f.quit:SetText(state == "inviting" and (CANCEL or "Cancel") or L["Give up"])
		f.again:SetShown(g ~= nil and state == "done" and g.result ~= "left")
		def.Draw(f, g)
	end

	function M.Show()
		local f = M.Build()
		f:Show()
		M.Refresh()
	end

	function M.Toggle()
		local f = M.Build()
		if f:IsShown() then f:Hide() else M.Show() end
	end
end

-- Opens a mini-game by its slash name.
function Kit.Open(name)
	local game = ({ ttt = ns.TTT, tictactoe = ns.TTT, ships = ns.Ships, battleships = ns.Ships, rps = ns.RPS })[name]
	if game then game.Toggle() end
	return game ~= nil
end
